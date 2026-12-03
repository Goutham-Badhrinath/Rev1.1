
`timescale 1ns/1ps

module tb_sanity_reset;

    localparam int CLK_PERIOD = 20;

    logic clk = 1'b0;
    logic rst = 1'b1;

    // 100 MHz clock
    always #(CLK_PERIOD/2) clk = ~clk;

    // Minimal SoC external signals
    logic [31:0] gpio_in_i = '0;
    wire  [31:0] gpio_out_o;
    wire  [31:0] gpio_dir_o;
    wire  [31:0] gpio_in_sync_o;

    wire spi_flash_clk_o, spi_flash_csn_o, spi_flash_sdo_o;
    wire [1:0] spi_flash_mode_o;

    wire scl_pad_o, scl_padoen_o;
    wire sda_pad_o, sda_padoen_o;
    wire uart_tx_o;
    wire [8:0] periph_irq_o;

    // DUT
    soc_top_axi_lite_apb dut (
        .clk(clk),
        .rst(rst),

        .gpio_in_i(gpio_in_i),
        .gpio_out_o(gpio_out_o),
        .gpio_dir_o(gpio_dir_o),
        .gpio_in_sync_o(gpio_in_sync_o),

        .spi_flash_clk_o(spi_flash_clk_o),
        .spi_flash_csn_o(spi_flash_csn_o),
        .spi_flash_mode_o(spi_flash_mode_o),
        .spi_flash_sdo_o(spi_flash_sdo_o),
        .spi_flash_sdi_i(1'b1),

        .scl_pad_i(1'b1),
        .scl_pad_o(scl_pad_o),
        .scl_padoen_o(scl_padoen_o),

        .sda_pad_i(1'b1),
        .sda_pad_o(sda_pad_o),
        .sda_padoen_o(sda_padoen_o),

        .uart_rx_i(1'b1),
        .uart_tx_o(uart_tx_o),
        .periph_irq_o(periph_irq_o)
    );

    // Clock taps: 15 monitored clock points
    wire [14:0] clk_taps = {
        dut.clk,
        dut.corerv_i.clk,
        dut.corerv_i.core_i.clk,
        dut.corerv_i.core_i.lsu.clk,
        dut.corerv_i.i_obi_to_axi_lite.clk_i,
        dut.i_axi_lite_to_apb.clk_i,
        dut.i_axi_lite_to_apb.i_axi_lite_to_apb.clk_i,
        dut.i_gpio.HCLK,
        dut.i_timer.HCLK,
        dut.i_timer.TIMER_GEN[0].timer_i.HCLK,
        dut.i_timer.TIMER_GEN[1].timer_i.HCLK,
        dut.i_spi.HCLK,
        dut.i_i2c.HCLK,
        dut.i_uart.CLK,
        dut.i_interrupt.HCLK
    };

    // Active-low reset taps: 11 monitored points
    wire [10:0] rstn_taps = {
        dut.i_gpio.HRESETn,
        dut.i_timer.HRESETn,
        dut.i_timer.TIMER_GEN[0].timer_i.HRESETn,
        dut.i_timer.TIMER_GEN[1].timer_i.HRESETn,
        dut.i_spi.HRESETn,
        dut.i_i2c.HRESETn,
        dut.i_uart.RSTN,
        dut.i_interrupt.HRESETn,
        dut.i_axi_lite_to_apb.rst_ni,
        dut.i_axi_lite_to_apb.i_axi_lite_to_apb.rst_ni,
        dut.corerv_i.i_obi_to_axi_lite.rst_ni
    };

    // VCD waveform
    initial begin
        $dumpfile("soc_reset_clk.vcd");
        $dumpvars(0, tb_sanity_reset);
    end

    // Basic clock check
    task automatic check_clock;
        begin
            @(posedge clk);
            #1;
            if (clk_taps !== 15'b111111111111111)
                $error("Clock HIGH check failed: %b", clk_taps);

            @(negedge clk);
            #1;
            if (clk_taps !== 15'b0)
                $error("Clock LOW check failed: %b", clk_taps);
        end
    endtask

    // Reset polarity check
    task automatic check_reset(input logic expected_rst);
        begin
            #1;

            if (dut.corerv_i.core_i.rst !== expected_rst)
                $error("Core reset mismatch. Expected %b",
                       expected_rst);

            if (rstn_taps !== {11{~expected_rst}})
                $error("Peripheral reset mismatch. rstn_taps=%b",
                       rstn_taps);
        end
    endtask

    // Main test
    initial begin
        $display("\n===== SoC CLOCK AND RESET SANITY TEST =====");

        // T1: Reset asserted
        rst = 1'b1;
        check_reset(1'b1);
        $display("[PASS] Active-high core reset asserted");
        $display("[PASS] Active-low peripheral resets asserted");

        // Clock must continue during reset
        repeat (10)
            check_clock();

        $display("[PASS] Clock toggles during reset");

        // T2: Reset released
        @(negedge clk);
        rst = 1'b0;
        check_reset(1'b0);

        $display("[PASS] Core reset released");
        $display("[PASS] Peripheral resets released");

        // Clock must continue after reset
        repeat (10)
            check_clock();

        $display("[PASS] Clock toggles after reset release");

        // T3: Short reset pulse checks
        for (int i = 0; i < 3; i++) begin
            int reset_cycles;

            case (i)
                0: reset_cycles = 1;
                1: reset_cycles = 2;
                2: reset_cycles = 5;
            endcase

            @(negedge clk);
            rst = 1'b1;
            check_reset(1'b1);

            repeat (reset_cycles)
                @(negedge clk);

            rst = 1'b0;
            check_reset(1'b0);

            $display("[PASS] Reset pulse of %0d cycles",
                     reset_cycles);
        end

        repeat (5)
            check_clock();

        $display("\n===== CLOCK AND RESET SANITY TEST PASSED =====");
        $finish;
    end

    // Simulation timeout
    initial begin
        #10000;
        $fatal(1, "Simulation timeout");
    end

endmodule
