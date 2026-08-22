`timescale 1ns/1ps

// TEST3: Pending and enabled source is blocked by global mstatus.MIE=0.
// Why this matters:
//   Zephyr-style critical sections rely on global interrupt masking. A source
//   may be enabled in mie and pending in mip, but the core must not trap until
//   mstatus.MIE is set.
module test3;

logic clk;
logic rst;
logic [31:0] irq;
logic irq_ack;
logic [4:0] irq_id;

CoreRV dut (
    .clk(clk), .rst(rst),
    .data_addr_o(), .data_wdata_o(), .data_we_o(), .data_req_o(), .data_be_o(),
    .data_rdata_i(32'd0), .data_gnt_i(1'b0), .data_rvalid_i(1'b0),
    .irq_i(irq), .irq_ack_o(irq_ack), .irq_id_o(irq_id)
);

always #5 clk = ~clk;

task automatic check(input bit condition, input string message);
    if (!condition) begin
        $display("FAIL: %s", message);
        $display("  time=%0t PC=%h irq_ack=%b irq_id=%0d", $time, dut.Mem_Ctrl_PC, irq_ack, irq_id);
        $display("  mstatus=%h mie=%h mip=%h mtvec=%h mepc=%h mcause=%h",
                 dut.s1.csr_rf.mstatus, dut.s1.csr_rf.mie, dut.s1.csr_rf.mip_i,
                 dut.s1.csr_rf.mtvec, dut.s1.csr_rf.mepc, dut.s1.csr_rf.mcause);
        $fatal;
    end else $display("PASS: %s", message);
endtask

initial begin
    clk = 1'b0;
    rst = 1'b1;
    irq = 32'd0;

    // mie.MTIE is enabled, but mstatus is explicitly cleared. irq_i[7] should
    // become pending in mip, but irq_req must stay masked by global MIE=0.
    for (int i = 0; i < 128; i++) dut.s1.instr_mem.ram1.mem[i] = 32'h00000013;
    dut.s1.instr_mem.ram1.mem[0]  = 32'h08000093; // addi x1,x0,0x80
    dut.s1.instr_mem.ram1.mem[1]  = 32'h30509073; // csrw mtvec,x1
    dut.s1.instr_mem.ram1.mem[2]  = 32'h08000113; // addi x2,x0,0x80
    dut.s1.instr_mem.ram1.mem[3]  = 32'h30411073; // csrw mie,x2
    dut.s1.instr_mem.ram1.mem[4]  = 32'h00000193; // addi x3,x0,0
    dut.s1.instr_mem.ram1.mem[5]  = 32'h30019073; // csrw mstatus,x3
    dut.s1.instr_mem.ram1.mem[6]  = 32'h01100693; // addi x13,x0,17
    dut.s1.instr_mem.ram1.mem[7]  = 32'h0000006f; // jal x0,0
    dut.s1.instr_mem.ram1.mem[32] = 32'h02a00413; // addi x8,x0,42, must not run
    dut.s1.instr_mem.ram1.mem[33] = 32'h30200073; // mret

    repeat (4) @(posedge clk);
    @(negedge clk); rst = 1'b0;
    repeat (55) @(posedge clk);

    check(dut.s1.csr_rf.mie[7] == 1'b1, "mie.MTIE is enabled");
    check(dut.s1.csr_rf.mstatus[3] == 1'b0, "global mstatus.MIE is disabled");

    @(negedge clk); irq[7] = 1'b1;
    repeat (80) @(posedge clk);

    check(irq_ack == 1'b0, "no timer irq_ack when global MIE is disabled");
    check(dut.s1.csr_rf.mip_i[7] == 1'b1, "mip.MTIP reflects raw pending timer interrupt");
    check(dut.s1.csr_rf.mcause == 32'h00000000, "mcause unchanged without trap");
    check(dut.s1.rf.regfile[8] != 32'd42, "trap handler did not execute");
    check(dut.s1.rf.regfile[13] == 32'd17, "main program continued normally");

    $display("ALL TEST3 GLOBAL MIE DISABLE TESTS PASSED");
    $finish;
end

initial begin
    $dumpfile("test3.vcd");
    $dumpvars(0, test3);
end

endmodule
