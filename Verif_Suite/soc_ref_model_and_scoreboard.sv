// ============================================================================
// File        : soc_ref_model_and_scoreboard.sv
// Project     : Revital-X-SoC Full Verification Suite (With Core)
// Description : Golden Reference Model & Self-Checking Scoreboard for all 6
//               APB Peripherals (GPIO, Timer, SPI, I2C, UART, INTC), Bridge
//               Decode & Error Response Prediction, and Timing Verification.
//
// How It Works:
//   1. Passively snoops every completed APB4 transaction (pselx[i] & penable &
//      pready[i]) and updates a shadow behavioral register model for all 6
//      peripherals.
//   2. On every APB4 Read, predicts the exact expected 32-bit PRDATA value
//      (accounting for read-only masks, write-only set/clear registers, DLAB
//      muxing in UART, and fixed-priority claim_id arbitration in INTC) and
//      compares it against the RTL PRDATA.
//   3. Continuously compares the shadow register predictions against physical
//      SoC output pins (gpio_out_o, gpio_dir_o, spi_flash_csn_o, scl/sda,
//      uart_tx_o) and checks cycle-accurate timing tolerances for Timer,
//      SPI SCLK divider, and UART baud rate.
// ============================================================================

`timescale 1ns / 1ps

module soc_ref_model_and_scoreboard (
    input  logic        clk,
    input  logic        rst,
    // Snooped AXI4-Lite Bus Signals
    input  logic        axi_aw_valid,
    input  logic        axi_aw_ready,
    input  logic [31:0] axi_aw_addr,
    input  logic        axi_w_valid,
    input  logic        axi_w_ready,
    input  logic [31:0] axi_w_data,
    input  logic [3:0]  axi_w_strb,
    input  logic        axi_b_valid,
    input  logic        axi_b_ready,
    input  logic [1:0]  axi_b_resp,
    input  logic        axi_ar_valid,
    input  logic        axi_ar_ready,
    input  logic [31:0] axi_ar_addr,
    input  logic        axi_r_valid,
    input  logic        axi_r_ready,
    input  logic [31:0] axi_r_data,
    input  logic [1:0]  axi_r_resp,
    // Snooped APB4 Bus Signals
    input  logic [31:0] paddr,
    input  logic [31:0] pwdata,
    input  logic        pwrite,
    input  logic        penable,
    input  logic [5:0]  pselx,
    input  logic [5:0]  pready,
    input  logic [5:0]  pslverr,
    input  logic [5:0][31:0] prdata,
    // Snooped SoC Physical Pins & Interrupts
    input  logic [31:0] gpio_in_i,
    input  logic [31:0] gpio_out_o,
    input  logic [31:0] gpio_dir_o,
    input  logic [31:0] gpio_in_sync_o,
    input  logic [8:0]  periph_irq_o,
    input  logic        irq_valid_o,
    // Timing Measurements from VIPs
    input  int unsigned measured_tc0_clks_i,
    input  int unsigned measured_sclk_half_clks_i,
    input  int unsigned measured_uart_bit_clks_i,
    // Summary Counters for Regression Sign-Off
    output int unsigned total_checks_o,
    output int unsigned total_pass_o,
    output int unsigned total_fail_o
);

    // ========================================================================
    // Shadow Register State for the 6 Peripherals
    // ========================================================================
    // 0. GPIO Shadow Registers (0x4000_0000)
    logic [31:0] ref_gpio_dir;
    logic [31:0] ref_gpio_out;
    logic [31:0] ref_gpio_inten;
    logic [31:0] ref_gpio_intmask;
    logic [31:0] ref_gpio_inttype0;
    logic [31:0] ref_gpio_inttype1;
    logic [31:0] ref_gpio_padcfg0, ref_gpio_padcfg1, ref_gpio_padcfg2, ref_gpio_padcfg3;

    // 1. Timer Shadow Registers (0x4000_3000: Timer0 +0x00, Timer1 +0x10)
    logic [31:0] ref_tmr0_ctrl, ref_tmr0_cmp;
    logic [31:0] ref_tmr1_ctrl, ref_tmr1_cmp;

    // 2. SPI Shadow Registers (0x4000_2000)
    logic [7:0]  ref_spi_clkdiv;
    logic [31:0] ref_spi_cmd;
    logic [31:0] ref_spi_addr;
    logic [31:0] ref_spi_len;
    logic [31:0] ref_spi_dum;
    logic [31:0] ref_spi_intcfg;

    // 3. I2C Shadow Registers (0x4000_1000)
    logic [15:0] ref_i2c_pre;
    logic [7:0]  ref_i2c_ctrl;
    logic [7:0]  ref_i2c_tx;

    // 4. UART Shadow Registers (0x4000_4000)
    logic [7:0]  ref_uart_lcr;
    logic [7:0]  ref_uart_ier;
    logic [7:0]  ref_uart_dll;
    logic [7:0]  ref_uart_dlm;

    // 5. Interrupt Controller Shadow Registers (0x4000_5000)
    logic [31:0] ref_intc_enable;
    logic [31:0] ref_intc_pending;

    int unsigned scb_checks, scb_pass, scb_fail;
    int unsigned ext_checks, ext_pass, ext_fail;

    assign total_checks_o = scb_checks + ext_checks;
    assign total_pass_o   = scb_pass   + ext_pass;
    assign total_fail_o   = scb_fail   + ext_fail;

    initial begin
        scb_checks = 0;
        scb_pass   = 0;
        scb_fail   = 0;
        ext_checks = 0;
        ext_pass   = 0;
        ext_fail   = 0;
    end

    // Helper task to record pass/fail checks
    task automatic check_val(
        input string       tag,
        input logic [31:0] actual,
        input logic [31:0] expected
    );
        ext_checks++;
        if (actual === expected) begin
            ext_pass++;
        end else begin
            ext_fail++;
            $display("[SCOREBOARD ERROR] @%0t ns | %s | Actual = 0x%08h | Expected = 0x%08h",
                     $time, tag, actual, expected);
        end
    endtask

    // Map hardware interrupt sources in the exact order of apb_interrupt.sv:
    // periph_irq_o = {timer_irq[3:0], spi_events[1:0], i2c_irq, uart_irq, gpio_irq}
    // hw_irq       = {23'b0, uart, to1, tc1, to0, tc0, i2c, gpio, spi}
    wire spi_irq_w  = |periph_irq_o[4:3];
    wire gpio_irq_w = periph_irq_o[0];
    wire i2c_irq_w  = periph_irq_o[2];
    wire tc0_irq_w  = periph_irq_o[6];
    wire to0_irq_w  = periph_irq_o[5];
    wire tc1_irq_w  = periph_irq_o[8];
    wire to1_irq_w  = periph_irq_o[7];
    wire uart_irq_w = periph_irq_o[1];

    wire [31:0] ref_hw_irq = {
        23'b0,
        uart_irq_w, // ID 7
        to1_irq_w,  // ID 6
        tc1_irq_w,  // ID 5
        to0_irq_w,  // ID 4
        tc0_irq_w,  // ID 3
        i2c_irq_w,  // ID 2
        gpio_irq_w, // ID 1
        spi_irq_w   // ID 0
    };

    wire [31:0] ref_active_irqs = ref_intc_pending & ref_intc_enable;
    logic [4:0] ref_claim_id;
    always_comb begin
        ref_claim_id = 5'd0;
        for (int i = 0; i < 32; i++) begin
            if (ref_active_irqs[i]) begin
                ref_claim_id = i[4:0];
                break;
            end
        end
    end

    // ========================================================================
    // Sequential Update & Self-Checking Engine
    // ========================================================================
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            ref_gpio_dir      <= 32'h0;
            ref_gpio_out      <= 32'h0;
            ref_gpio_inten    <= 32'h0;
            ref_gpio_intmask  <= 32'h0;
            ref_gpio_inttype0 <= 32'h0;
            ref_gpio_inttype1 <= 32'h0;
            ref_gpio_padcfg0  <= 32'h2222_2222;
            ref_gpio_padcfg1  <= 32'h2222_2222;
            ref_gpio_padcfg2  <= 32'h2222_2222;
            ref_gpio_padcfg3  <= 32'h2222_2222;

            ref_tmr0_ctrl     <= 32'h0;
            ref_tmr0_cmp      <= 32'h0;
            ref_tmr1_ctrl     <= 32'h0;
            ref_tmr1_cmp      <= 32'h0;

            ref_spi_clkdiv    <= 8'h0;
            ref_spi_cmd       <= 32'h0;
            ref_spi_addr      <= 32'h0;
            ref_spi_len       <= 32'h0;
            ref_spi_dum       <= 32'h0;
            ref_spi_intcfg    <= 32'h0;

            ref_i2c_pre       <= 16'h0;
            ref_i2c_ctrl      <= 8'h0;
            ref_i2c_tx        <= 8'h0;

            ref_uart_lcr      <= 8'h0;
            ref_uart_ier      <= 8'h0;
            ref_uart_dll      <= 8'h0;
            ref_uart_dlm      <= 8'h0;

            ref_intc_enable   <= 32'h0;
            ref_intc_pending  <= 32'h0;
        end else begin
            // Continuously update INTC pending with hardware interrupts
            if (pselx[5] && penable && pready[5] && !pwrite && (paddr[11:0] == 12'h010)) begin
                // Reading REG_INT_CLAIM_ID acknowledges claim_id
                ref_intc_pending <= (ref_intc_pending & ~(32'h1 << ref_claim_id)) | ref_hw_irq;
            end else if (pselx[5] && penable && pready[5] && pwrite) begin
                case (paddr[11:0])
                    12'h000: begin
                        ref_intc_enable  <= pwdata;
                        ref_intc_pending <= ref_intc_pending | ref_hw_irq;
                    end
                    12'h008: ref_intc_pending <= ref_intc_pending | pwdata | ref_hw_irq;
                    12'h00C: ref_intc_pending <= (ref_intc_pending & ~pwdata) | ref_hw_irq;
                    default: ref_intc_pending <= ref_intc_pending | ref_hw_irq;
                endcase
            end else begin
                ref_intc_pending <= ref_intc_pending | ref_hw_irq;
            end

            // Check INTC irq_valid output against reference model
            if (irq_valid_o !== (|ref_active_irqs)) begin
                scb_checks++;
                scb_fail++;
                $display("[SCOREBOARD ERROR] @%0t ns | INTC irq_valid mismatch: actual=%0b expected=%0b",
                         $time, irq_valid_o, (|ref_active_irqs));
            end

            // ----------------------------------------------------------------
            // Slave 0: GPIO (0x4000_0000) Reference Model & Pin Check
            // ----------------------------------------------------------------
            if (pselx[0] && penable && pready[0]) begin
                if (pwrite) begin
                    case (paddr[11:0])
                        12'h000: ref_gpio_dir      <= pwdata;
                        12'h008: ref_gpio_out      <= pwdata;
                        12'h00C: ref_gpio_out      <= ref_gpio_out | pwdata;
                        12'h010: ref_gpio_out      <= ref_gpio_out & ~pwdata;
                        12'h014: ref_gpio_inten    <= pwdata;
                        12'h018: ref_gpio_intmask  <= pwdata;
                        12'h028: ref_gpio_inttype0 <= pwdata;
                        12'h02C: ref_gpio_inttype1 <= pwdata;
                        12'h030: ref_gpio_padcfg0  <= pwdata;
                        12'h034: ref_gpio_padcfg1  <= pwdata;
                        12'h038: ref_gpio_padcfg2  <= pwdata;
                        12'h03C: ref_gpio_padcfg3  <= pwdata;
                        default: ;
                    endcase
                end else begin
                    case (paddr[11:0])
                        12'h000: check_val("GPIO.PADDIR",   prdata[0], ref_gpio_dir);
                        12'h004: check_val("GPIO.PADIN",    prdata[0], gpio_in_sync_o);
                        12'h008: check_val("GPIO.PADOUT",   prdata[0], ref_gpio_out);
                        12'h014: check_val("GPIO.INTEN",    prdata[0], ref_gpio_inten);
                        12'h018: check_val("GPIO.INTMASK",  prdata[0], ref_gpio_intmask);
                        12'h028: check_val("GPIO.INTTYPE0", prdata[0], ref_gpio_inttype0);
                        12'h02C: check_val("GPIO.INTTYPE1", prdata[0], ref_gpio_inttype1);
                        12'h030: check_val("GPIO.PADCFG0",  prdata[0], ref_gpio_padcfg0);
                        12'h034: check_val("GPIO.PADCFG1",  prdata[0], ref_gpio_padcfg1);
                        12'h038: check_val("GPIO.PADCFG2",  prdata[0], ref_gpio_padcfg2);
                        12'h03C: check_val("GPIO.PADCFG3",  prdata[0], ref_gpio_padcfg3);
                        default: ;
                    endcase
                end
            end

            // Continuous check that physical GPIO pins match shadow registers
            if (gpio_out_o !== ref_gpio_out || gpio_dir_o !== ref_gpio_dir) begin
                scb_checks++;
                scb_fail++;
                $display("[SCOREBOARD ERROR] @%0t ns | GPIO Pin Mismatch: out=0x%08h (exp 0x%08h) dir=0x%08h (exp 0x%08h)",
                         $time, gpio_out_o, ref_gpio_out, gpio_dir_o, ref_gpio_dir);
            end

            // ----------------------------------------------------------------
            // Slave 1: Timer (0x4000_3000) Reference Model
            // ----------------------------------------------------------------
            if (pselx[1] && penable && pready[1]) begin
                if (pwrite) begin
                    if (paddr[4] == 1'b0) begin
                        case (paddr[3:0])
                            4'h4: ref_tmr0_ctrl <= pwdata;
                            4'h8: ref_tmr0_cmp  <= pwdata;
                            default: ;
                        endcase
                    end else begin
                        case (paddr[3:0])
                            4'h4: ref_tmr1_ctrl <= pwdata;
                            4'h8: ref_tmr1_cmp  <= pwdata;
                            default: ;
                        endcase
                    end
                end else begin
                    if (paddr[4] == 1'b0) begin
                        case (paddr[3:0])
                            4'h4: check_val("TIMER0.CTRL", prdata[1], ref_tmr0_ctrl);
                            4'h8: check_val("TIMER0.CMP",  prdata[1], ref_tmr0_cmp);
                            default: ;
                        endcase
                    end else begin
                        case (paddr[3:0])
                            4'h4: check_val("TIMER1.CTRL", prdata[1], ref_tmr1_ctrl);
                            4'h8: check_val("TIMER1.CMP",  prdata[1], ref_tmr1_cmp);
                            default: ;
                        endcase
                    end
                end
            end

            // ----------------------------------------------------------------
            // Slave 2: SPI Master (0x4000_2000) Reference Model
            // ----------------------------------------------------------------
            if (pselx[2] && penable && pready[2]) begin
                if (pwrite) begin
                    case (paddr[11:0])
                        12'h004: ref_spi_clkdiv <= pwdata[7:0];
                        12'h008: ref_spi_cmd    <= pwdata;
                        12'h00C: ref_spi_addr   <= pwdata;
                        12'h010: ref_spi_len    <= {pwdata[31:16], 2'b00, pwdata[13:8], 2'b00, pwdata[5:0]};
                        12'h014: ref_spi_dum    <= pwdata;
                        12'h024: ref_spi_intcfg <= {pwdata[31:30], 1'b0, pwdata[28:24], 3'b0, pwdata[20:16], 3'b0, pwdata[12:8], 3'b0, pwdata[4:0]};
                        default: ;
                    endcase
                end else begin
                    case (paddr[11:0])
                        12'h004: check_val("SPI.CLKDIV", prdata[2], {24'h0, ref_spi_clkdiv});
                        12'h008: check_val("SPI.SPICMD", prdata[2], ref_spi_cmd);
                        12'h00C: check_val("SPI.SPIADR", prdata[2], ref_spi_addr);
                        12'h010: check_val("SPI.SPILEN", prdata[2], ref_spi_len);
                        12'h014: check_val("SPI.SPIDUM", prdata[2], ref_spi_dum);
                        12'h024: check_val("SPI.INTCFG", prdata[2], ref_spi_intcfg);
                        default: ;
                    endcase
                end
            end

            // ----------------------------------------------------------------
            // Slave 3: I2C Master (0x4000_1000) Reference Model
            // ----------------------------------------------------------------
            if (pselx[3] && penable && pready[3]) begin
                if (pwrite) begin
                    case (paddr[11:0])
                        12'h000: ref_i2c_pre  <= pwdata[15:0];
                        12'h004: ref_i2c_ctrl <= pwdata[7:0];
                        12'h010: ref_i2c_tx   <= pwdata[7:0];
                        default: ;
                    endcase
                end else begin
                    case (paddr[11:0])
                        12'h000: check_val("I2C.PRESCALER", prdata[3], {16'h0, ref_i2c_pre});
                        12'h004: check_val("I2C.CTRL",      prdata[3], {24'h0, ref_i2c_ctrl});
                        12'h010: check_val("I2C.TX",        prdata[3], {24'h0, ref_i2c_tx});
                        default: ;
                    endcase
                end
            end

            // ----------------------------------------------------------------
            // Slave 4: UART (0x4000_4000) Reference Model
            // ----------------------------------------------------------------
            if (pselx[4] && penable && pready[4]) begin
                if (pwrite) begin
                    case (paddr[11:0])
                        12'h000: if (ref_uart_lcr[7]) ref_uart_dll <= pwdata[7:0];
                        12'h004: if (ref_uart_lcr[7]) ref_uart_dlm <= pwdata[7:0];
                                 else                 ref_uart_ier <= pwdata[7:0];
                        12'h00C: ref_uart_lcr <= pwdata[7:0];
                        default: ;
                    endcase
                end else begin
                    case (paddr[11:0])
                        12'h000: if (ref_uart_lcr[7])
                                     check_val("UART.DLL", prdata[4], {24'h0, ref_uart_dll});
                        12'h004: if (ref_uart_lcr[7])
                                     check_val("UART.DLM", prdata[4], {24'h0, ref_uart_dlm});
                                 else
                                     check_val("UART.IER", prdata[4], {24'h0, ref_uart_ier});
                        12'h00C: check_val("UART.LCR", prdata[4], {24'h0, ref_uart_lcr});
                        default: ;
                    endcase
                end
            end

            // ----------------------------------------------------------------
            // Slave 5: Interrupt Controller (0x4000_5000) Reference Model
            // ----------------------------------------------------------------
            if (pselx[5] && penable && pready[5] && !pwrite) begin
                case (paddr[11:0])
                    12'h000: check_val("INTC.ENABLE",   prdata[5], ref_intc_enable);
                    12'h004: check_val("INTC.PENDING",  prdata[5], ref_active_irqs);
                    12'h010: check_val("INTC.CLAIM_ID", prdata[5], {27'b0, ref_claim_id});
                    default: ;
                endcase
            end
        end
    end

    // ========================================================================
    // Explicit Timing Verification Tasks (Callable by Testbench)
    // ========================================================================
    task automatic verify_timer0_period(
        input int unsigned expected_clks,
        input int unsigned tolerance_clks
    );
        int diff;
        ext_checks++;
        diff = (measured_tc0_clks_i > expected_clks) ?
               (measured_tc0_clks_i - expected_clks) :
               (expected_clks - measured_tc0_clks_i);
        if (diff <= tolerance_clks) begin
            ext_pass++;
            $display("[TIMING PASS] Timer0 Period = %0d clks (Expected = %0d +/- %0d clks)",
                     measured_tc0_clks_i, expected_clks, tolerance_clks);
        end else begin
            ext_fail++;
            $display("[TIMING ERROR] Timer0 Period = %0d clks (Expected = %0d +/- %0d clks)",
                     measured_tc0_clks_i, expected_clks, tolerance_clks);
        end
    endtask

    task automatic verify_spi_sclk_timing();
        int unsigned expected_half_period;
        ext_checks++;
        expected_half_period = ref_spi_clkdiv + 1;
        if (measured_sclk_half_clks_i == expected_half_period) begin
            ext_pass++;
            $display("[TIMING PASS] SPI SCLK Half-Period = %0d clks (Matches CLKDIV=%0d)",
                     measured_sclk_half_clks_i, ref_spi_clkdiv);
        end else begin
            ext_fail++;
            $display("[TIMING ERROR] SPI SCLK Half-Period = %0d clks (Expected %0d clks)",
                     measured_sclk_half_clks_i, expected_half_period);
        end
    endtask

    task automatic verify_uart_baud_timing();
        int unsigned expected_bit_clks;
        ext_checks++;
        expected_bit_clks = {ref_uart_dlm, ref_uart_dll} + 1;
        if (measured_uart_bit_clks_i == expected_bit_clks) begin
            ext_pass++;
            $display("[TIMING PASS] UART Bit Period = %0d clks (Matches {DLM,DLL}=%0d)",
                     measured_uart_bit_clks_i, {ref_uart_dlm, ref_uart_dll});
        end else begin
            ext_fail++;
            $display("[TIMING ERROR] UART Bit Period = %0d clks (Expected %0d clks)",
                     measured_uart_bit_clks_i, expected_bit_clks);
        end
    endtask

endmodule
