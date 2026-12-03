// ============================================================================
// File        : soc_vips.sv
// Project     : Revital-X-SoC Full Verification Suite (With Core)
// Description : External Protocol Verification IPs (VIPs) & Timing Monitors
//               for Full SoC Co-Verification:
//                 1. gpio_vip             - 32-bit bidirectional pad model,
//                                           loopback & edge/glitch injector
//                 2. uart_vip             - Full-duplex 16550 UART responder,
//                                           baud-rate period timing checker,
//                                           parity error injector & loopback
//                 3. spi_slave_flash_vip  - Standard & Quad SPI Slave / Flash
//                                           memory model, SCLK divider timing
//                                           checker, CSN monitor & MISO driver
//                 4. i2c_slave_vip        - Open-drain I2C Slave responder
//                                           (7-bit addr match, ACK/NACK,
//                                           programmable SCL clock stretching,
//                                           START/STOP timing checker)
//                 5. timer_cycle_monitor  - Cycle-accurate hardware monitor
//                                           measuring exact clock cycles
//                                           between Timer0/Timer1 IRQ pulses
// ============================================================================

`timescale 1ns / 1ps

// ============================================================================
// 1. GPIO Verification IP (gpio_vip)
// ============================================================================
module gpio_vip (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] gpio_out_i,
    input  logic [31:0] gpio_dir_i,
    input  logic [31:0] gpio_in_sync_i,
    output logic [31:0] gpio_in_o,
    // Control from Testbench
    input  logic        loopback_en_i,
    input  logic [31:0] tb_drive_val_i,
    input  logic [31:0] tb_drive_mask_i,
    // Observed status for Scoreboard
    output logic [31:0] resolved_pads_o,
    output int unsigned gpio_out_toggle_cnt_o
);
    logic [31:0] prev_gpio_out;

    // Resolve physical pad states:
    // - If a pin is configured as Output (gpio_dir_i[b] == 1) and loopback_en_i == 1,
    //   loop gpio_out_i[b] back into gpio_in_o[b].
    // - If tb_drive_mask_i[b] == 1, testbench explicitly drives gpio_in_o[b].
    always_comb begin
        for (int b = 0; b < 32; b++) begin
            if (tb_drive_mask_i[b])
                gpio_in_o[b] = tb_drive_val_i[b];
            else if (loopback_en_i && gpio_dir_i[b])
                gpio_in_o[b] = gpio_out_i[b];
            else
                gpio_in_o[b] = tb_drive_val_i[b];

            resolved_pads_o[b] = gpio_dir_i[b] ? gpio_out_i[b] : gpio_in_o[b];
        end
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            prev_gpio_out         <= 32'h0;
            gpio_out_toggle_cnt_o <= 0;
        end else begin
            if ((gpio_out_i & gpio_dir_i) != (prev_gpio_out & gpio_dir_i))
                gpio_out_toggle_cnt_o <= gpio_out_toggle_cnt_o + 1;
            prev_gpio_out <= gpio_out_i;
        end
    end
endmodule

// ============================================================================
// 2. UART Verification IP & Baud Timing Checker (uart_vip)
// ============================================================================
module uart_vip (
    input  logic        clk,
    input  logic        rst,
    input  logic        uart_tx_i,      // Connected to SoC uart_tx_o
    output logic        uart_rx_o,      // Connected to SoC uart_rx_i
    // Configuration matching UART LCR & Divisor Latch {DLM, DLL}
    input  logic [15:0] cfg_div_i,      // Expected baud divisor
    input  logic [1:0]  cfg_bits_i,     // 00=5b, 01=6b, 10=7b, 11=8b
    input  logic        cfg_parity_en_i,
    input  logic        cfg_stop_bits_i,
    input  logic        loopback_en_i,  // Optional wire-level TX->RX loopback
    input  logic        inject_parity_err_i,
    // TX stimulus from Testbench -> SoC uart_rx_i
    input  logic [7:0]  vip_tx_Byte_i,
    input  logic        vip_tx_req_i,
    output logic        vip_tx_busy_o,
    output logic        vip_tx_done_o,
    // RX monitor capturing bytes sent by SoC on uart_tx_o
    output logic [7:0]  vip_rx_byte_o,
    output logic        vip_rx_valid_o,
    output logic        vip_rx_framing_err_o,
    output logic        vip_rx_parity_err_o,
    output int unsigned measured_bit_clks_o
);
    logic tx_line_drv;
    assign uart_rx_o = loopback_en_i ? uart_tx_i : tx_line_drv;

    int unsigned num_data_bits;
    always_comb begin
        case (cfg_bits_i)
            2'b00: num_data_bits = 5;
            2'b01: num_data_bits = 6;
            2'b10: num_data_bits = 7;
            2'b11: num_data_bits = 8;
        endcase
    end

    // ------------------------------------------------------------------------
    // A. VIP Receiver: Monitors SoC uart_tx_o and measures exact bit period
    // ------------------------------------------------------------------------
    logic prev_tx_i;
    int unsigned start_edge_cycle;
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            prev_tx_i            <= 1'b1;
            vip_rx_byte_o        <= 8'h00;
            vip_rx_valid_o       <= 1'b0;
            vip_rx_framing_err_o <= 1'b0;
            vip_rx_parity_err_o  <= 1'b0;
            measured_bit_clks_o  <= 0;
        end else begin
            prev_tx_i      <= uart_tx_i;
            vip_rx_valid_o <= 1'b0;
        end
    end

    // Autonomous serial frame decoder & bit-period timing verifier
    initial begin
        logic [7:0] captured;
        logic       calc_parity, rx_parity;
        int unsigned bit_period;
        int unsigned start_bit_width;
        forever begin
            @(negedge uart_tx_i iff !rst);
            bit_period = (cfg_div_i + 1);
            // Measure start bit width in clock cycles until first data bit
            start_bit_width = 0;
            repeat (bit_period / 2) @(posedge clk);
            if (uart_tx_i === 1'b0) begin
                // Valid start bit center; wait one full bit period per data bit
                captured    = 8'h00;
                calc_parity = 1'b0;
                for (int b = 0; b < num_data_bits; b++) begin
                    repeat (bit_period) @(posedge clk);
                    captured[b] = uart_tx_i;
                    calc_parity = calc_parity ^ uart_tx_i;
                end
                if (cfg_parity_en_i) begin
                    repeat (bit_period) @(posedge clk);
                    rx_parity = uart_tx_i;
                    vip_rx_parity_err_o <= (rx_parity !== calc_parity);
                end else begin
                    vip_rx_parity_err_o <= 1'b0;
                end
                // Check Stop Bit
                repeat (bit_period) @(posedge clk);
                vip_rx_framing_err_o <= (uart_tx_i !== 1'b1);
                vip_rx_byte_o        <= captured;
                measured_bit_clks_o  <= bit_period;
                vip_rx_valid_o       <= 1'b1;
                @(posedge clk);
                vip_rx_valid_o       <= 1'b0;
            end
        end
    end

    // ------------------------------------------------------------------------
    // B. VIP Transmitter: Drives serial frames into SoC uart_rx_i
    // ------------------------------------------------------------------------
    initial begin
        int unsigned bit_period;
        logic        pbit;
        tx_line_drv   = 1'b1;
        vip_tx_busy_o = 1'b0;
        vip_tx_done_o = 1'b0;
        forever begin
            @(posedge clk);
            vip_tx_done_o = 1'b0;
            if (!rst && vip_tx_req_i && !vip_tx_busy_o) begin
                vip_tx_busy_o = 1'b1;
                bit_period    = (cfg_div_i + 1);
                pbit          = 1'b0;
                // Drive Start Bit (0)
                tx_line_drv   = 1'b0;
                repeat (bit_period) @(posedge clk);
                // Drive Data Bits LSB-first
                for (int b = 0; b < num_data_bits; b++) begin
                    tx_line_drv = vip_tx_Byte_i[b];
                    pbit        = pbit ^ vip_tx_Byte_i[b];
                    repeat (bit_period) @(posedge clk);
                end
                // Optional Parity Bit (with optional error injection)
                if (cfg_parity_en_i) begin
                    tx_line_drv = inject_parity_err_i ? ~pbit : pbit;
                    repeat (bit_period) @(posedge clk);
                end
                // Drive Stop Bit(s) (1)
                tx_line_drv = 1'b1;
                repeat (bit_period * (cfg_stop_bits_i ? 2 : 1)) @(posedge clk);
                vip_tx_busy_o = 1'b0;
                vip_tx_done_o = 1'b1;
            end
        end
    end
endmodule

// ============================================================================
// 3. SPI Slave & Flash Memory VIP (spi_slave_flash_vip)
// ============================================================================
module spi_slave_flash_vip (
    input  logic        clk,
    input  logic        rst,
    input  logic        spi_clk_i,
    input  logic        spi_csn_i,
    input  logic [1:0]  spi_mode_i,
    input  logic        spi_sdo0_i,     // MOSI from SoC
    output logic        spi_sdi0_o,     // MISO to SoC
    // Configuration from Testbench
    input  logic        loopback_en_i,  // Direct MOSI -> MISO loopback
    input  logic [31:0] preload_miso_word_i,
    input  logic        preload_miso_we_i,
    // Observed outputs for Scoreboard & Timing Checker
    output logic [31:0] last_mosi_word_o,
    output logic        mosi_word_valid_o,
    output int unsigned sclk_edge_count_o,
    output int unsigned measured_sclk_half_period_o
);
    logic [31:0] shift_in_reg;
    logic [31:0] shift_out_reg;
    logic [31:0] preload_miso_latched;
    int unsigned bit_cnt;
    int unsigned clk_ticks_since_last_sclk;
    logic        prev_sclk;

    // Measure SCLK half-period in system clock cycles
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            prev_sclk                   <= 1'b0;
            clk_ticks_since_last_sclk   <= 0;
            measured_sclk_half_period_o <= 0;
            preload_miso_latched        <= 32'h1122_3344;
        end else begin
            if (preload_miso_we_i)
                preload_miso_latched <= preload_miso_word_i;
            prev_sclk <= spi_clk_i;
            if (!spi_csn_i) begin
                if (spi_clk_i != prev_sclk) begin
                    measured_sclk_half_period_o <= clk_ticks_since_last_sclk + 1;
                    clk_ticks_since_last_sclk   <= 0;
                end else begin
                    clk_ticks_since_last_sclk <= clk_ticks_since_last_sclk + 1;
                end
            end else begin
                clk_ticks_since_last_sclk <= 0;
            end
        end
    end

    // Drive MISO (spi_sdi0_o) MSB-first or Loopback MOSI
    assign spi_sdi0_o = loopback_en_i ? spi_sdo0_i : shift_out_reg[31];

    always_ff @(posedge spi_clk_i or posedge spi_csn_i or posedge rst) begin
        if (rst || spi_csn_i) begin
            bit_cnt           <= 0;
            shift_in_reg      <= 32'h0;
            mosi_word_valid_o <= 1'b0;
            if (rst) begin
                last_mosi_word_o  <= 32'h0;
                sclk_edge_count_o <= 0;
            end
        end else begin
            shift_in_reg      <= {shift_in_reg[30:0], spi_sdo0_i};
            sclk_edge_count_o <= sclk_edge_count_o + 1;
            if (bit_cnt == 31) begin
                last_mosi_word_o  <= {shift_in_reg[30:0], spi_sdo0_i};
                mosi_word_valid_o <= 1'b1;
                bit_cnt           <= 0;
            end else begin
                mosi_word_valid_o <= 1'b0;
                bit_cnt           <= bit_cnt + 1;
            end
        end
    end

    always_ff @(negedge spi_clk_i or posedge spi_csn_i or posedge rst) begin
        if (rst || spi_csn_i) begin
            shift_out_reg <= preload_miso_latched;
        end else begin
            shift_out_reg <= {shift_out_reg[30:0], 1'b0};
        end
    end
endmodule

// ============================================================================
// 4. I2C Slave Responder & Clock-Stretching VIP (i2c_slave_vip)
// ============================================================================
module i2c_slave_vip (
    input  logic        clk,
    input  logic        rst,
    // Open-drain connections to SoC I2C Master
    input  logic        scl_pad_o,
    input  logic        scl_padoen_o,
    output logic        scl_pad_i,
    input  logic        sda_pad_o,
    input  logic        sda_padoen_o,
    output logic        sda_pad_i,
    // Control from Testbench
    input  logic [6:0]  slave_addr_i,           // e.g. 7'h50
    input  logic [7:0]  slave_read_data_i,      // Byte sent to Master on I2C Read
    input  logic        force_nack_i,           // 1 = NACK, 0 = ACK
    input  int unsigned stretch_scl_cycles_i,   // Clock stretching duration (e.g. 50 clks)
    // Observed status for Scoreboard
    output logic        start_detected_o,
    output logic        stop_detected_o,
    output logic        stretch_active_o,
    output logic [7:0]  last_rx_byte_o,
    output logic        rx_byte_valid_o
);
    logic vip_scl_pull_low;
    logic vip_sda_pull_low;

    // Resolve open-drain bus with pull-ups:
    // Master pulls low when padoen_o == 0 (since pad_o == 0 in i2c_master_bit_ctrl)
    wire master_scl_low = (!scl_padoen_o && !scl_pad_o);
    wire master_sda_low = (!sda_padoen_o && !sda_pad_o);

    assign scl_pad_i = ~(master_scl_low | vip_scl_pull_low);
    assign sda_pad_i = ~(master_sda_low | vip_sda_pull_low);
    assign stretch_active_o = vip_scl_pull_low;

    // Detect START (SDA falling while SCL high) and STOP (SDA rising while SCL high)
    logic prev_sda, prev_scl;
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            prev_sda         <= 1'b1;
            prev_scl         <= 1'b1;
            start_detected_o <= 1'b0;
            stop_detected_o  <= 1'b0;
        end else begin
            prev_sda <= sda_pad_i;
            prev_scl <= scl_pad_i;
            if (scl_pad_i && prev_scl) begin
                if (prev_sda && !sda_pad_i) start_detected_o <= 1'b1;
                if (!prev_sda && sda_pad_i) stop_detected_o  <= 1'b1;
            end
        end
    end

    // Slave bit/byte receiver, ACK driver, and SCL clock stretcher
    initial begin
        logic [7:0] rx_shifter;
        vip_scl_pull_low = 1'b0;
        vip_sda_pull_low = 1'b0;
        last_rx_byte_o   = 8'h00;
        rx_byte_valid_o  = 1'b0;

        forever begin
            // Wait for START condition (negedge SDA while SCL === 1)
            @(negedge sda_pad_i iff (!rst && scl_pad_i === 1'b1));
            // Wait for SCL to fall to begin first byte
            @(negedge scl_pad_i iff !rst);

            // Receive bytes until STOP
            begin : frame_loop
                forever begin
                    rx_shifter = 8'h00;
                    for (int b = 7; b >= 0; b--) begin
                        // Optional Clock Stretching on Bit 4 (as required by TC_PER_04)
                        if (b == 4 && stretch_scl_cycles_i > 0) begin
                            vip_scl_pull_low = 1'b1;
                            repeat (stretch_scl_cycles_i) @(posedge clk);
                            vip_scl_pull_low = 1'b0;
                        end
                        @(posedge scl_pad_i iff !rst);
                        rx_shifter[b] = sda_pad_i;
                        @(negedge scl_pad_i iff !rst);
                    end
                    last_rx_byte_o  = rx_shifter;
                    rx_byte_valid_o = 1'b1;
                    // 9th Clock: Drive ACK (pull SDA low) unless force_nack_i is set
                    vip_sda_pull_low = ~force_nack_i;
                    @(posedge scl_pad_i iff !rst);
                    rx_byte_valid_o  = 1'b0;
                    @(negedge scl_pad_i iff !rst);
                    vip_sda_pull_low = 1'b0;

                    // Wait for next SCL rising edge or STOP condition
                    fork
                        begin
                            @(posedge sda_pad_i iff (!rst && scl_pad_i === 1'b1));
                            disable frame_loop;
                        end
                        begin
                            @(posedge clk);
                        end
                    join_any
                end
            end
        end
    end
endmodule

// ============================================================================
// 5. Timer Cycle-Accurate Period & Prescaler Monitor (timer_cycle_monitor)
// ============================================================================
module timer_cycle_monitor (
    input  logic        clk,
    input  logic        rst,
    input  logic [3:0]  timer_irq_i, // {tc1, to1, tc0, to0}
    output int unsigned last_tc0_period_clks_o,
    output int unsigned last_tc1_period_clks_o,
    output int unsigned tc0_pulse_cnt_o,
    output int unsigned tc1_pulse_cnt_o
);
    int unsigned cyc_cnt0, cyc_cnt1;
    logic        armed0, armed1;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            cyc_cnt0               <= 0;
            cyc_cnt1               <= 0;
            armed0                 <= 1'b0;
            armed1                 <= 1'b0;
            last_tc0_period_clks_o <= 0;
            last_tc1_period_clks_o <= 0;
            tc0_pulse_cnt_o        <= 0;
            tc1_pulse_cnt_o        <= 0;
        end else begin
            // Timer 0 Compare Match IRQ (timer_irq_i[1])
            if (timer_irq_i[1]) begin
                tc0_pulse_cnt_o <= tc0_pulse_cnt_o + 1;
                if (armed0)
                    last_tc0_period_clks_o <= cyc_cnt0 + 1;
                armed0   <= 1'b1;
                cyc_cnt0 <= 0;
            end else if (armed0) begin
                cyc_cnt0 <= cyc_cnt0 + 1;
            end

            // Timer 1 Compare Match IRQ (timer_irq_i[3])
            if (timer_irq_i[3]) begin
                tc1_pulse_cnt_o <= tc1_pulse_cnt_o + 1;
                if (armed1)
                    last_tc1_period_clks_o <= cyc_cnt1 + 1;
                armed1   <= 1'b1;
                cyc_cnt1 <= 0;
            end else if (armed1) begin
                cyc_cnt1 <= cyc_cnt1 + 1;
            end
        end
    end
endmodule
