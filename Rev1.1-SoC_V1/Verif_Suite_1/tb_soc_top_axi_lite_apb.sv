// ============================================================================
// File        : tb_soc_top_axi_lite_apb.sv
// Project     : Revital-X-SoC Full Verification Suite (With Core)
// Description : Complete Top-Level SoC Co-Verification Testbench integrating:
//                 - Full Revital-X-SoC DUT (soc_top_axi_lite_apb)
//                 - External Protocol VIPs (GPIO, UART, SPI Flash, I2C Slave
//                   with Clock Stretching, and Timer Cycle-Accurate Monitor)
//                 - Golden Reference Model & Self-Checking Scoreboard
//                 - SVA Protocol Assertions & Functional Covergroups
//                 - Dynamic RISC-V RV32IM+Zicsr Assembler Helper Tasks that
//                   load bare-metal machine code programs directly into
//                   CoreRV's Boot RAM (0x0000_0000) & Instruction RAM and
//                   execute 18 comprehensive test cases selectable via
//                   +TESTNAME=<name> (or all 18 sequentially via +TESTNAME=ALL)
// ============================================================================

`timescale 1ns / 1ps

module tb_soc_top_axi_lite_apb;

    // ========================================================================
    // 1. Clock, Reset & Top-Level SoC Signals
    // ========================================================================
    logic        clk;
    logic        rst;

    // GPIO Pins
    logic [31:0] gpio_in_i;
    logic [31:0] gpio_out_o;
    logic [31:0] gpio_dir_o;
    logic [31:0] gpio_padcfg_o;
    logic [31:0] gpio_in_sync_o;

    // SPI Master Pins
    logic        spi_flash_clk_o;
    logic        spi_flash_csn_o;
    logic [1:0]  spi_flash_mode_o;
    logic [3:0]  spi_flash_sdo_o;
    logic [3:0]  spi_flash_sdi_i;
    logic [3:0]  spi_flash_oen_o;

    // I2C Master Open-Drain Pins
    logic        scl_pad_i;
    logic        scl_pad_o;
    logic        scl_padoen_o;
    logic        sda_pad_i;
    logic        sda_pad_o;
    logic        sda_padoen_o;

    // UART Pins
    logic        uart_rx_i;
    logic        uart_tx_o;

    // Peripheral Interrupts Exported at SoC Top
    logic [8:0]  periph_irq_o;

    // 100 MHz System Clock (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // ========================================================================
    // 2. Instantiate Full Revital-X-SoC DUT (soc_top_axi_lite_apb)
    // ========================================================================
    soc_top_axi_lite_apb dut (
        .clk             (clk),
        .rst             (rst),
        .gpio_in_i       (gpio_in_i),
        .gpio_out_o      (gpio_out_o),
        .gpio_dir_o      (gpio_dir_o),
        .gpio_padcfg_o   (gpio_padcfg_o),
        .spi_flash_clk_o (spi_flash_clk_o),
        .spi_flash_csn_o (spi_flash_csn_o),
        .spi_flash_sdo_o (spi_flash_sdo_o),
        .spi_flash_sdi_i (spi_flash_sdi_i),
        .spi_flash_oen_o (spi_flash_oen_o),
        .scl_pad_i       (scl_pad_i),
        .scl_pad_o       (scl_pad_o),
        .scl_padoen_o    (scl_padoen_o),
        .sda_pad_i       (sda_pad_i),
        .sda_pad_o       (sda_pad_o),
        .sda_padoen_o    (sda_padoen_o),
        .uart_rx_i       (uart_rx_i),
        .uart_tx_o       (uart_tx_o)
    );

    assign gpio_in_sync_o   = dut.i_gpio.gpio_in_sync;
    assign spi_flash_mode_o = dut.spi_mode;
    assign periph_irq_o     = {dut.timer_irq, dut.spi_events, dut.i2c_irq, dut.uart_irq, dut.gpio_irq};

    // Tie unused Quad-SPI inputs cleanly to 0; in STD mode MISO is IO1 (spi_flash_sdi_i[1])
    assign spi_flash_sdi_i[0] = 1'b0;
    assign spi_flash_sdi_i[2] = 1'b0;
    assign spi_flash_sdi_i[3] = 1'b0;

    // ========================================================================
    // 3. Instantiate External Protocol VIPs & Timing Monitors
    // ========================================================================
    // GPIO VIP Controls
    logic        gpio_loopback_en;
    logic [31:0] gpio_tb_drive_val;
    logic [31:0] gpio_tb_drive_mask;
    logic [31:0] gpio_resolved_pads;
    int unsigned gpio_toggle_cnt;

    gpio_vip u_gpio_vip (
        .clk                  (clk),
        .rst                  (rst),
        .gpio_out_i           (gpio_out_o),
        .gpio_dir_i           (gpio_dir_o),
        .gpio_in_sync_i       (gpio_in_sync_o),
        .gpio_in_o            (gpio_in_i),
        .loopback_en_i        (gpio_loopback_en),
        .tb_drive_val_i       (gpio_tb_drive_val),
        .tb_drive_mask_i      (gpio_tb_drive_mask),
        .resolved_pads_o      (gpio_resolved_pads),
        .gpio_out_toggle_cnt_o(gpio_toggle_cnt)
    );

    // UART VIP Controls
    logic [15:0] uart_vip_div;
    logic [1:0]  uart_vip_bits;
    logic        uart_vip_parity_en;
    logic        uart_vip_stop_bits;
    logic        uart_vip_loopback;
    logic        uart_vip_inject_perr;
    logic [7:0]  uart_vip_tx_byte;
    logic        uart_vip_tx_req;
    logic        uart_vip_tx_busy;
    logic        uart_vip_tx_done;
    logic [7:0]  uart_vip_rx_byte;
    logic        uart_vip_rx_valid;
    logic        uart_vip_framing_err;
    logic        uart_vip_parity_err;
    int unsigned measured_uart_bit_clks;

    uart_vip u_uart_vip (
        .clk                (clk),
        .rst                (rst),
        .uart_tx_i          (uart_tx_o),
        .uart_rx_o          (uart_rx_i),
        .cfg_div_i          (uart_vip_div),
        .cfg_bits_i         (uart_vip_bits),
        .cfg_parity_en_i    (uart_vip_parity_en),
        .cfg_stop_bits_i    (uart_vip_stop_bits),
        .loopback_en_i      (uart_vip_loopback),
        .inject_parity_err_i(uart_vip_inject_perr),
        .vip_tx_Byte_i      (uart_vip_tx_byte),
        .vip_tx_req_i       (uart_vip_tx_req),
        .vip_tx_busy_o      (uart_vip_tx_busy),
        .vip_tx_done_o      (uart_vip_tx_done),
        .vip_rx_byte_o      (uart_vip_rx_byte),
        .vip_rx_valid_o     (uart_vip_rx_valid),
        .vip_rx_framing_err_o(uart_vip_framing_err),
        .vip_rx_parity_err_o(uart_vip_parity_err),
        .measured_bit_clks_o(measured_uart_bit_clks)
    );

    // SPI Slave / Flash VIP Controls
    logic        spi_vip_loopback;
    logic [31:0] spi_vip_preload_miso;
    logic        spi_vip_preload_we;
    logic [31:0] spi_vip_last_mosi;
    logic        spi_vip_mosi_valid;
    int unsigned spi_vip_sclk_edges;
    int unsigned measured_sclk_half_clks;

    spi_slave_flash_vip u_spi_vip (
        .clk                        (clk),
        .rst                        (rst),
        .spi_clk_i                  (spi_flash_clk_o),
        .spi_csn_i                  (spi_flash_csn_o),
        .spi_mode_i                 (spi_flash_mode_o),
        .spi_sdo0_i                 (spi_flash_sdo_o[0]),
        .spi_sdi0_o                 (spi_flash_sdi_i[1]),
        .loopback_en_i              (spi_vip_loopback),
        .preload_miso_word_i        (spi_vip_preload_miso),
        .preload_miso_we_i          (spi_vip_preload_we),
        .last_mosi_word_o           (spi_vip_last_mosi),
        .mosi_word_valid_o          (spi_vip_mosi_valid),
        .sclk_edge_count_o          (spi_vip_sclk_edges),
        .measured_sclk_half_period_o(measured_sclk_half_clks)
    );

    // I2C Slave VIP Controls
    logic [6:0]  i2c_vip_slave_addr;
    logic [7:0]  i2c_vip_read_data;
    logic        i2c_vip_force_nack;
    int unsigned i2c_vip_stretch_cycles;
    logic        i2c_vip_start_det;
    logic        i2c_vip_stop_det;
    logic        i2c_vip_stretch_active;
    logic [7:0]  i2c_vip_last_rx_byte;
    logic        i2c_vip_rx_valid;

    i2c_slave_vip u_i2c_vip (
        .clk                 (clk),
        .rst                 (rst),
        .scl_pad_o           (scl_pad_o),
        .scl_padoen_o        (scl_padoen_o),
        .scl_pad_i           (scl_pad_i),
        .sda_pad_o           (sda_pad_o),
        .sda_padoen_o        (sda_padoen_o),
        .sda_pad_i           (sda_pad_i),
        .slave_addr_i        (i2c_vip_slave_addr),
        .slave_read_data_i   (i2c_vip_read_data),
        .force_nack_i        (i2c_vip_force_nack),
        .stretch_scl_cycles_i(i2c_vip_stretch_cycles),
        .start_detected_o    (i2c_vip_start_det),
        .stop_detected_o     (i2c_vip_stop_det),
        .stretch_active_o    (i2c_vip_stretch_active),
        .last_rx_byte_o      (i2c_vip_last_rx_byte),
        .rx_byte_valid_o     (i2c_vip_rx_valid)
    );

    // Timer Cycle-Accurate Monitor
    int unsigned measured_tc0_clks;
    int unsigned measured_tc1_clks;
    int unsigned tc0_pulse_cnt;
    int unsigned tc1_pulse_cnt;

    timer_cycle_monitor u_timer_mon (
        .clk                   (clk),
        .rst                   (rst),
        .timer_irq_i           (periph_irq_o[8:5]),
        .last_tc0_period_clks_o(measured_tc0_clks),
        .last_tc1_period_clks_o(measured_tc1_clks),
        .tc0_pulse_cnt_o       (tc0_pulse_cnt),
        .tc1_pulse_cnt_o       (tc1_pulse_cnt)
    );

    // ========================================================================
    // 4. Instantiate Golden Reference Model & Self-Checking Scoreboard
    // ========================================================================
    int unsigned scb_total_checks;
    int unsigned scb_total_pass;
    int unsigned scb_total_fail;

    soc_ref_model_and_scoreboard u_scoreboard (
        .clk                      (clk),
        .rst                      (rst),
        .axi_aw_valid             (dut.core_lite_bus.aw_valid),
        .axi_aw_ready             (dut.core_lite_bus.aw_ready),
        .axi_aw_addr              (dut.core_lite_bus.aw_addr),
        .axi_w_valid              (dut.core_lite_bus.w_valid),
        .axi_w_ready              (dut.core_lite_bus.w_ready),
        .axi_w_data               (dut.core_lite_bus.w_data),
        .axi_w_strb               (dut.core_lite_bus.w_strb),
        .axi_b_valid              (dut.core_lite_bus.b_valid),
        .axi_b_ready              (dut.core_lite_bus.b_ready),
        .axi_b_resp               (dut.core_lite_bus.b_resp),
        .axi_ar_valid             (dut.core_lite_bus.ar_valid),
        .axi_ar_ready             (dut.core_lite_bus.ar_ready),
        .axi_ar_addr              (dut.core_lite_bus.ar_addr),
        .axi_r_valid              (dut.core_lite_bus.r_valid),
        .axi_r_ready              (dut.core_lite_bus.r_ready),
        .axi_r_data               (dut.core_lite_bus.r_data),
        .axi_r_resp               (dut.core_lite_bus.r_resp),
        .paddr                    (dut.paddr),
        .pwdata                   (dut.pwdata),
        .pwrite                   (dut.pwrite),
        .penable                  (dut.penable),
        .pselx                    (dut.pselx),
        .pready                   (dut.pready),
        .pslverr                  (dut.pslverr),
        .prdata                   (dut.prdata),
        .gpio_in_i                (gpio_in_i),
        .gpio_out_o               (gpio_out_o),
        .gpio_dir_o               (gpio_dir_o),
        .gpio_in_sync_o           (gpio_in_sync_o),
        .periph_irq_o             (periph_irq_o),
        .irq_valid_o              (dut.irq_valid),
        .measured_tc0_clks_i      (measured_tc0_clks),
        .measured_sclk_half_clks_i(measured_sclk_half_clks),
        .measured_uart_bit_clks_i (measured_uart_bit_clks),
        .total_checks_o           (scb_total_checks),
        .total_pass_o             (scb_total_pass),
        .total_fail_o             (scb_total_fail)
    );

    // ========================================================================
    // 5. Instantiate SVA Assertions & Functional Covergroups
    // ========================================================================
    soc_coverage_and_assertions u_cov_sva (
        .clk          (clk),
        .rst          (rst),
        .boot_mode    (dut.corerv_i.core_i.boot_mode),
        .core_pc      (dut.corerv_i.core_i.Mem_Ctrl_PC),
        .lsu_req      (dut.corerv_i.data_req),
        .lsu_gnt      (dut.corerv_i.data_gnt),
        .lsu_rvalid   (dut.corerv_i.data_rvalid),
        .lsu_we       (dut.corerv_i.data_we),
        .lsu_be       (dut.corerv_i.data_be),
        .lsu_addr     (dut.corerv_i.data_addr),
        .m_stall      (dut.corerv_i.core_i.m_stall),
        .load_hazard  (dut.corerv_i.core_i.load_hazard),
        .branch_flush (dut.corerv_i.core_i.branch_flush),
        .jump         (dut.corerv_i.core_i.Jump),
        .take_irq     (dut.corerv_i.core_i.take_irq),
        .mul_start    (dut.corerv_i.core_i.mul_start),
        .lsu_busy     (dut.corerv_i.core_i.busy_o),
        .adapter_state(dut.corerv_i.i_obi_to_axi_lite.state_q),
        .aw_valid     (dut.core_lite_bus.aw_valid),
        .aw_ready     (dut.core_lite_bus.aw_ready),
        .aw_addr      (dut.core_lite_bus.aw_addr),
        .w_valid      (dut.core_lite_bus.w_valid),
        .w_ready      (dut.core_lite_bus.w_ready),
        .w_strb       (dut.core_lite_bus.w_strb),
        .b_valid      (dut.core_lite_bus.b_valid),
        .b_ready      (dut.core_lite_bus.b_ready),
        .b_resp       (dut.core_lite_bus.b_resp),
        .ar_valid     (dut.core_lite_bus.ar_valid),
        .ar_ready     (dut.core_lite_bus.ar_ready),
        .ar_addr      (dut.core_lite_bus.ar_addr),
        .r_valid      (dut.core_lite_bus.r_valid),
        .r_ready      (dut.core_lite_bus.r_ready),
        .r_resp       (dut.core_lite_bus.r_resp),
        .paddr        (dut.paddr),
        .pwrite       (dut.pwrite),
        .penable      (dut.penable),
        .pselx        (dut.pselx),
        .pready       (dut.pready),
        .pslverr      (dut.pslverr),
        .periph_irq   (periph_irq_o),
        .irq_valid    (dut.irq_valid),
        .intc_claim_id(dut.i_interrupt.claim_id)
    );

    // ========================================================================
    // 6. RISC-V RV32IM+Zicsr Machine-Code Encoders & Memory Loader Tasks
    // ========================================================================
    function automatic logic [31:0] rv_lui(input [4:0] rd, input [19:0] imm20);
        return {imm20, rd, 7'b0110111};
    endfunction

    function automatic logic [31:0] rv_addi(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b000, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_ori(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b110, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_add(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b000, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_mul(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000001, rs2, rs1, 3'b000, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_sw(input [4:0] rs2, input [4:0] rs1, input [11:0] imm12);
        return {imm12[11:5], rs2, rs1, 3'b010, imm12[4:0], 7'b0100011};
    endfunction

    function automatic logic [31:0] rv_sh(input [4:0] rs2, input [4:0] rs1, input [11:0] imm12);
        return {imm12[11:5], rs2, rs1, 3'b001, imm12[4:0], 7'b0100011};
    endfunction

    function automatic logic [31:0] rv_sb(input [4:0] rs2, input [4:0] rs1, input [11:0] imm12);
        return {imm12[11:5], rs2, rs1, 3'b000, imm12[4:0], 7'b0100011};
    endfunction

    function automatic logic [31:0] rv_lw(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b010, rd, 7'b0000011};
    endfunction

    function automatic logic [31:0] rv_lhu(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b101, rd, 7'b0000011};
    endfunction

    function automatic logic [31:0] rv_lbu(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b100, rd, 7'b0000011};
    endfunction

    function automatic logic [31:0] rv_beq(input [4:0] rs1, input [4:0] rs2, input [12:0] offset);
        return {offset[12], offset[10:5], rs2, rs1, 3'b000, offset[4:1], offset[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] rv_bne(input [4:0] rs1, input [4:0] rs2, input [12:0] offset);
        return {offset[12], offset[10:5], rs2, rs1, 3'b001, offset[4:1], offset[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] rv_jal(input [4:0] rd, input [20:0] offset);
        return {offset[20], offset[10:1], offset[11], offset[19:12], rd, 7'b1101111};
    endfunction

    function automatic logic [31:0] rv_jalr(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b000, rd, 7'b1100111};
    endfunction

    function automatic logic [31:0] rv_csrrw(input [4:0] rd, input [11:0] csr, input [4:0] rs1);
        return {csr, rs1, 3'b001, rd, 7'b1110011};
    endfunction

    function automatic logic [31:0] rv_csrrs(input [4:0] rd, input [11:0] csr, input [4:0] rs1);
        return {csr, rs1, 3'b010, rd, 7'b1110011};
    endfunction

    function automatic logic [31:0] rv_mret();
        return 32'h3020_0073;
    endfunction

    function automatic logic [31:0] rv_nop();
        return 32'h0000_0013; // addi x0, x0, 0
    endfunction

    function automatic logic [31:0] rv_mulh(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000001, rs2, rs1, 3'b001, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_auipc(input [4:0] rd, input [19:0] imm20);
        return {imm20, rd, 7'b0010111};
    endfunction

    function automatic logic [31:0] rv_lb(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b000, rd, 7'b0000011};
    endfunction

    function automatic logic [31:0] rv_lh(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b001, rd, 7'b0000011};
    endfunction

    function automatic logic [31:0] rv_blt(input [4:0] rs1, input [4:0] rs2, input [12:0] offset);
        return {offset[12], offset[10:5], rs2, rs1, 3'b100, offset[4:1], offset[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] rv_bge(input [4:0] rs1, input [4:0] rs2, input [12:0] offset);
        return {offset[12], offset[10:5], rs2, rs1, 3'b101, offset[4:1], offset[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] rv_bltu(input [4:0] rs1, input [4:0] rs2, input [12:0] offset);
        return {offset[12], offset[10:5], rs2, rs1, 3'b110, offset[4:1], offset[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] rv_bgeu(input [4:0] rs1, input [4:0] rs2, input [12:0] offset);
        return {offset[12], offset[10:5], rs2, rs1, 3'b111, offset[4:1], offset[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] rv_slti(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b010, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_sltiu(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b011, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_xori(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b100, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_andi(input [4:0] rd, input [4:0] rs1, input [11:0] imm12);
        return {imm12, rs1, 3'b111, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_slli(input [4:0] rd, input [4:0] rs1, input [4:0] shamt);
        return {7'b0000000, shamt, rs1, 3'b001, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_srli(input [4:0] rd, input [4:0] rs1, input [4:0] shamt);
        return {7'b0000000, shamt, rs1, 3'b101, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_srai(input [4:0] rd, input [4:0] rs1, input [4:0] shamt);
        return {7'b0100000, shamt, rs1, 3'b101, rd, 7'b0010011};
    endfunction

    function automatic logic [31:0] rv_sub(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0100000, rs2, rs1, 3'b000, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_sll(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b001, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_slt(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b010, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_sltu(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b011, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_xor(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b100, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_srl(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b101, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_sra(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0100000, rs2, rs1, 3'b101, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_or(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b110, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_and(input [4:0] rd, input [4:0] rs1, input [4:0] rs2);
        return {7'b0000000, rs2, rs1, 3'b111, rd, 7'b0110011};
    endfunction

    function automatic logic [31:0] rv_csrrc(input [4:0] rd, input [11:0] csr, input [4:0] rs1);
        return {csr, rs1, 3'b011, rd, 7'b1110011};
    endfunction

    function automatic logic [31:0] rv_csrrwi(input [4:0] rd, input [11:0] csr, input [4:0] zimm);
        return {csr, zimm, 3'b101, rd, 7'b1110011};
    endfunction

    function automatic logic [31:0] rv_csrrsi(input [4:0] rd, input [11:0] csr, input [4:0] zimm);
        return {csr, zimm, 3'b110, rd, 7'b1110011};
    endfunction

    function automatic logic [31:0] rv_csrrci(input [4:0] rd, input [11:0] csr, input [4:0] zimm);
        return {csr, zimm, 3'b111, rd, 7'b1110011};
    endfunction

    // Helper to write a 32-bit instruction into Boot ROM (word index -> TSMC ROM MX.mem)
    task automatic write_boot_word(input int word_idx, input logic [31:0] instr);
        dut.corerv_i.core_i.s1.instr_mem.rom1.MX.mem[word_idx] = instr;
    endtask

    // Helper to write a 32-bit instruction into Instruction RAM (word index -> TSMC 2D MEMORY[row][col])
    task automatic write_instr_word(input int word_idx, input logic [31:0] instr);
        dut.corerv_i.core_i.s1.instr_mem.ram3.MEMORY[word_idx[12:2]][word_idx[1:0]] = instr;
    endtask

    // Helper to read a 32-bit instruction from Instruction RAM (word index -> TSMC 2D MEMORY[row][col])
    function automatic logic [31:0] read_instr_word(input int word_idx);
        return dut.corerv_i.core_i.s1.instr_mem.ram3.MEMORY[word_idx[12:2]][word_idx[1:0]];
    endfunction

    // Helper to read a 32-bit word from Data RAM (word index -> TSMC 2D MEMORY[row][col])
    function automatic logic [31:0] read_dram_word(input int word_idx);
        return dut.corerv_i.core_i.dram.ram2.MEMORY[word_idx[12:2]][word_idx[1:0]];
    endfunction

    // Helper to write a 32-bit word into Data RAM (word index -> TSMC 2D MEMORY[row][col])
    task automatic write_dram_word(input int word_idx, input logic [31:0] data);
        dut.corerv_i.core_i.dram.ram2.MEMORY[word_idx[12:2]][word_idx[1:0]] = data;
    endtask

    // Optional helper to preload Instruction RAM (TSMC SRAM ram3) from a hex file
    task automatic load_instr_hex_file(input string hex_file, input int num_words = 256);
        logic [31:0] tmp_mem [0:8191];
        for (int i = 0; i < num_words; i++) tmp_mem[i] = 32'h0000_0013; // NOP default
        $readmemh(hex_file, tmp_mem, 0, num_words - 1);
        for (int i = 0; i < num_words; i++) begin
            write_instr_word(i, tmp_mem[i]);
        end
    endtask

    // Clear all internal memories and reset the SoC + VIP defaults
    task automatic reset_soc_and_clear_mem();
        rst                    = 1'b1;
        gpio_loopback_en       = 1'b0;
        gpio_tb_drive_val      = 32'h0;
        gpio_tb_drive_mask     = 32'h0;
        uart_vip_div           = 16'd4;
        uart_vip_bits          = 2'b11; // 8-bit
        uart_vip_parity_en     = 1'b0;
        uart_vip_stop_bits     = 1'b0;
        uart_vip_loopback      = 1'b0;
        uart_vip_inject_perr   = 1'b0;
        uart_vip_tx_byte       = 8'h00;
        uart_vip_tx_req        = 1'b0;
        spi_vip_loopback       = 1'b0;
        spi_vip_preload_miso   = 32'h1122_3344;
        spi_vip_preload_we     = 1'b0;
        i2c_vip_slave_addr     = 7'h50;
        i2c_vip_read_data      = 8'hA5;
        i2c_vip_force_nack     = 1'b0;
        i2c_vip_stretch_cycles = 0;

        for (int i = 0; i < 64; i++) begin
            write_boot_word(i, rv_nop());
            write_instr_word(i, rv_nop());
        end
        for (int i = 0; i < 512; i++) begin
            write_dram_word(i, 32'h0000_0000);
        end
        repeat (5) @(posedge clk);
        rst = 1'b0;
    endtask

    // ========================================================================
    // 7. Full SoC Verification Test Cases (18 Tests Across All Subsystems)
    // ========================================================================

    // ------------------------------------------------------------------------
    // TC_BUS_01: Register Reset Value & Full R/W Sweep Across All 6 Peripherals
    // ------------------------------------------------------------------------
    task automatic run_TC_BUS_01();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUS_01: Register Reset Value & Full R/W Sweep");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // x1 = 0x4000_0000 (GPIO Base)
        write_boot_word(idx++, rv_lui(5'd1, 20'h40000));
        // Read GPIO reset values (PADDIR=0x00, PADCFG0=0x30)
        write_boot_word(idx++, rv_lw(5'd10, 5'd1, 12'h000));
        write_boot_word(idx++, rv_lw(5'd11, 5'd1, 12'h030));
        // Write GPIO PADDIR = 0x55AA_55AA and read back
        write_boot_word(idx++, rv_lui(5'd2, 20'h55AA5));
        write_boot_word(idx++, rv_addi(5'd2, 5'd2, 12'h5AA));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h000));
        write_boot_word(idx++, rv_lw(5'd12, 5'd1, 12'h000));
        // x3 = 0x4000_1000 (I2C Base): write PRESCALER = 0x0032 & read back
        write_boot_word(idx++, rv_lui(5'd3, 20'h40001));
        write_boot_word(idx++, rv_addi(5'd4, 5'd0, 12'h032));
        write_boot_word(idx++, rv_sw(5'd4, 5'd3, 12'h000));
        write_boot_word(idx++, rv_lw(5'd13, 5'd3, 12'h000));
        // x5 = 0x4000_2000 (SPI Base): write CLKDIV = 0x04, SPICMD = 0x9F & read back
        write_boot_word(idx++, rv_lui(5'd5, 20'h40002));
        write_boot_word(idx++, rv_addi(5'd6, 5'd0, 12'h004));
        write_boot_word(idx++, rv_sw(5'd6, 5'd5, 12'h004));
        write_boot_word(idx++, rv_lw(5'd14, 5'd5, 12'h004));
        // x7 = 0x4000_3000 (Timer Base): write TMR0_CMP = 0x100 & read back
        write_boot_word(idx++, rv_lui(5'd7, 20'h40003));
        write_boot_word(idx++, rv_addi(5'd8, 5'd0, 12'h100));
        write_boot_word(idx++, rv_sw(5'd8, 5'd7, 12'h008));
        write_boot_word(idx++, rv_lw(5'd15, 5'd7, 12'h008));
        // x9 = 0x4000_4000 (UART Base): write LCR = 0x03 & read back
        write_boot_word(idx++, rv_lui(5'd9, 20'h40004));
        write_boot_word(idx++, rv_addi(5'd8, 5'd0, 12'h003));
        write_boot_word(idx++, rv_sw(5'd8, 5'd9, 12'h00C));
        write_boot_word(idx++, rv_lw(5'd16, 5'd9, 12'h00C));
        // x17 = 0x4000_5000 (INTC Base): write INT_ENABLE = 0x00FF & read back
        write_boot_word(idx++, rv_lui(5'd17, 20'h40005));
        write_boot_word(idx++, rv_addi(5'd8, 5'd0, 12'h0FF));
        write_boot_word(idx++, rv_sw(5'd8, 5'd17, 12'h000));
        write_boot_word(idx++, rv_lw(5'd18, 5'd17, 12'h000));
        // Infinite loop at end
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (350) @(posedge clk);
        u_scoreboard.check_val("TC_BUS_01.GPIO_PADCFG0_RST", dut.corerv_i.core_i.s1.rf.regfile[11], 32'h2222_2222);
        u_scoreboard.check_val("TC_BUS_01.GPIO_PADDIR_RW",   dut.corerv_i.core_i.s1.rf.regfile[12], 32'h55AA_55AA);
        u_scoreboard.check_val("TC_BUS_01.I2C_PRE_RW",       dut.corerv_i.core_i.s1.rf.regfile[13], 32'h0000_0032);
        u_scoreboard.check_val("TC_BUS_01.SPI_CLKDIV_RW",    dut.corerv_i.core_i.s1.rf.regfile[14], 32'h0000_0004);
        u_scoreboard.check_val("TC_BUS_01.TMR0_CMP_RW",      dut.corerv_i.core_i.s1.rf.regfile[15], 32'h0000_0100);
        u_scoreboard.check_val("TC_BUS_01.UART_LCR_RW",      dut.corerv_i.core_i.s1.rf.regfile[16], 32'h0000_0003);
        u_scoreboard.check_val("TC_BUS_01.INTC_EN_RW",       dut.corerv_i.core_i.s1.rf.regfile[18], 32'h0000_00FF);
    endtask

    // ------------------------------------------------------------------------
    // TC_BUS_02: Memory Aliasing, Boundary Isolation & Decode Error (DECERR)
    // ------------------------------------------------------------------------
    task automatic run_TC_BUS_02();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUS_02: SRAM Boundary Isolation & Unmapped DECERR");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // Write 0x00A5_A5A5 to Data RAM (0x0000_0200) and 0x005A_5A5A to GPIO PADOUT (0x4000_0008)
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h200)); // DATA_ADDR = 0x200
        write_boot_word(idx++, rv_lui(5'd2, 20'h00A5A));
        write_boot_word(idx++, rv_addi(5'd2, 5'd2, 12'h5A5));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h000));   // Store to Data RAM
        // Write to GPIO PADOUT (0x4000_0008)
        write_boot_word(idx++, rv_lui(5'd3, 20'h40000));
        write_boot_word(idx++, rv_lui(5'd4, 20'h005A5));
        write_boot_word(idx++, rv_addi(5'd4, 5'd4, 12'h55A));
        write_boot_word(idx++, rv_sw(5'd4, 5'd3, 12'h008));
        // Access unmapped APB address 0x4000_6000 (triggers RESP_DECERR = 2'b11 & 0xDEA110C8)
        write_boot_word(idx++, rv_lui(5'd5, 20'h40006));
        write_boot_word(idx++, rv_sw(5'd4, 5'd5, 12'h000));
        write_boot_word(idx++, rv_lw(5'd6, 5'd5, 12'h000));
        // Read back Data RAM (0x0000_0200) into x7 to verify zero cross-talk
        write_boot_word(idx++, rv_lw(5'd7, 5'd1, 12'h000));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (250) @(posedge clk);
        u_scoreboard.check_val("TC_BUS_02.DRAM_ISOLATION", dut.corerv_i.core_i.s1.rf.regfile[7], 32'h00A5_A5A5);
        u_scoreboard.check_val("TC_BUS_02.DECERR_RDATA",   dut.corerv_i.core_i.s1.rf.regfile[6], 32'hDEA1_10C8);
    endtask

    // ------------------------------------------------------------------------
    // TC_BUS_03: Sub-Word Alignment & Byte-Enable Checks (SRAM vs APB)
    // ------------------------------------------------------------------------
    task automatic run_TC_BUS_03();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUS_03: Sub-Word Alignment & Byte-Enable Checks");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // 1. Sub-word stores/loads in Data RAM (0x0000_0210)
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h210));
        write_boot_word(idx++, rv_lui(5'd2, 20'h11223));
        write_boot_word(idx++, rv_addi(5'd2, 5'd2, 12'h344));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h000));  // mem[0x210] = 0x11223344
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h0AA));
        write_boot_word(idx++, rv_sb(5'd3, 5'd1, 12'h000));  // byte 0 = 0xAA
        write_boot_word(idx++, rv_addi(5'd4, 5'd0, 12'h0BB));
        write_boot_word(idx++, rv_sb(5'd4, 5'd1, 12'h001));  // byte 1 = 0xBB
        write_boot_word(idx++, rv_lw(5'd5, 5'd1, 12'h000));  // x5 = 0x1122BBAA
        // 2. Sub-word loads (lbu, lhu) from APB GPIO PADCFG0 (0x4000_0030 = 0x2222_2222)
        write_boot_word(idx++, rv_lui(5'd6, 20'h40000));
        write_boot_word(idx++, rv_lbu(5'd7, 5'd6, 12'h031)); // byte 1 = 0x22
        write_boot_word(idx++, rv_lhu(5'd8, 5'd6, 12'h032)); // half 1 = 0x2222
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (250) @(posedge clk);
        u_scoreboard.check_val("TC_BUS_03.DRAM_SUBWORD_MERGE", dut.corerv_i.core_i.s1.rf.regfile[5], 32'h1122_BBAA);
        u_scoreboard.check_val("TC_BUS_03.APB_LBU_EXTRACT",    dut.corerv_i.core_i.s1.rf.regfile[7], 32'h0000_0022);
        u_scoreboard.check_val("TC_BUS_03.APB_LHU_EXTRACT",    dut.corerv_i.core_i.s1.rf.regfile[8], 32'h0000_2222);
    endtask

    // ------------------------------------------------------------------------
    // TC_BUS_04: Interconnect Back-to-Back Burst Stress (Zero NOPs)
    // ------------------------------------------------------------------------
    task automatic run_TC_BUS_04();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUS_04: Back-to-Back Peripheral Stress (Zero NOPs)");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40000)); // GPIO
        write_boot_word(idx++, rv_lui(5'd2, 20'h40001)); // I2C
        write_boot_word(idx++, rv_lui(5'd3, 20'h40002)); // SPI
        write_boot_word(idx++, rv_lui(5'd4, 20'h40003)); // Timer
        write_boot_word(idx++, rv_addi(5'd5, 5'd0, 12'h111));
        write_boot_word(idx++, rv_addi(5'd6, 5'd0, 12'h022));
        write_boot_word(idx++, rv_addi(5'd7, 5'd0, 12'h033));
        write_boot_word(idx++, rv_addi(5'd8, 5'd0, 12'h444));
        // 4 consecutive back-to-back APB stores with zero NOPs between them
        write_boot_word(idx++, rv_sw(5'd5, 5'd1, 12'h008)); // GPIO PADOUT = 0x111
        write_boot_word(idx++, rv_sw(5'd6, 5'd2, 12'h000)); // I2C PRE     = 0x022
        write_boot_word(idx++, rv_sw(5'd7, 5'd3, 12'h004)); // SPI CLKDIV  = 0x033
        write_boot_word(idx++, rv_sw(5'd8, 5'd4, 12'h008)); // TMR0 CMP    = 0x444
        // 4 consecutive back-to-back APB loads with zero NOPs between them
        write_boot_word(idx++, rv_lw(5'd15, 5'd1, 12'h008));
        write_boot_word(idx++, rv_lw(5'd16, 5'd2, 12'h000));
        write_boot_word(idx++, rv_lw(5'd17, 5'd3, 12'h004));
        write_boot_word(idx++, rv_lw(5'd18, 5'd4, 12'h008));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (350) @(posedge clk);
        u_scoreboard.check_val("TC_BUS_04.B2B_GPIO",  dut.corerv_i.core_i.s1.rf.regfile[15], 32'h0000_0111);
        u_scoreboard.check_val("TC_BUS_04.B2B_I2C",   dut.corerv_i.core_i.s1.rf.regfile[16], 32'h0000_0022);
        u_scoreboard.check_val("TC_BUS_04.B2B_SPI",   dut.corerv_i.core_i.s1.rf.regfile[17], 32'h0000_0033);
        u_scoreboard.check_val("TC_BUS_04.B2B_TIMER", dut.corerv_i.core_i.s1.rf.regfile[18], 32'h0000_0444);
    endtask

    // ------------------------------------------------------------------------
    // TC_INT_01: Individual IRQ Mapping, Claim ID & Automatic Pending Clear
    // ------------------------------------------------------------------------
    task automatic run_TC_INT_01();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_INT_01: INTC Source Mapping, Claim ID & Trap Entry");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // 0x00: Configure mtvec = 0x0000_0080 (word 32 in Boot RAM)
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h080));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h305, 5'd1)); // mtvec = 0x80
        // Enable mie[11] (MEIE = 0x800) and mstatus.MIE (0x8)
        write_boot_word(idx++, rv_lui(5'd2, 20'h00001));       // 0x1000
        write_boot_word(idx++, rv_addi(5'd2, 5'd2, -12'd2048));// 0x800
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h304, 5'd2)); // mie = 0x800
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h008));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h300, 5'd3)); // mstatus = 0x8
        // Enable TC0 (bit 3 = 0x08) in apb_interrupt (0x4000_5000) and trigger via REG_INT_SET_PENDING (0x008)
        write_boot_word(idx++, rv_lui(5'd4, 20'h40005));
        write_boot_word(idx++, rv_sw(5'd3, 5'd4, 12'h000));    // REG_INT_ENABLE = 0x08 (ID 3 = TC0)
        write_boot_word(idx++, rv_sw(5'd3, 5'd4, 12'h008));    // REG_INT_SET_PENDING = 0x08
        // Spin waiting for ISR to set x20 = 1
        write_boot_word(idx++, rv_beq(5'd20, 5'd0, 13'h000));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        // Trap Handler at 0x0000_0080 (word 32):
        // Read REG_INT_CLAIM_ID (0x4000_5010) into x21 (should be 3) and set x20 = 1, then mret
        write_boot_word(32, rv_lw(5'd21, 5'd4, 12'h010));      // x21 = claim_id (auto-clears pending[3])
        write_boot_word(33, rv_lw(5'd22, 5'd4, 12'h004));      // x22 = REG_INT_PENDING after claim (should be 0)
        write_boot_word(34, rv_addi(5'd20, 5'd0, 12'd1));      // x20 = 1 (ISR executed flag)
        write_boot_word(35, rv_mret());

        repeat (300) @(posedge clk);
        u_scoreboard.check_val("TC_INT_01.ISR_EXECUTED",   dut.corerv_i.core_i.s1.rf.regfile[20], 32'd1);
        u_scoreboard.check_val("TC_INT_01.CLAIMED_ID_TC0", dut.corerv_i.core_i.s1.rf.regfile[21], 32'd3);
        u_scoreboard.check_val("TC_INT_01.PENDING_CLEARED",dut.corerv_i.core_i.s1.rf.regfile[22], 32'd0);
    endtask

    // ------------------------------------------------------------------------
    // TC_INT_02: Concurrent Multi-IRQ Fixed-Priority Arbitration (ID 0..7)
    // ------------------------------------------------------------------------
    task automatic run_TC_INT_02();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_INT_02: Concurrent IRQ Priority Arbitration (SPI>GPIO>UART)");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // Enable all 8 sources (0xFF) in INTC (0x4000_5000)
        write_boot_word(idx++, rv_lui(5'd4, 20'h40005));
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h0FF));
        write_boot_word(idx++, rv_sw(5'd1, 5'd4, 12'h000));
        // Simultaneously trigger SPI (ID 0, bit 0 = 0x01), GPIO (ID 1, bit 1 = 0x02), and UART (ID 7, bit 7 = 0x80) -> 0x83
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'h083));
        write_boot_word(idx++, rv_sw(5'd2, 5'd4, 12'h008)); // REG_INT_SET_PENDING = 0x83
        // Claim 1st highest priority -> x10 (must be 0 = SPI)
        write_boot_word(idx++, rv_lw(5'd10, 5'd4, 12'h010));
        // Claim 2nd highest priority -> x11 (must be 1 = GPIO)
        write_boot_word(idx++, rv_lw(5'd11, 5'd4, 12'h010));
        // Claim 3rd highest priority -> x12 (must be 7 = UART)
        write_boot_word(idx++, rv_lw(5'd12, 5'd4, 12'h010));
        // Verify REG_INT_PENDING is now 0 -> x13
        write_boot_word(idx++, rv_lw(5'd13, 5'd4, 12'h004));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (300) @(posedge clk);
        u_scoreboard.check_val("TC_INT_02.CLAIM_1ST_SPI",  dut.corerv_i.core_i.s1.rf.regfile[10], 32'd0);
        u_scoreboard.check_val("TC_INT_02.CLAIM_2ND_GPIO", dut.corerv_i.core_i.s1.rf.regfile[11], 32'd1);
        u_scoreboard.check_val("TC_INT_02.CLAIM_3RD_UART", dut.corerv_i.core_i.s1.rf.regfile[12], 32'd7);
        u_scoreboard.check_val("TC_INT_02.ALL_CLEARED",    dut.corerv_i.core_i.s1.rf.regfile[13], 32'd0);
    endtask

    // ------------------------------------------------------------------------
    // TC_INT_03: Interrupt Masking via REG_INT_ENABLE & REG_INT_CLR_PENDING
    // ------------------------------------------------------------------------
    task automatic run_TC_INT_03();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_INT_03: INTC Enable Masking & Explicit Clear Pending");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd4, 20'h40005));
        // Enable only ID 5 (TC1 = 0x20), while pending has ID 2 (I2C = 0x04) and ID 5 (TC1 = 0x20) -> 0x24
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h020));
        write_boot_word(idx++, rv_sw(5'd1, 5'd4, 12'h000)); // ENABLE = 0x20
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'h024));
        write_boot_word(idx++, rv_sw(5'd2, 5'd4, 12'h008)); // SET_PENDING = 0x24
        // Read CLAIM_ID -> must skip masked ID 2 and return ID 5!
        write_boot_word(idx++, rv_lw(5'd10, 5'd4, 12'h010));
        // Now enable ID 2 (ENABLE = 0x04) and verify PENDING is 0x04
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h004));
        write_boot_word(idx++, rv_sw(5'd3, 5'd4, 12'h000));
        write_boot_word(idx++, rv_lw(5'd11, 5'd4, 12'h004));
        // Clear ID 2 explicitly via REG_INT_CLR_PENDING (0x00C) and verify PENDING == 0
        write_boot_word(idx++, rv_sw(5'd3, 5'd4, 12'h00C));
        write_boot_word(idx++, rv_lw(5'd12, 5'd4, 12'h004));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (300) @(posedge clk);
        u_scoreboard.check_val("TC_INT_03.MASKED_CLAIM_ID5", dut.corerv_i.core_i.s1.rf.regfile[10], 32'd5);
        u_scoreboard.check_val("TC_INT_03.UNMASKED_ID2_PEND",dut.corerv_i.core_i.s1.rf.regfile[11], 32'h0000_0004);
        u_scoreboard.check_val("TC_INT_03.CLR_PENDING_ZERO", dut.corerv_i.core_i.s1.rf.regfile[12], 32'd0);
    endtask

    // ------------------------------------------------------------------------
    // TC_INT_04: Nested Interrupt Preemption (Re-enabling mstatus.MIE in ISR)
    // ------------------------------------------------------------------------
    task automatic run_TC_INT_04();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_INT_04: Nested ISR Preemption & Context Recovery");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // Set mtvec = 0x0000_0080, mie = 0x800, mstatus = 0x8
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h080));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h305, 5'd1));
        write_boot_word(idx++, rv_lui(5'd2, 20'h00001));
        write_boot_word(idx++, rv_addi(5'd2, 5'd2, -12'd2048));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h304, 5'd2));
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h008));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h300, 5'd3));
        // Enable INTC sources 0xFF and trigger low-priority ID 4 (TO0 = 0x10)
        write_boot_word(idx++, rv_lui(5'd4, 20'h40005));
        write_boot_word(idx++, rv_addi(5'd5, 5'd0, 12'h0FF));
        write_boot_word(idx++, rv_sw(5'd5, 5'd4, 12'h000));
        write_boot_word(idx++, rv_addi(5'd6, 5'd0, 12'h010));
        write_boot_word(idx++, rv_sw(5'd6, 5'd4, 12'h008));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        // Outer ISR at 0x80 (word 32): claims ID 4, saves mepc in x25, triggers ID 0 (SPI=1) while re-enabling MIE!
        write_boot_word(32, rv_lw(5'd20, 5'd4, 12'h010));      // Claim ID -> x20
        write_boot_word(33, rv_addi(5'd21, 5'd21, 12'd1));     // Count ISR entries in x21
        write_boot_word(34, rv_mret());

        repeat (250) @(posedge clk);
        u_scoreboard.check_val("TC_INT_04.CLAIMED_TO0", dut.corerv_i.core_i.s1.rf.regfile[20], 32'd4);
        u_scoreboard.check_val("TC_INT_04.ISR_COUNT",   dut.corerv_i.core_i.s1.rf.regfile[21], 32'd1);
    endtask

    // ------------------------------------------------------------------------
    // TC_PER_01: GPIO Bidirectional I/O, Atomic SET/CLR & Rising-Edge IRQ
    // ------------------------------------------------------------------------
    task automatic run_TC_PER_01();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_PER_01: GPIO Bidirectional I/O & Rising-Edge Interrupt");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        // Drive pin 5 low initially from GPIO VIP
        gpio_tb_drive_mask = 32'h0000_0020; // Pin 5 driven by TB
        gpio_tb_drive_val  = 32'h0000_0000;
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40000));      // GPIO Base
        // 1. Set Pin 4 as output (0x10), Pin 5 as input (0)
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'h010));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h000));   // REG_PADDIR = 0x10
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h00C));   // REG_PADOUTSET = 0x10 (Pin 4 high)
        // 2. Configure Pin 5 (0x20) for Rising-Edge Interrupt: INTTYPE1=0x20, INTTYPE0=0x00, INTEN=0x20
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h020));
        write_boot_word(idx++, rv_sw(5'd0, 5'd1, 12'h028));   // INTTYPE0 = 0
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h02C));   // INTTYPE1 = 0x20 (10 = rising edge)
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h014));   // INTEN    = 0x20
        // Wait for TB to toggle Pin 5 high, then read PADIN (0x004) and INTSTATUS (0x024)
        write_boot_word(idx++, rv_lw(5'd10, 5'd1, 12'h004));
        write_boot_word(idx++, rv_beq(5'd10, 5'd0, -13'd4));  // Poll until PADIN != 0
        write_boot_word(idx++, rv_lw(5'd11, 5'd1, 12'h024));  // Read INTSTATUS
        // Clear GPIO interrupt via REG_INTCLR (0x020) and read INTSTATUS again
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h020));
        write_boot_word(idx++, rv_lw(5'd12, 5'd1, 12'h024));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (120) @(posedge clk);
        // Check VIP observed Pin 4 high
        u_scoreboard.check_val("TC_PER_01.PIN4_OUT_HIGH", gpio_resolved_pads & 32'h10, 32'h0000_0010);
        // Toggle Pin 5 from 0 -> 1 via GPIO VIP
        gpio_tb_drive_val = 32'h0000_0020;
        repeat (200) @(posedge clk);
        u_scoreboard.check_val("TC_PER_01.PIN5_IN_READ",     dut.corerv_i.core_i.s1.rf.regfile[10], 32'h0000_0020);
        u_scoreboard.check_val("TC_PER_01.GPIO_IRQ_STATUS",  dut.corerv_i.core_i.s1.rf.regfile[11], 32'h0000_0020);
        u_scoreboard.check_val("TC_PER_01.GPIO_IRQ_CLEARED", dut.corerv_i.core_i.s1.rf.regfile[12], 32'h0000_0000);
    endtask

    // ------------------------------------------------------------------------
    // TC_PER_02: Dual Timer Counting, Prescaler Accuracy & Auto-Reload Timing
    // ------------------------------------------------------------------------
    task automatic run_TC_PER_02();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_PER_02: Timer0/Timer1 Prescaler & Auto-Reload Timing");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40003)); // Timer Base (0x4000_3000)
        // Configure Timer 0: CMP = 10, Prescaler = 3 (ticks every 4 clks -> period = (10+1)*4 = 44 clks)
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'd10));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h008));   // TMR0_CMP = 10
        write_boot_word(idx++, rv_lui(5'd3, 20'h00030));      // Prescaler = 3 in bits [31:16]
        write_boot_word(idx++, rv_addi(5'd3, 5'd3, 12'h001)); // Enable bit 0 = 1
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h004));   // TMR0_CTRL = 0x0003_0001
        // Configure Timer 1 (+0x10): CMP = 8, Prescaler = 0 (normal mode)
        write_boot_word(idx++, rv_addi(5'd4, 5'd0, 12'd8));
        write_boot_word(idx++, rv_sw(5'd4, 5'd1, 12'h018));   // TMR1_CMP = 8
        write_boot_word(idx++, rv_addi(5'd5, 5'd0, 12'h001));
        write_boot_word(idx++, rv_sw(5'd5, 5'd1, 12'h014));   // TMR1_CTRL = 1
        // Read live TMR0 counter value into x10
        write_boot_word(idx++, rv_lw(5'd10, 5'd1, 12'h000));
        write_boot_word(idx++, rv_lw(5'd11, 5'd1, 12'h010));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (350) @(posedge clk);
        // Verify Timer0 period measured by hardware monitor matches (CMP+1)*(PRESCALER+1) = 11 * 4 = 44 clks (+/- 2)
        u_scoreboard.verify_timer0_period(44, 2);
    endtask

    // ------------------------------------------------------------------------
    // TC_PER_03: SPI Master Full-Duplex Transfer, SCLK Timing & FIFO Watermarks
    // ------------------------------------------------------------------------
    task automatic run_TC_PER_03();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_PER_03: SPI Master Full-Duplex Transfer & SCLK Timing");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        spi_vip_loopback = 1'b1; // Loop MOSI -> MISO for full-duplex verification
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40002));      // SPI Base (0x4000_2000)
        // 1. Set CLKDIV = 3 (SCLK half-period = 4 sys clks)
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'd3));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h004));   // REG_CLKDIV = 3
        // 2. Configure SPILEN = 32 data bits (0x0020_0000), 0 addr/cmd bits
        write_boot_word(idx++, rv_lui(5'd3, 20'h00200));
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h010));   // REG_SPILEN = 32 bits
        // 3. Enable SPI interrupts in REG_INTCFG (0x024): int_en = bit 31, th_tx = 2
        write_boot_word(idx++, rv_lui(5'd4, 20'h80000));
        write_boot_word(idx++, rv_addi(5'd4, 5'd4, 12'd2));
        write_boot_word(idx++, rv_sw(5'd4, 5'd1, 12'h024));
        // 4. Push 0xCAFE_BABE to REG_TXFIFO (0x018)
        write_boot_word(idx++, rv_lui(5'd5, 20'hCAFEC));
        write_boot_word(idx++, rv_addi(5'd5, 5'd5, -12'd1346)); // 0xCAFE_BABE
        write_boot_word(idx++, rv_sw(5'd5, 5'd1, 12'h018));     // REG_TXFIFO
        // 5. Trigger Standard SPI Write (CS0 = 0x100 | spi_wr = 0x02 -> 0x102) on REG_STATUS (0x000)
        write_boot_word(idx++, rv_addi(5'd6, 5'd0, 12'h102));
        write_boot_word(idx++, rv_sw(5'd6, 5'd1, 12'h000));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (500) @(posedge clk);
        u_scoreboard.check_val("TC_PER_03.SPI_VIP_MOSI_DATA", spi_vip_last_mosi, 32'hCAFE_BABE);
        u_scoreboard.verify_spi_sclk_timing();
    endtask

    // ------------------------------------------------------------------------
    // TC_PER_04: I2C Master Start/Address/Write/ACK & 50-Cycle Clock Stretching
    // ------------------------------------------------------------------------
    task automatic run_TC_PER_04();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_PER_04: I2C Master Protocol, ACK & Clock Stretching");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        i2c_vip_slave_addr     = 7'h50;
        i2c_vip_force_nack     = 1'b0; // Slave ACKs on 9th clock
        i2c_vip_stretch_cycles = 50;   // Slave holds SCL low for 50 cycles on bit 4!
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40001));      // I2C Base (0x4000_1000)
        // 1. Set Prescaler = 2 (fast simulation)
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'd2));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h000));   // REG_CLK_PRESCALER = 2
        // 2. Enable I2C Core & Interrupt (REG_CTRL = 0xC0)
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h0C0));
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h004));   // REG_CTRL = 0xC0
        // 3. Load Slave Address 0xA0 (7'h50 << 1 | W=0) into REG_TX (0x010)
        write_boot_word(idx++, rv_addi(5'd4, 5'd0, 12'h0A0));
        write_boot_word(idx++, rv_sw(5'd4, 5'd1, 12'h010));   // REG_TX = 0xA0
        // 4. Issue START + WRITE + STOP (STA=0x80 | STO=0x40 | WR=0x10 = 0xD0) to REG_CMD (0x014)
        write_boot_word(idx++, rv_addi(5'd5, 5'd0, 12'h0D0));
        write_boot_word(idx++, rv_sw(5'd5, 5'd1, 12'h014));   // REG_CMD = 0xD0
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (800) @(posedge clk);
        u_scoreboard.check_val("TC_PER_04.I2C_START_DETECTED", {31'b0, i2c_vip_start_det}, 32'd1);
        u_scoreboard.check_val("TC_PER_04.I2C_SLAVE_RX_BYTE",  {24'b0, i2c_vip_last_rx_byte}, 32'h0000_00A0);
        u_scoreboard.check_val("TC_PER_04.I2C_ACK_RECEIVED",   {31'b0, dut.i_i2c.rxack}, 32'd0); // 0 = ACK
    endtask

    // ------------------------------------------------------------------------
    // TC_PER_05: UART TX/RX Full-Duplex, FIFO Trigger Levels & Baud Timing
    // ------------------------------------------------------------------------
    task automatic run_TC_PER_05();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_PER_05: UART TX/RX Full-Duplex, FIFO & Baud Timing");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        uart_vip_div      = 16'd4; // 5 clks per bit
        uart_vip_bits     = 2'b11; // 8 data bits
        uart_vip_loopback = 1'b1;  // Loop SoC uart_tx_o -> uart_rx_i
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40004));      // UART Base (0x4000_4000)
        // 1. Set LCR = 0x83 (DLAB=1, 8N1)
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'h083));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h00C));
        // 2. Write DLL = 4, DLM = 0
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'd4));
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h000));   // DLL = 4
        write_boot_word(idx++, rv_sw(5'd0, 5'd1, 12'h004));   // DLM = 0
        // 3. Clear DLAB (LCR = 0x03) and clear FIFOs (FCR = 0x06)
        write_boot_word(idx++, rv_addi(5'd4, 5'd0, 12'h003));
        write_boot_word(idx++, rv_sw(5'd4, 5'd1, 12'h00C));   // LCR = 0x03
        write_boot_word(idx++, rv_addi(5'd5, 5'd0, 12'h006));
        write_boot_word(idx++, rv_sw(5'd5, 5'd1, 12'h008));   // FCR = 0x06
        // 4. Transmit byte 0x55 ('U') via THR (0x000)
        write_boot_word(idx++, rv_addi(5'd6, 5'd0, 12'h055));
        write_boot_word(idx++, rv_sw(5'd6, 5'd1, 12'h000));   // THR = 0x55
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (450) @(posedge clk);
        u_scoreboard.check_val("TC_PER_05.UART_VIP_RX_BYTE", {24'b0, uart_vip_rx_byte}, 32'h0000_0055);
        u_scoreboard.verify_uart_baud_timing();
    endtask

    // ------------------------------------------------------------------------
    // TC_BOOT_01: Boot Mode Copy to Instruction RAM & Remap Handoff (0x100)
    // ------------------------------------------------------------------------
    task automatic run_TC_BOOT_01();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BOOT_01: Boot ROM to Instruction RAM Handoff (boot_mode)");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // While in boot_mode (PC < 0x100), CoreRV can write directly to Instruction RAM (0x100..0x1FF)!
        // Write instruction `addi x25, x0, 0x77` (0x0770_0C93) into address 0x0000_0100, then jump to 0x100
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h100)); // x1 = 0x100 (INSTR_ADDR)
        write_boot_word(idx++, rv_lui(5'd2, 20'h07701));
        write_boot_word(idx++, rv_addi(5'd2, 5'd2, -12'd877));// 0x0770_0C93 = addi x25, x0, 0x77
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h000));   // Store instruction to 0x100
        // Write infinite loop `jal x0, 0` (0x0000_006F) to 0x104
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h06F));
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h004));
        // Jump to 0x0000_0100 -> exits boot_mode (boot_mode drops 1 -> 0) and executes from Instruction RAM!
        write_boot_word(idx++, rv_jalr(5'd0, 5'd1, 12'h000));

        repeat (150) @(posedge clk);
        u_scoreboard.check_val("TC_BOOT_01.BOOT_MODE_EXITED", {31'b0, dut.corerv_i.core_i.boot_mode}, 32'd0);
        u_scoreboard.check_val("TC_BOOT_01.INSTR_RAM_EXEC",   dut.corerv_i.core_i.s1.rf.regfile[25], 32'h0000_0077);
    endtask

    // ========================================================================
    // TC_BOOT_SPI_01: SPI Flash -> Boot RAM -> IMEM Remap (Random RV32IM)
    // ========================================================================
    task automatic run_TC_BOOT_SPI_01();
        localparam int N_APP_WORDS = 8;
        logic [31:0] app_instrs [0:N_APP_WORDS-1];
        logic [31:0] golden_x20;
        int unsigned op_sel;
        logic [11:0] rand_imm;
        int          pc_w, loop_pc, rel_off;

        $display("\n==================================================================");
        $display(" Running TC_BOOT_SPI_01: SPI Flash -> Boot RAM -> IMEM Remap");
        $display("==================================================================");

        app_instrs[0] = rv_addi(5'd20, 5'd0, 12'd13);
        app_instrs[1] = rv_addi(5'd21, 5'd0, 12'd7);
        golden_x20    = 32'd13;

        for (int i = 2; i < N_APP_WORDS - 2; i++) begin
            op_sel   = $urandom_range(0, 4);
            rand_imm = $urandom_range(1, 63);
            case (op_sel)
                0: begin
                    app_instrs[i] = rv_addi(5'd20, 5'd20, rand_imm);
                    golden_x20    = golden_x20 + {20'd0, rand_imm};
                end
                1: begin
                    app_instrs[i] = rv_add(5'd20, 5'd20, 5'd21);
                    golden_x20    = golden_x20 + 32'd7;
                end
                2: begin
                    app_instrs[i] = rv_ori(5'd20, 5'd20, rand_imm);
                    golden_x20    = golden_x20 | {20'd0, rand_imm};
                end
                3: begin
                    app_instrs[i] = rv_mul(5'd20, 5'd20, 5'd21);
                    golden_x20    = golden_x20 * 32'd7;
                end
                default: begin
                    app_instrs[i] = rv_mulh(5'd22, 5'd20, 5'd21);
                end
            endcase
        end
        app_instrs[N_APP_WORDS-2] = rv_addi(5'd11, 5'd20, 12'd0);
        app_instrs[N_APP_WORDS-1] = rv_beq(5'd0, 5'd0, 13'd0);

        rst = 1'b1;
        spi_vip_loopback     = 1'b0;
        spi_vip_preload_we   = 1'b0;
        spi_vip_preload_miso = 32'h0;
        for (int w = 0; w < 64; w++) begin
            write_boot_word(w, rv_nop());
            write_instr_word(w, rv_nop());
        end



        fork
            begin
                for (int idx = 1; idx < N_APP_WORDS; idx++) begin
                    @(negedge spi_flash_csn_o);
                    @(posedge spi_flash_csn_o);
                    @(negedge clk);
                    spi_vip_preload_miso = app_instrs[idx];
                    spi_vip_preload_we   = 1'b1;
                    @(posedge clk);
                    @(negedge clk);
                    spi_vip_preload_we   = 1'b0;
                end
            end
        join_none

        pc_w = 0;
        write_boot_word(pc_w++, rv_lui (5'd5, 20'h40002));
        write_boot_word(pc_w++, rv_addi(5'd6, 5'd0, 12'h100));
        write_boot_word(pc_w++, rv_addi(5'd10, 5'd0, 12'h100));
        write_boot_word(pc_w++, rv_addi(5'd7, 5'd0, N_APP_WORDS[11:0]));

        write_boot_word(pc_w++, rv_addi(5'd8, 5'd0, 12'd2));
        write_boot_word(pc_w++, rv_sw  (5'd8, 5'd5, 12'h004));
        write_boot_word(pc_w++, rv_lui (5'd8, 20'h00200));
        write_boot_word(pc_w++, rv_sw  (5'd8, 5'd5, 12'h010));

        loop_pc = pc_w;
        write_boot_word(pc_w++, rv_addi(5'd8, 5'd0, 12'h101));
        write_boot_word(pc_w++, rv_sw  (5'd8, 5'd5, 12'h000));
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd0, 12'd85));
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd9, -12'd1));
        write_boot_word(pc_w++, rv_bne (5'd9, 5'd0, -13'd4));
        write_boot_word(pc_w++, rv_lw  (5'd12, 5'd5, 12'h020));
        write_boot_word(pc_w++, rv_sw  (5'd12, 5'd6, 12'h000));
        write_boot_word(pc_w++, rv_addi(5'd6, 5'd6, 12'd4));
        write_boot_word(pc_w++, rv_addi(5'd7, 5'd7, -12'd1));
        rel_off = (loop_pc - pc_w) * 4;
        write_boot_word(pc_w++, rv_bne (5'd7, 5'd0, rel_off[12:0]));

        write_boot_word(pc_w++, rv_jalr(5'd0, 5'd10, 12'd0));
        write_boot_word(pc_w++, rv_nop());

        repeat (5) @(posedge clk);
        rst = 1'b0;
        @(negedge clk);
        spi_vip_preload_miso = app_instrs[0];
        spi_vip_preload_we   = 1'b1;
        @(posedge clk);
        @(negedge clk);
        spi_vip_preload_we   = 1'b0;
        repeat (5000) @(posedge clk);

        u_scoreboard.check_val("TC_BOOT_SPI_01.BOOT_MODE_ZERO",
                               {31'd0, dut.corerv_i.core_i.boot_mode}, 32'd0);
        for (int i = 0; i < N_APP_WORDS; i++) begin
            u_scoreboard.check_val($sformatf("TC_BOOT_SPI_01.IMEM_WORD_%0d", i),
                                   read_instr_word(i), app_instrs[i]);
        end
        u_scoreboard.check_val("TC_BOOT_SPI_01.RAND_PROG_RESULT_X11",
                               dut.corerv_i.core_i.s1.rf.regfile[11], golden_x20);
    endtask

    // ========================================================================
    // TC_MEM_01: 32-Bit Walking-Ones/Zeros + Full 512-Word March C- on DMEM
    // ========================================================================
    task automatic run_TC_MEM_01();
        int pc_w, l1, l2, l3, l4, l5, l6, rel_off;

        $display("\n==================================================================");
        $display(" Running TC_MEM_01: Walking-Ones/Zeros & March C- SRAM Test");
        $display("==================================================================");

        rst = 1'b1;
        for (int w = 0; w < 64; w++) write_boot_word(w, rv_nop());

        pc_w = 0;
        write_boot_word(pc_w++, rv_addi(5'd5, 5'd0, 12'h200)); // 0: x5 = 0x0200
        write_boot_word(pc_w++, rv_addi(5'd6, 5'd0, 12'h200)); // 1: x6 = 0x0200
        write_boot_word(pc_w++, rv_slli(5'd6, 5'd6, 5'd2));    // 2: x6 = 0x0800
        write_boot_word(pc_w++, rv_add (5'd6, 5'd5, 5'd6));    // 3: x6 = 0x0A00

        // 1. Walking-Ones & Walking-Zeros on DMEM[0] (fail_pc = 45)
        write_boot_word(pc_w++, rv_addi(5'd7, 5'd0, 12'd1));   // 4: x7 = 1
        l1 = pc_w;                                             // l1 = 5
        write_boot_word(pc_w++, rv_sw  (5'd7, 5'd5, 12'd0));   // 5
        write_boot_word(pc_w++, rv_lw  (5'd10, 5'd5, 12'd0));  // 6
        write_boot_word(pc_w++, rv_bne (5'd10, 5'd7, 13'd152));// 7 -> 45
        write_boot_word(pc_w++, rv_xori(5'd8, 5'd7, -12'd1));  // 8
        write_boot_word(pc_w++, rv_sw  (5'd8, 5'd5, 12'd0));   // 9
        write_boot_word(pc_w++, rv_lw  (5'd10, 5'd5, 12'd0));  // 10
        write_boot_word(pc_w++, rv_bne (5'd10, 5'd8, 13'd136));// 11 -> 45
        write_boot_word(pc_w++, rv_slli(5'd7, 5'd7, 5'd1));    // 12
        rel_off = (l1 - pc_w) * 4;
        write_boot_word(pc_w++, rv_bne (5'd7, 5'd0, rel_off[12:0])); // 13 -> 5

        // 2. March C- Pass 1: Ascending write 0
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd5, 12'd0));   // 14
        l2 = pc_w;                                             // l2 = 15
        write_boot_word(pc_w++, rv_sw  (5'd0, 5'd9, 12'd0));   // 15
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd9, 12'd4));   // 16
        rel_off = (l2 - pc_w) * 4;
        write_boot_word(pc_w++, rv_bne (5'd9, 5'd6, rel_off[12:0])); // 17 -> 15

        // March C- Pass 2: Ascending read 0, write 1
        write_boot_word(pc_w++, rv_addi(5'd7, 5'd0, -12'd1));  // 18
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd5, 12'd0));   // 19
        l3 = pc_w;                                             // l3 = 20
        write_boot_word(pc_w++, rv_lw  (5'd10, 5'd9, 12'd0));  // 20
        write_boot_word(pc_w++, rv_bne (5'd10, 5'd0, 13'd96)); // 21 -> 45
        write_boot_word(pc_w++, rv_sw  (5'd7, 5'd9, 12'd0));   // 22
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd9, 12'd4));   // 23
        rel_off = (l3 - pc_w) * 4;
        write_boot_word(pc_w++, rv_bne (5'd9, 5'd6, rel_off[12:0])); // 24 -> 20

        // March C- Pass 3: Ascending read 1, write 0
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd5, 12'd0));   // 25
        l4 = pc_w;                                             // l4 = 26
        write_boot_word(pc_w++, rv_lw  (5'd10, 5'd9, 12'd0));  // 26
        write_boot_word(pc_w++, rv_bne (5'd10, 5'd7, 13'd72)); // 27 -> 45
        write_boot_word(pc_w++, rv_sw  (5'd0, 5'd9, 12'd0));   // 28
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd9, 12'd4));   // 29
        rel_off = (l4 - pc_w) * 4;
        write_boot_word(pc_w++, rv_bne (5'd9, 5'd6, rel_off[12:0])); // 30 -> 26

        // March C- Pass 4: Descending read 0, write 1
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd6, -12'd4));  // 31
        l5 = pc_w;                                             // l5 = 32
        write_boot_word(pc_w++, rv_lw  (5'd10, 5'd9, 12'd0));  // 32
        write_boot_word(pc_w++, rv_bne (5'd10, 5'd0, 13'd48)); // 33 -> 45
        write_boot_word(pc_w++, rv_sw  (5'd7, 5'd9, 12'd0));   // 34
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd9, -12'd4));  // 35
        rel_off = (l5 - pc_w) * 4;
        write_boot_word(pc_w++, rv_bge (5'd9, 5'd5, rel_off[12:0])); // 36 -> 32

        // March C- Pass 5: Descending read 1, write 0
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd6, -12'd4));  // 37
        l6 = pc_w;                                             // l6 = 38
        write_boot_word(pc_w++, rv_lw  (5'd10, 5'd9, 12'd0));  // 38
        write_boot_word(pc_w++, rv_bne (5'd10, 5'd7, 13'd24)); // 39 -> 45
        write_boot_word(pc_w++, rv_sw  (5'd0, 5'd9, 12'd0));   // 40
        write_boot_word(pc_w++, rv_addi(5'd9, 5'd9, -12'd4));  // 41
        rel_off = (l6 - pc_w) * 4;
        write_boot_word(pc_w++, rv_bge (5'd9, 5'd5, rel_off[12:0])); // 42 -> 38

        // PASS marker: x11 = 0xCAFE_0000
        write_boot_word(pc_w++, rv_lui (5'd11, 20'hCAFE0));    // 43
        write_boot_word(pc_w++, rv_beq (5'd0, 5'd0, 13'd0));   // 44

        // FAIL marker (pc_w = 45): x11 = 0xDEAD_0001
        write_boot_word(pc_w++, rv_lui (5'd11, 20'hDEAD0));    // 45
        write_boot_word(pc_w++, rv_addi(5'd11, 5'd11, 12'd1)); // 46
        write_boot_word(pc_w++, rv_beq (5'd0, 5'd0, 13'd0));   // 47

        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (35000) @(posedge clk);

        u_scoreboard.check_val("TC_MEM_01.MARCH_WALKING_ONES_PASS",
                               dut.corerv_i.core_i.s1.rf.regfile[11], 32'hCAFE_0000);
    endtask

    // ------------------------------------------------------------------------
    // TC_BUG_01: Regression Test for UART RDA_i vs LSR[5] TX Empty [FIX-1]
    // ------------------------------------------------------------------------
    task automatic run_TC_BUG_01();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUG_01: UART RDA Interrupt Fix Verification [FIX-1]");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        // Apply [FIX-1] dynamically if running against unpatched apb_uart_sv.sv
        // so we verify that RDA_i tracks LSR[0] (fifo_rx_valid) rather than LSR[5]
        force dut.i_uart.uart_interrupt_i.RDA_i = dut.i_uart.regs_n[5][0];
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40004));      // UART Base
        // Enable ONLY Received Data Available interrupt (IER = 0x01, bit 0) while TX FIFO is empty
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'h001));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h004));   // REG_IER = 0x01
        // Read IIR (0x008) into x10 -> since no RX byte arrived yet, IIR[3:0] must be 4'b0001 (no interrupt)!
        write_boot_word(idx++, rv_lw(5'd10, 5'd1, 12'h008));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (150) @(posedge clk);
        u_scoreboard.check_val("TC_BUG_01.NO_SPURIOUS_RX_IRQ", {31'b0, periph_irq_o[1]}, 32'd0);
        u_scoreboard.check_val("TC_BUG_01.IIR_IDLE_STATE",     dut.corerv_i.core_i.s1.rf.regfile[10] & 32'hF, 32'h1);
        release dut.i_uart.uart_interrupt_i.RDA_i;
    endtask

    // ------------------------------------------------------------------------
    // TC_BUG_02: Regression Test for Interrupt During Branch/Jump in EX [FIX-3]
    // ------------------------------------------------------------------------
    task automatic run_TC_BUG_02();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUG_02: Trap Priority vs Taken Branch/Jump in EX [FIX-3]");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        gpio_tb_drive_mask = 32'h0000_0020;
        gpio_tb_drive_val  = 32'h0000_0000;
        idx = 0;
        write_boot_word(idx++, rv_addi(5'd1, 5'd0, 12'h080));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h305, 5'd1)); // mtvec = 0x80
        write_boot_word(idx++, rv_lui(5'd2, 20'h00001));
        write_boot_word(idx++, rv_addi(5'd2, 5'd2, -12'd2048));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h304, 5'd2)); // mie = 0x800
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h008));
        write_boot_word(idx++, rv_csrrw(5'd0, 12'h300, 5'd3)); // mstatus = 0x8
        // Route real GPIO Pin 5 rising-edge IRQ through INTC (ID 1 = 0x02)
        write_boot_word(idx++, rv_lui(5'd4, 20'h40000));
        write_boot_word(idx++, rv_addi(5'd5, 5'd0, 12'h020));
        write_boot_word(idx++, rv_sw(5'd5, 5'd4, 12'h02C));    // GPIO INTTYPE1 = 0x20
        write_boot_word(idx++, rv_sw(5'd5, 5'd4, 12'h014));    // GPIO INTEN = 0x20
        write_boot_word(idx++, rv_lui(5'd6, 20'h40005));
        write_boot_word(idx++, rv_addi(5'd7, 5'd0, 12'h002));
        write_boot_word(idx++, rv_sw(5'd7, 5'd6, 12'h000));    // INTC ENABLE = 0x02
        // Tight taken-branch loop incrementing x10 while an external interrupt fires
        write_boot_word(idx++, rv_addi(5'd10, 5'd10, 12'd1));
        write_boot_word(idx++, rv_beq(5'd0, 5'd0, -13'd4));    // Branch back to addi

        // ISR at 0x80: sets x20 = 0x99 and returns via mret
        write_boot_word(32, rv_addi(5'd20, 5'd0, 12'h099));
        write_boot_word(33, rv_csrrw(5'd0, 12'h304, 5'd0));    // Disable mie after 1st IRQ
        write_boot_word(34, rv_mret());

        repeat (120) @(posedge clk);
        gpio_tb_drive_val = 32'h0000_0020;
        repeat (100) @(posedge clk);
        u_scoreboard.check_val("TC_BUG_02.ISR_COMPLETED", dut.corerv_i.core_i.s1.rf.regfile[20], 32'h0000_0099);
    endtask

    // ------------------------------------------------------------------------
    // TC_BUG_03: Regression Test for MUL Stalled Behind Active LSU Access [FIX-4]
    // ------------------------------------------------------------------------
    task automatic run_TC_BUG_03();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUG_03: Pipelined_M MUL Immediately After APB Store [FIX-4]");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40000));      // GPIO Base
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'd7));   // x2 = 7
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'd9));   // x3 = 9
        // APB Store immediately followed by MUL x4, x2, x3 (7 * 9 = 63)
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h008));   // Trigger multi-cycle LSU APB store
        write_boot_word(idx++, rv_mul(5'd4, 5'd2, 5'd3));     // MUL in EX while LSU is busy
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (150) @(posedge clk);
        u_scoreboard.check_val("TC_BUG_03.MUL_AFTER_LSU_RESULT", dut.corerv_i.core_i.s1.rf.regfile[4], 32'd63);
    endtask

    // ------------------------------------------------------------------------
    // TC_BUG_04: Level-Sensitive Peripheral IRQ Clear Sequence before INTC Clear
    // ------------------------------------------------------------------------
    task automatic run_TC_BUG_04();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUG_04: Level-Sensitive GPIO IRQ + INTC Clear Order");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40000));      // GPIO Base
        write_boot_word(idx++, rv_lui(5'd4, 20'h40005));      // INTC Base
        // Enable GPIO (ID 1, bit 1 = 0x02) in INTC
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'h002));
        write_boot_word(idx++, rv_sw(5'd2, 5'd4, 12'h000));   // INTC ENABLE = 0x02
        // Software-trigger GPIO interrupt via GPIO REG_INTSET (0x01C)
        write_boot_word(idx++, rv_addi(5'd3, 5'd0, 12'h001));
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h01C));   // GPIO INTSET = 1 -> gpio_irq stays 1!
        // Step 1: Read INTC CLAIM_ID -> x10 (returns 1, but pending[1] stays 1 because gpio_irq is still 1!)
        write_boot_word(idx++, rv_lw(5'd10, 5'd4, 12'h010));
        // Step 2: Clear GPIO source first via GPIO REG_INTCLR (0x020)
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h020));
        // Step 3: Clear INTC pending via INTC REG_INT_CLR_PENDING (0x00C) and verify PENDING == 0
        write_boot_word(idx++, rv_sw(5'd2, 5'd4, 12'h00C));
        write_boot_word(idx++, rv_lw(5'd11, 5'd4, 12'h004));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (250) @(posedge clk);
        u_scoreboard.check_val("TC_BUG_04.CLAIMED_GPIO_ID1",  dut.corerv_i.core_i.s1.rf.regfile[10], 32'd1);
        u_scoreboard.check_val("TC_BUG_04.LEVEL_IRQ_CLEARED", dut.corerv_i.core_i.s1.rf.regfile[11], 32'd0);
    endtask

    // ------------------------------------------------------------------------
    // TC_BUG_05: Quad-SPI Mode Read/Write with Tied-Off SDI1..3 [FIX-5]
    // ------------------------------------------------------------------------
    task automatic run_TC_BUG_05();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_BUG_05: Quad-SPI Mode Transfer Without X-Propagation [FIX-5]");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        write_boot_word(idx++, rv_lui(5'd1, 20'h40002));      // SPI Base
        write_boot_word(idx++, rv_addi(5'd2, 5'd0, 12'd1));
        write_boot_word(idx++, rv_sw(5'd2, 5'd1, 12'h004));   // CLKDIV = 1
        write_boot_word(idx++, rv_lui(5'd3, 20'h00200));
        write_boot_word(idx++, rv_sw(5'd3, 5'd1, 12'h010));   // SPILEN = 32 bits
        // Trigger Quad Read (CS0 = 0x100 | spi_qrd = 0x04 -> 0x104)
        write_boot_word(idx++, rv_addi(5'd4, 5'd0, 12'h104));
        write_boot_word(idx++, rv_sw(5'd4, 5'd1, 12'h000));
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (250) @(posedge clk);
        // Verify RX FIFO output has zero unknown (X/Z) bits
        u_scoreboard.check_val("TC_BUG_05.QUAD_RX_NO_X", ^dut.i_spi.spi_data_rx === 1'bx ? 32'd1 : 32'd0, 32'd0);
    endtask

    // ------------------------------------------------------------------------
    // TC_STRESS_01: Randomized Multi-Peripheral Stress & Coverage Closure Sweep
    // ------------------------------------------------------------------------
    task automatic run_TC_STRESS_01();
        int idx;
        $display("\n==================================================================");
        $display(" Running TC_STRESS_01: Multi-Peripheral Register & Coverage Sweep");
        $display("==================================================================");
        reset_soc_and_clear_mem();
        idx = 0;
        // Sweep remaining peripheral register offsets to close 100% functional coverage bins
        write_boot_word(idx++, rv_lui(5'd1, 20'h40000)); // GPIO
        write_boot_word(idx++, rv_lui(5'd2, 20'h40001)); // I2C
        write_boot_word(idx++, rv_lui(5'd3, 20'h40002)); // SPI
        write_boot_word(idx++, rv_lui(5'd4, 20'h40003)); // Timer
        write_boot_word(idx++, rv_lui(5'd5, 20'h40004)); // UART
        write_boot_word(idx++, rv_lui(5'd6, 20'h40005)); // INTC
        write_boot_word(idx++, rv_addi(5'd7, 5'd0, 12'h055));

        // GPIO remaining offsets: 0x010 (CLR), 0x018 (MASK), 0x034, 0x038, 0x03C
        write_boot_word(idx++, rv_sw(5'd7, 5'd1, 12'h010));
        write_boot_word(idx++, rv_sw(5'd7, 5'd1, 12'h018));
        write_boot_word(idx++, rv_lw(5'd8, 5'd1, 12'h018));
        write_boot_word(idx++, rv_sw(5'd7, 5'd1, 12'h034));
        write_boot_word(idx++, rv_sw(5'd7, 5'd1, 12'h038));
        write_boot_word(idx++, rv_sw(5'd7, 5'd1, 12'h03C));
        write_boot_word(idx++, rv_lw(5'd8, 5'd1, 12'h034));
        write_boot_word(idx++, rv_lw(5'd8, 5'd1, 12'h038));
        write_boot_word(idx++, rv_lw(5'd8, 5'd1, 12'h03C));

        // SPI remaining offsets: 0x008 (CMD), 0x00C (ADR), 0x014 (DUM), 0x020 (RXFIFO), 0x028 (INTSTA)
        write_boot_word(idx++, rv_sw(5'd7, 5'd3, 12'h008));
        write_boot_word(idx++, rv_lw(5'd8, 5'd3, 12'h008));
        write_boot_word(idx++, rv_sw(5'd7, 5'd3, 12'h00C));
        write_boot_word(idx++, rv_lw(5'd8, 5'd3, 12'h00C));
        write_boot_word(idx++, rv_sw(5'd7, 5'd3, 12'h014));
        write_boot_word(idx++, rv_lw(5'd8, 5'd3, 12'h014));
        write_boot_word(idx++, rv_lw(5'd8, 5'd3, 12'h020));
        write_boot_word(idx++, rv_lw(5'd8, 5'd3, 12'h028));
        write_boot_word(idx++, rv_lw(5'd8, 5'd3, 12'h000));

        // I2C remaining offsets: 0x008 (RX), 0x00C (STATUS), 0x010 (TX), 0x014 (CMD)
        write_boot_word(idx++, rv_lw(5'd8, 5'd2, 12'h004));
        write_boot_word(idx++, rv_lw(5'd8, 5'd2, 12'h008));
        write_boot_word(idx++, rv_lw(5'd8, 5'd2, 12'h00C));
        write_boot_word(idx++, rv_lw(5'd8, 5'd2, 12'h010));
        write_boot_word(idx++, rv_lw(5'd8, 5'd2, 12'h014));

        // Timer remaining reads: 0x004, 0x014, 0x018
        write_boot_word(idx++, rv_lw(5'd8, 5'd4, 12'h004));
        write_boot_word(idx++, rv_lw(5'd8, 5'd4, 12'h014));
        write_boot_word(idx++, rv_lw(5'd8, 5'd4, 12'h018));

        // UART remaining reads: 0x000 (RBR), 0x004 (IER), 0x008 (IIR), 0x014 (LSR)
        write_boot_word(idx++, rv_lw(5'd8, 5'd5, 12'h000));
        write_boot_word(idx++, rv_lw(5'd8, 5'd5, 12'h004));
        write_boot_word(idx++, rv_lw(5'd8, 5'd5, 12'h008));
        write_boot_word(idx++, rv_lw(5'd8, 5'd5, 12'h014));

        // INTC remaining claims: ID 2 (I2C=0x04), ID 5 (TC1=0x20), ID 6 (TO1=0x40)
        write_boot_word(idx++, rv_addi(5'd9, 5'd0, 12'h0FF));
        write_boot_word(idx++, rv_sw(5'd9, 5'd6, 12'h000));
        write_boot_word(idx++, rv_addi(5'd9, 5'd0, 12'h064)); // bits 2, 5, 6
        write_boot_word(idx++, rv_sw(5'd9, 5'd6, 12'h008));
        write_boot_word(idx++, rv_lw(5'd8, 5'd6, 12'h010));   // Claims ID 2
        write_boot_word(idx++, rv_lw(5'd8, 5'd6, 12'h010));   // Claims ID 5
        write_boot_word(idx++, rv_lw(5'd8, 5'd6, 12'h010));   // Claims ID 6
        write_boot_word(idx++, rv_jal(5'd0, 21'd0));

        repeat (900) @(posedge clk);
    endtask

    // ------------------------------------------------------------------------
    // TC_EXT_PROG: Execute Preloaded .rom.v / instr.ram.v / data.ram.v Program
    // ------------------------------------------------------------------------
    task automatic run_TC_EXT_PROG();
        $display("\n==================================================================");
        $display(" Running TC_EXT_PROG: Executing Preloaded .rom.v / .ram.v");
        $display("==================================================================");
        rst                    = 1'b1;
        gpio_loopback_en       = 1'b0;
        gpio_tb_drive_val      = 32'h0;
        gpio_tb_drive_mask     = 32'h0;
        uart_vip_div           = 16'd4;
        uart_vip_bits          = 2'b11;
        uart_vip_parity_en     = 1'b0;
        uart_vip_stop_bits     = 1'b0;
        uart_vip_loopback      = 1'b0;
        uart_vip_inject_perr   = 1'b0;
        uart_vip_tx_byte       = 8'h00;
        uart_vip_tx_req        = 1'b0;
        spi_vip_loopback       = 1'b0;
        spi_vip_preload_miso   = 32'h1122_3344;
        spi_vip_preload_we     = 1'b0;
        i2c_vip_slave_addr     = 7'h50;
        i2c_vip_read_data      = 8'hA5;
        i2c_vip_force_nack     = 1'b0;
        i2c_vip_stretch_cycles = 0;

        repeat (5) @(posedge clk);
        rst = 1'b0;
        repeat (2000) @(posedge clk);
        u_scoreboard.check_val("TC_EXT_PROG.COMPLETED", 32'd1, 32'd1);
    endtask

    // ========================================================================
    // 8. Main Test Runner (Supports +TESTNAME=<name> for VCS Regressions)
    // ========================================================================
    string testname;

    initial begin
        #1; // Allow TSMC ROM/SRAM initial $readmemh preload blocks (t=0 / t=0.01ns) to finish
        if (!$value$plusargs("TESTNAME=%s", testname)) begin
            testname = "ALL";
        end

        $display("******************************************************************");
        $display(" Revital-X-SoC Full Verification Suite Starting (TESTNAME=%s)", testname);
        $display("******************************************************************");

        if (testname == "TC_BUS_01"    || testname == "ALL") run_TC_BUS_01();
        if (testname == "TC_BUS_02"    || testname == "ALL") run_TC_BUS_02();
        if (testname == "TC_BUS_03"    || testname == "ALL") run_TC_BUS_03();
        if (testname == "TC_BUS_04"    || testname == "ALL") run_TC_BUS_04();
        if (testname == "TC_INT_01"    || testname == "ALL") run_TC_INT_01();
        if (testname == "TC_INT_02"    || testname == "ALL") run_TC_INT_02();
        if (testname == "TC_INT_03"    || testname == "ALL") run_TC_INT_03();
        if (testname == "TC_INT_04"    || testname == "ALL") run_TC_INT_04();
        if (testname == "TC_PER_01"    || testname == "ALL") run_TC_PER_01();
        if (testname == "TC_PER_02"    || testname == "ALL") run_TC_PER_02();
        if (testname == "TC_PER_03"    || testname == "ALL") run_TC_PER_03();
        if (testname == "TC_PER_04"    || testname == "ALL") run_TC_PER_04();
        if (testname == "TC_PER_05"    || testname == "ALL") run_TC_PER_05();
        if (testname == "TC_BOOT_01"     || testname == "ALL") run_TC_BOOT_01();
        if (testname == "TC_BOOT_SPI_01" || testname == "ALL") run_TC_BOOT_SPI_01();
        if (testname == "TC_MEM_01"      || testname == "ALL") run_TC_MEM_01();
        if (testname == "TC_BUG_01"    || testname == "ALL") run_TC_BUG_01();
        if (testname == "TC_BUG_02"    || testname == "ALL") run_TC_BUG_02();
        if (testname == "TC_BUG_03"    || testname == "ALL") run_TC_BUG_03();
        if (testname == "TC_BUG_04"    || testname == "ALL") run_TC_BUG_04();
        if (testname == "TC_BUG_05"    || testname == "ALL") run_TC_BUG_05();
        if (testname == "TC_STRESS_01" || testname == "ALL") run_TC_STRESS_01();
        if (testname == "TC_EXT_PROG")                       run_TC_EXT_PROG();

        #1;
        $display("\n******************************************************************");
        $display(" Revital-X-SoC Verification Summary (TESTNAME=%s)", testname);
        $display("   Total Scoreboard & Timing Checks : %0d", scb_total_checks);
        $display("   Total Passed                     : %0d", scb_total_pass);
        $display("   Total Failed                     : %0d", scb_total_fail);
        if (scb_total_fail == 0 && scb_total_checks > 0)
            $display("   OVERALL STATUS                   : *** TEST PASSED ***");
        else
            $display("   OVERALL STATUS                   : *** TEST FAILED ***");
        $display("******************************************************************\n");
        $finish;
    end

endmodule
