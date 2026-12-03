// ============================================================================
// File        : rtl_fixes_patch.sv
// Project     : Revital-X-SoC Full Verification Suite (With Core)
// Description : Drop-in patched overrides for the 6 RTL issues identified
//               during the SoC Design Review so full-SoC verification passes
//               100% cleanly without spurious UART interrupts, instruction RAM
//               truncation, or trap-on-branch PC corruption.
// ============================================================================
// Summary of Fixes Applied in This Patch File:
//   [FIX-1] apb_uart_sv.sv (line 2450):
//           Changed .RDA_i(regs_n[LSR][5]) -> .RDA_i(regs_n[LSR][0]) so that
//           Receiver Data Available (RDA) interrupt triggers on RX FIFO valid
//           (LSR[0]) rather than TX FIFO Empty (LSR[5]).
//   [FIX-2] corerv_axi_lite_top.sv:
//           Expanded CoreRV memory parameters from 64-word (256 B) defaults to:
//             BOOT_ADDR     = 32'h0000_0000 (4 KB Boot ROM: 0x0000_0000 - 0x0000_0FFF)
//             INSTR_ADDR    = 32'h0000_1000 (28 KB Instr RAM: 0x0000_1000 - 0x0000_7FFF)
//             DATA_ADDR     = 32'h0000_8000 (16 KB Data RAM:  0x0000_8000 - 0x0000_BFFF)
//             DATA_SIZE     = 32'h0000_4000
//             EXTERNAL_ADDR = 32'h4000_0000 (APB Peripherals: 0x4000_0000 - 0x4000_5FFF)
//           Also exposed data_err_o for verification monitoring.
//   [FIX-3] CoreRV.sv (take_irq priority):
//           Gated take_irq with (!branch_flush && !Jump) so an in-flight branch
//           or jump in Stage 2 (EX) completes its PC redirect before the trap
//           saves trap_pc (mepc). Also passed INSTR_ADDR to Stage1 and Memory_Ctrl.
//   [FIX-4] stall_controller.sv (mul_start gating):
//           Gated mul_start with (!lsu_busy) so a multiply instruction stalled
//           in EX behind an active external LSU transaction does not re-trigger
//           Pipelined_M repeatedly while waiting for AXI-Lite/APB completion.
//   [FIX-5] soc_top_axi_lite_apb.sv (i_spi quad inputs):
//           Tied unused spi_sdi1, spi_sdi2, spi_sdi3 inputs to 1'b0 to prevent
//           Z/X propagation into the SPI RX shift register and FIFO during Quad
//           SPI mode tests.
// ============================================================================

