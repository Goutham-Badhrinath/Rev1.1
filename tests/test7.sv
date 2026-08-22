`timescale 1ns/1ps

// TEST7: Interrupt during normal straight-line instruction flow.
// Why this matters:
//   Before fixing bubble/flush interrupt timing, we should prove the simpler
//   case: if the core is executing ordinary non-redirecting instructions, an
//   interrupt should capture a real main-program PC in mepc and return there.
//
// What this test intentionally avoids:
//   No branch, no jal, no load-use stall, no multiplier stall near interrupt
//   request. This isolates "normal instruction flow" from bubble/flush cases.
//
// Pass meaning:
//   The core interrupt path works when decode has a real instruction/PC.
//   If this passes but test6 fails, then the remaining problem is specifically
//   interrupt acceptance during invalid/bubble PC windows.
module test7;

logic clk;
logic rst;
logic [31:0] irq;
logic irq_ack;
logic [4:0] irq_id;
logic [31:0] captured_mepc;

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
        $display("  x6=%h x7=%h x8=%h x20=%h x21=%h x22=%h x23=%h x24=%h",
                 dut.s1.rf.regfile[6],
                 dut.s1.rf.regfile[7],
                 dut.s1.rf.regfile[8],
                 dut.s1.rf.regfile[20],
                 dut.s1.rf.regfile[21],
                 dut.s1.rf.regfile[22],
                 dut.s1.rf.regfile[23],
                 dut.s1.rf.regfile[24]);
        $fatal;
    end else begin
        $display("PASS: %s", message);
    end
endtask

initial begin
    clk = 1'b0;
    rst = 1'b1;
    irq = 32'd0;
    captured_mepc = 32'd0;

    for (int i = 0; i < 256; i++)
        dut.s1.instr_mem.ram1.mem[i] = 32'h00000013; // nop

    // CSR setup for machine timer interrupt.
    dut.s1.instr_mem.ram1.mem[0]  = 32'h08000093; // addi  x1, x0, 0x80
    dut.s1.instr_mem.ram1.mem[1]  = 32'h30509073; // csrw  mtvec, x1
    dut.s1.instr_mem.ram1.mem[2]  = 32'h08000113; // addi  x2, x0, 0x80
    dut.s1.instr_mem.ram1.mem[3]  = 32'h30411073; // csrw  mie, x2
    dut.s1.instr_mem.ram1.mem[4]  = 32'h00800193; // addi  x3, x0, 0x8
    dut.s1.instr_mem.ram1.mem[5]  = 32'h3001a073; // csrs  mstatus, x3

    // Straight-line main program. No redirect instructions before PC 0x60.
    dut.s1.instr_mem.ram1.mem[16] = 32'h01400a13; // PC 0x40: addi x20, x0, 20
    dut.s1.instr_mem.ram1.mem[17] = 32'h01500a93; // PC 0x44: addi x21, x0, 21
    dut.s1.instr_mem.ram1.mem[18] = 32'h01600b13; // PC 0x48: addi x22, x0, 22
    dut.s1.instr_mem.ram1.mem[19] = 32'h01700b93; // PC 0x4c: addi x23, x0, 23
    dut.s1.instr_mem.ram1.mem[20] = 32'h01800c13; // PC 0x50: addi x24, x0, 24
    dut.s1.instr_mem.ram1.mem[21] = 32'h01900c93; // PC 0x54: addi x25, x0, 25
    dut.s1.instr_mem.ram1.mem[22] = 32'h01a00d13; // PC 0x58: addi x26, x0, 26
    dut.s1.instr_mem.ram1.mem[23] = 32'h01b00d93; // PC 0x5c: addi x27, x0, 27
    dut.s1.instr_mem.ram1.mem[24] = 32'h0000006f; // PC 0x60: jal  x0, 0, after the checked region

    // Trap handler at mtvec=0x80.
    dut.s1.instr_mem.ram1.mem[32] = 32'h34202373; // csrr  x6, mcause
    dut.s1.instr_mem.ram1.mem[33] = 32'h341023f3; // csrr  x7, mepc
    dut.s1.instr_mem.ram1.mem[34] = 32'h02a00413; // addi  x8, x0, 42
    dut.s1.instr_mem.ram1.mem[35] = 32'h30200073; // mret
    dut.s1.instr_mem.ram1.mem[36] = 32'h06300413; // addi  x8, x0, 99, poison after mret

    repeat (4) @(posedge clk);
    @(negedge clk);
    rst = 1'b0;

    wait (dut.s1.csr_rf.mtvec == 32'h00000080);
    wait (dut.s1.csr_rf.mie[7] == 1'b1);
    wait (dut.s1.csr_rf.mstatus[3] == 1'b1);

    check(dut.s1.csr_rf.mtvec == 32'h00000080, "mtvec programmed to 0x80");
    check(dut.s1.csr_rf.mie[7] == 1'b1, "mie.MTIE set");
    check(dut.s1.csr_rf.mstatus[3] == 1'b1, "mstatus.MIE set");

    // Raise the interrupt while straight-line arithmetic instructions are in
    // flight. The ack monitor is armed before irq[7] is asserted because
    // irq_ack_o is combinational and can rise in the same timestep as irq[7].
    fork
        begin : wait_for_normal_region
            repeat (120) begin
                @(posedge clk);
                if (dut.instr_PC_S12 >= 32'h00000040 &&
                    dut.instr_PC_S12 <= 32'h00000050) begin
                    @(negedge clk);
                    irq[7] = 1'b1;
                    disable normal_region_timeout;
                    disable wait_for_normal_region;
                end
            end
        end
        begin : normal_region_timeout
            repeat (130) @(posedge clk);
            check(1'b0, "observed normal straight-line region before requesting interrupt");
        end
        begin : wait_for_ack
            // Use wait instead of @(posedge irq_ack) so this also works if
            // irq_ack is already high in the same timestep irq[7] is asserted.
            wait (irq_ack === 1'b1);
            @(posedge clk);
            #1;
            captured_mepc = dut.s1.csr_rf.mepc;
            check(irq_id == 5'd7, "timer interrupt acknowledged");
            check(dut.s1.csr_rf.mcause == 32'h80000007, "mcause captured timer interrupt");
            check(captured_mepc != 32'h00000000, "mepc is not a bubble/reset PC");
            check(captured_mepc >= 32'h00000040 &&
                  captured_mepc <= 32'h00000060,
                  "mepc points into straight-line main program");
            irq[7] = 1'b0;
            disable ack_timeout;
            disable wait_for_ack;
        end
        begin : ack_timeout
            repeat (180) @(posedge clk);
            check(1'b0, "irq_ack observed during normal instruction flow");
        end
    join

    repeat (100) @(posedge clk);

    check(dut.s1.rf.regfile[6] == 32'h80000007, "handler read timer mcause");
    check(dut.s1.rf.regfile[7] == captured_mepc, "handler read same mepc captured at trap entry");
    check(dut.s1.rf.regfile[8] == 32'd42, "handler body executed");
    check(dut.s1.rf.regfile[8] != 32'd99, "handler fall-through poison was not executed");

    $display("Captured mepc = %h", captured_mepc);
    $display("ALL TEST7 NORMAL INSTRUCTION INTERRUPT TESTS PASSED");
    $finish;
end

initial begin
    $dumpfile("test7.vcd");
    $dumpvars(0, test7);
end

endmodule
