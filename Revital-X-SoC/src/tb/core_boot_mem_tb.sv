`timescale 1ns/1ps

// Smoke test for FPGA-style $readmemh initialization and the automatic
// transition from boot RAM to instruction RAM.
module core_boot_mem_tb;
  logic clk = 1'b0;
  logic rst = 1'b1;
  logic [31:0] data_addr, data_wdata;
  logic data_we, data_req;
  logic [3:0] data_be;

  always #5 clk = ~clk;

  CoreRV #(
    .BOOT_ADDR       (32'h0000_0000),
    .INSTR_ADDR      (32'h0000_0400),
    .DATA_ADDR       (32'h0000_1000),
    .DATA_SIZE       (32'h0000_1000),
    .EXTERNAL_ADDR   (32'h4000_0000),
    .BOOT_INIT_FILE  ("firmware/max30102_boot.mem"),
    .INSTR_INIT_FILE ("firmware/max30102_main.mem")
  ) dut (
    .clk,
    .rst,
    .data_addr_o  (data_addr),
    .data_wdata_o (data_wdata),
    .data_we_o    (data_we),
    .data_req_o   (data_req),
    .data_be_o    (data_be),
    .data_rdata_i ('0),
    .data_gnt_i   (1'b1),
    .data_rvalid_i(1'b0),
    .irq_i        ('0),
    .irq_ack_o    (),
    .irq_id_o     ()
  );

  // The generated firmware initializes data RAM first, then accesses the I2C
  // controller.  This test acknowledges requests but does not model reads;
  // it stops at the first externally addressed transfer.
  always @(posedge clk) begin
    if (!rst) begin
      assert (!$isunknown(dut.boot_mode))
        else $fatal(1, "boot_mode became X/Z");
      assert (!$isunknown(dut.Mem_Ctrl_PC))
        else $fatal(1, "program counter became X/Z");
    end
  end

  initial begin
    #1;
    assert (dut.s1.instr_mem.ram1.mem[0] == 32'h4000_006f)
      else $fatal(1, "Boot image does not jump to 0x00000400");
    assert (dut.s1.instr_mem.ram3.mem[0] == 32'h0000_2117)
      else $fatal(1, "Generated instruction image was not loaded into ram3");

    repeat (5) @(posedge clk);
    rst = 1'b0;

    repeat (200) begin
      @(posedge clk);
      if (!dut.boot_mode) begin
        // Startup first clears data RAM.  The first external request must be
        // the I2C prescaler write at 0x4000_1000.
        repeat (300) begin
          @(posedge clk);
          assert (dut.boot_mode == 1'b0)
            else $fatal(1, "Core returned to boot mode");
          if (data_req && data_addr >= 32'h4000_0000) begin
            assert (data_addr == 32'h4000_1000)
              else $fatal(1, "First external firmware access was %h, expected I2C prescaler", data_addr);
            assert (data_we && data_wdata == 32'd49 && data_be == 4'b1111)
              else $fatal(1, "I2C prescaler write is malformed: we=%b data=%h be=%b", data_we, data_wdata, data_be);
            $display("PASS: boot image loaded, CoreRV entered instruction RAM, and firmware issued I2C prescaler=49.");
            $finish;
          end
        end
        $fatal(1, "Timed out waiting for generated firmware to access I2C");
      end
    end

    $fatal(1, "Timed out waiting for boot-to-instruction-RAM handoff");
  end
endmodule