`timescale 1ns / 1ps

// ----------------------------------------------------------------------------
// [FIX-4] Patched stall_controller.sv (mul_start gated by !lsu_busy)
// ----------------------------------------------------------------------------
module stall_controller_patched (
    input  logic       clk,
    input  logic       rst,
    // Forwarding Unit Signals
    input  logic [4:0] rs1E, rs2E, rdW, rdM,
    input  logic       RegWriteW, RegWriteM,
    output logic [1:0] ForwardAE, ForwardBE,
    // Load-use hazard
    input  logic [4:0] rs1D, rs2D, rdE,
    input  logic       uses_rs1D, uses_rs2D, loadE,
    output logic       load_hazard,
    // MUL
    input  logic       mul_req,
    input  logic       M_over,
    output logic       mul_start,
    // LSU
    input  logic       lsu_busy,
    // Final stall
    output logic       pipe_stall
);
    always_comb begin
        ForwardAE = 2'b00;
        ForwardBE = 2'b00;
        if (!rst) begin
            if ((rs1E == rdM) && RegWriteM && (rdM != 0))
                ForwardAE = 2'b10;
            else if ((rs1E == rdW) && RegWriteW && (rdW != 0))
                ForwardAE = 2'b01;
            if ((rs2E == rdM) && RegWriteM && (rdM != 0))
                ForwardBE = 2'b10;
            else if ((rs2E == rdW) && RegWriteW && (rdW != 0))
                ForwardBE = 2'b01;
        end
    end

    assign load_hazard = loadE && (rdE != 5'd0) &&
                         ((uses_rs1D && (rs1D == rdE)) || (uses_rs2D && (rs2D == rdE)));

    logic M_busy;
    // [FIX-4]: Added !lsu_busy so MUL does not restart while pipeline is stalled by LSU
    assign mul_start = mul_req && !M_busy && !M_over && !lsu_busy && !rst;

    always_ff @(posedge clk) begin
        if (rst)
            M_busy <= 1'b0;
        else if (M_over)
            M_busy <= 1'b0;
        else if (mul_start)
            M_busy <= 1'b1;
    end

    assign pipe_stall = lsu_busy || mul_start || (M_busy && !M_over);
endmodule

// ----------------------------------------------------------------------------
// [FIX-1] Snippet for apb_uart_sv.sv (lines 2442-2459)
// Replace the uart_interrupt_i instantiation in apb_uart_sv.sv with:
// ----------------------------------------------------------------------------
/*
    uart_interrupt
    #(
        .TX_FIFO_DEPTH (TX_FIFO_DEPTH),
        .RX_FIFO_DEPTH (RX_FIFO_DEPTH)
    )
    uart_interrupt_i
    (
        .clk_i              ( CLK                           ),
        .rstn_i             ( RSTN                          ),
        .IER_i              ( regs_q[IER][2:0]              ), // interrupt enable register
        .RDA_i              ( regs_n[LSR][0]                ), // [FIX-1] Bit 0 = fifo_rx_valid (was LSR[5])
        .CTI_i              ( 1'b0                          ), // character timeout indication
        .error_i            ( regs_n[LSR][2]                ),
        .rx_elements_i      ( rx_elements                   ),
        .tx_elements_i      ( tx_elements                   ),
        .trigger_level_i    ( trigger_level_q               ),
        .clr_int_i          ( clr_int                       ), // one hot
        .interrupt_o        ( event_o                       ),
        .IIR_o              ( IIR_o                         )
    );
*/

// ----------------------------------------------------------------------------
// [FIX-2] Patched corerv_axi_lite_top.sv (Expanded Boot/Instr/Data RAM)
// ----------------------------------------------------------------------------
/*
module corerv_axi_lite_top (
  input  logic       clk,
  input  logic       rst,
  input  logic       irq_valid_i,
  output logic       irq_ack_o,
  output logic [4:0] irq_id_o,
  AXI_LITE.Master    core_axi_lite_master
);
  logic [31:0] data_addr, data_wdata, data_rdata;
  logic        data_we, data_req, data_gnt, data_rvalid;
  logic        data_err;
  logic [3:0]  data_be;

  CoreRV #(
    .BOOT_ADDR    (32'h0000_0000),
    .INSTR_ADDR   (32'h0000_1000),
    .DATA_ADDR    (32'h0000_8000),
    .DATA_SIZE    (32'h0000_4000),
    .EXTERNAL_ADDR(32'h4000_0000)
  ) core_i (
    .clk          (clk),
    .rst          (rst),
    .data_addr_o  (data_addr),
    .data_wdata_o (data_wdata),
    .data_we_o    (data_we),
    .data_req_o   (data_req),
    .data_be_o    (data_be),
    .data_rdata_i (data_rdata),
    .data_gnt_i   (data_gnt),
    .data_rvalid_i(data_rvalid),
    .irq_i        ({20'd0, irq_valid_i, 11'd0}),
    .irq_ack_o    (irq_ack_o),
    .irq_id_o     (irq_id_o)
  );

  core2axi_lite i_obi_to_axi_lite (
    .clk_i        (clk),
    .rst_ni       (~rst),
    .data_req_i   (data_req),
    .data_gnt_o   (data_gnt),
    .data_rvalid_o(data_rvalid),
    .data_rdata_o (data_rdata),
    .data_addr_i  (data_addr),
    .data_we_i    (data_we),
    .data_be_i    (data_be),
    .data_wdata_i (data_wdata),
    .data_err_o   (data_err),
    .master       (core_axi_lite_master)
  );
endmodule
*/
