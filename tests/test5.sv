`timescale 1ns/1ps

// TEST5: Machine external interrupt alone.
// Why this matters:
//   Sensor/GPIO/peripheral interrupt aggregators normally feed the core through
//   MEIP/irq_i[11]. This verifies the external interrupt path without timer
//   priority effects.
module test5;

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

    // Enable only MEIE(bit 11), raise irq_i[11], and verify mcause/irq_id.
    // addi x2,x0,-2048 creates 0xffff_f800, whose masked mie value keeps bit 11.
    for (int i = 0; i < 256; i++) dut.s1.instr_mem.ram1.mem[i] = 32'h00000013;
    dut.s1.instr_mem.ram1.mem[0]  = 32'h08000093; // addi x1,x0,0x80
    dut.s1.instr_mem.ram1.mem[1]  = 32'h30509073; // csrw mtvec,x1
    dut.s1.instr_mem.ram1.mem[2]  = 32'h80000113; // addi x2,x0,-2048
    dut.s1.instr_mem.ram1.mem[3]  = 32'h30411073; // csrw mie,x2
    dut.s1.instr_mem.ram1.mem[4]  = 32'h00800193; // addi x3,x0,8
    dut.s1.instr_mem.ram1.mem[5]  = 32'h3001a073; // csrs mstatus,x3
    dut.s1.instr_mem.ram1.mem[6]  = 32'h0000006f; // jal x0,0
    dut.s1.instr_mem.ram1.mem[32] = 32'h34202373; // csrr x6,mcause
    dut.s1.instr_mem.ram1.mem[33] = 32'h34402573; // csrr x10,mip
    dut.s1.instr_mem.ram1.mem[34] = 32'h30200073; // mret

    repeat (4) @(posedge clk);
    @(negedge clk); rst = 1'b0;
    repeat (55) @(posedge clk);

    check(dut.s1.csr_rf.mie[11] == 1'b1, "mie.MEIE set");
    check(dut.s1.csr_rf.mstatus[3] == 1'b1, "global MIE set");

    @(negedge clk); irq[11] = 1'b1;

    fork
        begin : wait_for_ack
            repeat (40) begin
                @(posedge clk);
                if (irq_ack) begin
                    #1;
                    check(irq_id == 5'd11, "external interrupt id acknowledged");
                    check(dut.s1.csr_rf.mcause == 32'h8000000b, "mcause captured external interrupt");
                    check(dut.s1.csr_rf.mstatus[3] == 1'b0, "MIE cleared on external trap entry");
                    @(negedge clk); irq[11] = 1'b0;
                    disable wait_timeout;
                end
            end
        end
        begin : wait_timeout
            repeat (45) @(posedge clk);
            check(1'b0, "external irq_ack observed");
        end
    join

    repeat (70) @(posedge clk);
    check(dut.s1.rf.regfile[6] == 32'h8000000b, "handler read external mcause");
    check(dut.s1.csr_rf.mstatus[3] == 1'b1, "mret restored MIE after external interrupt");

    $display("ALL TEST5 EXTERNAL INTERRUPT TESTS PASSED");
    $finish;
end

initial begin
    $dumpfile("test5.vcd");
    $dumpvars(0, test5);
end

endmodule
