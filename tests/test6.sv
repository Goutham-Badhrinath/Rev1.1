`timescale 1ns/1ps

// TEST6: MEPC captures the resume PC for the next instruction.
// Why this matters:
//   For your current core policy, an interrupt should be accepted after the
//   current instruction has moved forward, and mepc should contain the next
//   instruction address where execution must resume after mret.
//
// What this test proves:
//   1. An interrupt requested around PC 0x40 is acknowledged with mepc=0x44.
//   2. The instruction before mepc, addi x20,x0,20 at PC 0x40, completes.
//   3. The instruction at mepc, addi x21,x0,21 at PC 0x44, is flushed during
//      trap entry and only becomes visible after mret returns to mepc.
//   4. The handler can read mepc and sees the same value as the CSR register.
module test6;

logic clk;
logic rst;
logic [31:0] irq;
logic irq_ack;
logic [4:0] irq_id;

CoreRV dut (
    .clk(clk),
    .rst(rst),
    .data_addr_o(),
    .data_wdata_o(),
    .data_we_o(),
    .data_req_o(),
    .data_be_o(),
    .data_rdata_i(32'd0),
    .data_gnt_i(1'b0),
    .data_rvalid_i(1'b0),
    .irq_i(irq),
    .irq_ack_o(irq_ack),
    .irq_id_o(irq_id)
);

always #5 clk = ~clk;

task automatic check(input bit condition, input string message);
    if (!condition) begin
        $display("FAIL: %s", message);
        $display("  time=%0t PC=%h instr_PC_S12=%h irq_ack=%b irq_id=%0d",
                 $time, dut.Mem_Ctrl_PC, dut.instr_PC_S12, irq_ack, irq_id);
        $display("  mstatus=%h mie=%h mip=%h mtvec=%h mepc=%h mcause=%h",
                 dut.s1.csr_rf.mstatus,
                 dut.s1.csr_rf.mie,
                 dut.s1.csr_rf.mip_i,
                 dut.s1.csr_rf.mtvec,
                 dut.s1.csr_rf.mepc,
                 dut.s1.csr_rf.mcause);
        $display("  x7=%h x8=%h x20=%h x21=%h x22=%h",
                 dut.s1.rf.regfile[7],
                 dut.s1.rf.regfile[8],
                 dut.s1.rf.regfile[20],
                 dut.s1.rf.regfile[21],
                 dut.s1.rf.regfile[22]);
        $fatal;
    end else begin
        $display("PASS: %s", message);
    end
endtask

initial begin
    clk = 1'b0;
    rst = 1'b1;
    irq = 32'd0;

    for (int i = 0; i < 256; i++)
        dut.s1.instr_mem.ram1.mem[i] = 32'h00000013; // nop

    // CSR setup for machine timer interrupt.
    dut.s1.instr_mem.ram1.mem[0]  = 32'h08000093; // addi  x1, x0, 0x80
    dut.s1.instr_mem.ram1.mem[1]  = 32'h30509073; // csrw  mtvec, x1
    dut.s1.instr_mem.ram1.mem[2]  = 32'h08000113; // addi  x2, x0, 0x80
    dut.s1.instr_mem.ram1.mem[3]  = 32'h30411073; // csrw  mie, x2
    dut.s1.instr_mem.ram1.mem[4]  = 32'h00800193; // addi  x3, x0, 0x8
    dut.s1.instr_mem.ram1.mem[5]  = 32'h3001a073; // csrs  mstatus, x3

    // Leave PC 0x18..0x3c as nops so CSR writes are committed before the
    // controlled interrupt point. The targeted sequence starts at PC 0x40.
    dut.s1.instr_mem.ram1.mem[16] = 32'h01400a13; // PC 0x40: addi x20, x0, 20
    dut.s1.instr_mem.ram1.mem[17] = 32'h01500a93; // PC 0x44: addi x21, x0, 21, expected mepc
    dut.s1.instr_mem.ram1.mem[18] = 32'h01600b13; // PC 0x48: addi x22, x0, 22
    dut.s1.instr_mem.ram1.mem[19] = 32'h0000006f; // PC 0x4c: jal  x0, 0

    // Trap handler at mtvec=0x80.
    dut.s1.instr_mem.ram1.mem[32] = 32'h341023f3; // csrr  x7, mepc
    dut.s1.instr_mem.ram1.mem[33] = 32'h02a00413; // addi  x8, x0, 42
    dut.s1.instr_mem.ram1.mem[34] = 32'h30200073; // mret
    dut.s1.instr_mem.ram1.mem[35] = 32'h06300a93; // addi  x21, x0, 99 (poison after mret)

    repeat (4) @(posedge clk);
    @(negedge clk);
    rst = 1'b0;

    // Wait until interrupt enable CSRs are programmed.
    wait (dut.s1.csr_rf.mtvec == 32'h00000080);
    wait (dut.s1.csr_rf.mie[7] == 1'b1);
    wait (dut.s1.csr_rf.mstatus[3] == 1'b1);
    check(dut.s1.csr_rf.mtvec == 32'h00000080, "mtvec programmed to 0x80");
    check(dut.s1.csr_rf.mie[7] == 1'b1, "mie.MTIE set");
    check(dut.s1.csr_rf.mstatus[3] == 1'b1, "mstatus.MIE set");

    // Request interrupt while PC 0x40 is the current visible decode PC.
    // The expected resume address is PC 0x44.
    fork
        begin : wait_for_target_pc
            repeat (120) begin
                @(posedge clk);
                if (dut.instr_PC_S12 == 32'h00000040) begin
                    @(negedge clk);
                    irq[7] = 1'b1;
                    disable target_timeout;
                end
            end
        end
        begin : target_timeout
            repeat (130) @(posedge clk);
            check(1'b0, "observed target PC 0x40 before requesting interrupt");
        end
    join

    fork
        begin : wait_for_ack
            repeat (50) begin
                @(posedge clk);
                if (irq_ack) begin
                    #1;
                    check(irq_id == 5'd7, "timer interrupt acknowledged");
                    check(dut.s1.csr_rf.mcause == 32'h80000007, "mcause captured timer interrupt");
                    check(dut.s1.csr_rf.mepc == 32'h00000044, "mepc captured next instruction PC 0x44");
                    check(dut.s1.rf.regfile[21] != 32'd21, "instruction at mepc did not complete before trap");
                    @(negedge clk);
                    irq[7] = 1'b0;
                    disable ack_timeout;
                end
            end
        end
        begin : ack_timeout
            repeat (55) @(posedge clk);
            check(1'b0, "irq_ack observed after target PC request");
        end
    join

    // Let handler read mepc and return. After mret, execution should resume
    // at 0x44, so x21 and x22 should be written by the normal main program.
    repeat (100) @(posedge clk);

    check(dut.s1.rf.regfile[20] == 32'd20, "instruction before mepc completed");
    check(dut.s1.rf.regfile[7] == 32'h00000044, "handler read mepc as 0x44");
    check(dut.s1.rf.regfile[8] == 32'd42, "handler body executed");
    check(dut.s1.rf.regfile[21] == 32'd21, "mret resumed at instruction stored in mepc");
    check(dut.s1.rf.regfile[22] == 32'd22, "instruction after mepc executed after return");
    check(dut.s1.rf.regfile[21] != 32'd99, "handler fall-through poison was not executed");

    $display("ALL TEST6 MEPC NEXT-PC RESUME TESTS PASSED");
    $finish;
end

initial begin
    $dumpfile("test6.vcd");
    $dumpvars(0, test6);
end

endmodule
