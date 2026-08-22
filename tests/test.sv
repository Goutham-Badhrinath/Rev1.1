`timescale 1ns/1ps

module test;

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
        $display("  time=%0t PC=%h irq_ack=%b irq_id=%0d",
                 $time, dut.Mem_Ctrl_PC, irq_ack, irq_id);
        $display("  mstatus=%h mie=%h mip=%h mtvec=%h mepc=%h mcause=%h",
                 dut.s1.csr_rf.mstatus,
                 dut.s1.csr_rf.mie,
                 dut.s1.csr_rf.mip_i,
                 dut.s1.csr_rf.mtvec,
                 dut.s1.csr_rf.mepc,
                 dut.s1.csr_rf.mcause);
        $fatal;
    end else begin
        $display("PASS: %s", message);
    end
endtask

initial begin
    clk = 1'b0;
    rst = 1'b1;
    irq = 32'd0;

    // -------------------------------------------------
    // Machine timer interrupt smoke test
    //
    // Main program at 0x00000000:
    //   mtvec    = 0x80
    //   mie.MTIE = 1
    //   mstatus.MIE = 1
    //   run marker instructions, then idle loop
    //
    // Trap handler at 0x00000080:
    //   x6 = mcause
    //   x7 = mepc
    //   x8 = 42
    //   mret
    // -------------------------------------------------

    for (int i = 0; i < 256; i++)
        dut.s1.instr_mem.ram1.mem[i] = 32'h00000013; // nop

    dut.s1.instr_mem.ram1.mem[0]  = 32'h08000093; // addi  x1, x0, 0x80
    dut.s1.instr_mem.ram1.mem[1]  = 32'h30509073; // csrw  mtvec, x1
    dut.s1.instr_mem.ram1.mem[2]  = 32'h08000113; // addi  x2, x0, 0x80
    dut.s1.instr_mem.ram1.mem[3]  = 32'h30411073; // csrw  mie, x2
    dut.s1.instr_mem.ram1.mem[4]  = 32'h00800193; // addi  x3, x0, 0x8
    dut.s1.instr_mem.ram1.mem[5]  = 32'h3001a073; // csrs  mstatus, x3
    dut.s1.instr_mem.ram1.mem[6]  = 32'h00b00213; // addi  x4, x0, 11
    dut.s1.instr_mem.ram1.mem[7]  = 32'h01600493; // addi  x9, x0, 22
    dut.s1.instr_mem.ram1.mem[8]  = 32'h0000006f; // jal   x0, 0

    dut.s1.instr_mem.ram1.mem[32] = 32'h34202373; // csrr  x6, mcause
    dut.s1.instr_mem.ram1.mem[33] = 32'h341023f3; // csrr  x7, mepc
    dut.s1.instr_mem.ram1.mem[34] = 32'h02a00413; // addi  x8, x0, 42
    dut.s1.instr_mem.ram1.mem[35] = 32'h30200073; // mret
    dut.s1.instr_mem.ram1.mem[36] = 32'h06300493; // addi  x9, x0, 99 (poison)

    repeat (4) @(posedge clk);
    @(negedge clk);
    rst = 1'b0;

    // Let the CSR setup commit through the pipeline.
    repeat (55) @(posedge clk);

    check(dut.s1.csr_rf.mtvec == 32'h00000080, "mtvec programmed to 0x80");
    check(dut.s1.csr_rf.mie[7] == 1'b1, "mie.MTIE set");
    check(dut.s1.csr_rf.mstatus[3] == 1'b1, "mstatus.MIE set before interrupt");

    @(negedge clk);
    irq[7] = 1'b1;

    fork
        begin : wait_for_ack
            repeat (40) begin
                @(posedge clk);
                if (irq_ack) begin
                    #1;
                    check(irq_id == 5'd7, "timer interrupt id acknowledged");
                    check(dut.s1.csr_rf.mcause == 32'h80000007, "mcause captured machine timer interrupt");
                    check(dut.s1.csr_rf.mstatus[3] == 1'b0, "mstatus.MIE cleared on trap entry");
                    check(dut.s1.csr_rf.mstatus[7] == 1'b1, "mstatus.MPIE captured previous MIE");
                    check(dut.s1.csr_rf.mepc[31:2] != 30'd0, "mepc captured a nonzero resume PC");
                    @(negedge clk);
                    irq[7] = 1'b0;
                    disable wait_timeout;
                end
            end
        end
        begin : wait_timeout
            repeat (45) @(posedge clk);
            check(1'b0, "irq_ack observed");
        end
    join

    // Allow the trap handler to read CSRs and execute mret.
    repeat (80) @(posedge clk);

    check(dut.s1.rf.regfile[6] == 32'h80000007, "handler read mcause into x6");
    check(dut.s1.rf.regfile[7] == dut.s1.csr_rf.mepc, "handler read mepc into x7");
    check(dut.s1.rf.regfile[8] == 32'd42, "handler body executed");
    check(dut.s1.rf.regfile[9] != 32'd99, "instruction after mret in handler was not executed");
    check(dut.s1.csr_rf.mstatus[3] == 1'b1, "mstatus.MIE restored by mret");

    $display("--- Interrupt Test Summary ---");
    $display("PC      = %h", dut.Mem_Ctrl_PC);
    $display("mstatus = %h", dut.s1.csr_rf.mstatus);
    $display("mie     = %h", dut.s1.csr_rf.mie);
    $display("mip     = %h", dut.s1.csr_rf.mip_i);
    $display("mtvec   = %h", dut.s1.csr_rf.mtvec);
    $display("mepc    = %h", dut.s1.csr_rf.mepc);
    $display("mcause  = %h", dut.s1.csr_rf.mcause);
    $display("x6      = %h", dut.s1.rf.regfile[6]);
    $display("x7      = %h", dut.s1.rf.regfile[7]);
    $display("x8      = %h", dut.s1.rf.regfile[8]);
    $display("x9      = %h", dut.s1.rf.regfile[9]);
    $display("ALL INTERRUPT TESTS PASSED");

    $finish;
end

initial begin
    $dumpfile("waves.vcd");
    $dumpvars(0, test);
end

endmodule
