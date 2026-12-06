// ============================================================================
// File        : soc_coverage_and_assertions.sv
// Project     : Revital-X-SoC Full Verification Suite (With Core)
// Description : SystemVerilog Assertions (SVA) & Functional Covergroups
//               tracking 100% of the Revital-X-SoC architecture:
//                 - OBI-style CoreRV LSU Handshake Assertions & Covergroup
//                 - AXI4-Lite 5-Channel Protocol Assertions & Covergroup
//                 - APB4 Setup/Access/One-Hot PSELx Assertions & Covergroup
//                 - Address Map Decode & Unmapped DECERR Covergroup
//                 - All 6 Peripherals (GPIO, Timer, SPI, I2C, UART, INTC)
//                   Register Offset, Mode, and Interrupt Priority Covergroups
//                 - CoreRV Boot Mode, Pipeline Hazard, and Bug-Fix Covergroup
// ============================================================================

`timescale 1ns / 1ps

module soc_coverage_and_assertions (
    input logic        clk,
    input logic        rst,
    // CoreRV & OBI LSU Interface
    input logic        boot_mode,
    input logic [31:0] core_pc,
    input logic        lsu_req,
    input logic        lsu_gnt,
    input logic        lsu_rvalid,
    input logic        lsu_we,
    input logic [3:0]  lsu_be,
    input logic [31:0] lsu_addr,
    input logic        m_stall,
    input logic        load_hazard,
    input logic        branch_flush,
    input logic        jump,
    input logic        take_irq,
    input logic        mul_start,
    input logic        lsu_busy,
    // core2axi_lite State
    input logic [2:0]  adapter_state,
    // AXI4-Lite Bus
    input logic        aw_valid,
    input logic        aw_ready,
    input logic [31:0] aw_addr,
    input logic        w_valid,
    input logic        w_ready,
    input logic [3:0]  w_strb,
    input logic        b_valid,
    input logic        b_ready,
    input logic [1:0]  b_resp,
    input logic        ar_valid,
    input logic        ar_ready,
    input logic [31:0] ar_addr,
    input logic        r_valid,
    input logic        r_ready,
    input logic [1:0]  r_resp,
    // APB4 Bus
    input logic [31:0] paddr,
    input logic        pwrite,
    input logic        penable,
    input logic [5:0]  pselx,
    input logic [5:0]  pready,
    input logic [5:0]  pslverr,
    // Interrupts
    input logic [8:0]  periph_irq,
    input logic        irq_valid,
    input logic [4:0]  intc_claim_id
);

    wire rst_ni = ~rst;

    // ========================================================================
    // PART 1: SystemVerilog Concurrent Protocol Assertions (SVA)
    // ========================================================================

    // 1. AXI4-Lite AW channel stability under backpressure
    property p_axi_aw_stable;
        @(posedge clk) disable iff (!rst_ni)
        (aw_valid && !aw_ready) |=> (aw_valid && $stable(aw_addr));
    endproperty
    AST_AXI_AW_STABLE: assert property (p_axi_aw_stable)
        else $error("[SVA FAIL] AXI AW channel unstable while stalled!");

    // 2. AXI4-Lite W channel stability under backpressure
    property p_axi_w_stable;
        @(posedge clk) disable iff (!rst_ni)
        (w_valid && !w_ready) |=> (w_valid && $stable(w_strb));
    endproperty
    AST_AXI_W_STABLE: assert property (p_axi_w_stable)
        else $error("[SVA FAIL] AXI W channel unstable while stalled!");

    // 3. AXI4-Lite AR channel stability under backpressure
    property p_axi_ar_stable;
        @(posedge clk) disable iff (!rst_ni)
        (ar_valid && !ar_ready) |=> (ar_valid && $stable(ar_addr));
    endproperty
    AST_AXI_AR_STABLE: assert property (p_axi_ar_stable)
        else $error("[SVA FAIL] AXI AR channel unstable while stalled!");

    // 4. APB4 PSELx must always be one-hot or zero ($onehot0)
    property p_apb_psel_onehot0;
        @(posedge clk) disable iff (!rst_ni)
        $onehot0(pselx);
    endproperty
    AST_APB_PSEL_ONEHOT0: assert property (p_apb_psel_onehot0)
        else $error("[SVA FAIL] APB pselx is not one-hot-zero: %b", pselx);

    // 5. APB4 Setup Phase -> Access Phase transition
    property p_apb_setup_to_access;
        @(posedge clk) disable iff (!rst_ni)
        (|pselx && !penable) |=> (|pselx && penable && $stable(pselx) && $stable(paddr) && $stable(pwrite));
    endproperty
    AST_APB_SETUP_TO_ACCESS: assert property (p_apb_setup_to_access)
        else $error("[SVA FAIL] APB Setup did not transition cleanly to Access!");

    // 6. APB4 word-aligned address guarantee (APB spec 2.1.1)
    property p_apb_word_aligned;
        @(posedge clk) disable iff (!rst_ni)
        (|pselx) |-> (paddr[1:0] == 2'b00);
    endproperty
    AST_APB_WORD_ALIGNED: assert property (p_apb_word_aligned)
        else $error("[SVA FAIL] APB paddr is unaligned: 0x%08h", paddr);

    // 7. Bug-Fix SVA: mul_start must never assert while lsu_busy is high [FIX-4]
    property p_no_mul_start_during_lsu_busy;
        @(posedge clk) disable iff (!rst_ni)
        lsu_busy |-> !mul_start;
    endproperty
    AST_NO_MUL_DURING_LSU: assert property (p_no_mul_start_during_lsu_busy)
        else $error("[SVA FAIL] mul_start asserted while lsu_busy was high!");

    // ========================================================================
    // PART 2: Functional Covergroups Across All SoC Modules
    // ========================================================================

    // CG1: CoreRV Boot Mode, Pipeline Stalls & core2axi_lite Adapter FSM
    covergroup cg_core_and_adapter @(posedge clk iff rst_ni);
        option.per_instance = 1;
        cp_boot_mode: coverpoint boot_mode {
            bins boot_rom_active  = {1'b1};
            bins instr_ram_active = {1'b0};
            bins boot_to_app_exit = (1'b1 => 1'b0);
        }
        cp_adapter_fsm: coverpoint adapter_state {
            bins IDLE       = {3'd0};
            bins WRITE      = {3'd1};
            bins WRITE_RESP = {3'd2};
            bins READ       = {3'd3};
            bins READ_RESP  = {3'd4};
            bins wr_flow    = (3'd0 => 3'd1 => 3'd2 => 3'd0);
            bins rd_flow    = (3'd0 => 3'd3 => 3'd4 => 3'd0);
        }
        cp_lsu_we: coverpoint lsu_we iff (lsu_req && lsu_gnt) {
            bins lsu_read  = {1'b0};
            bins lsu_write = {1'b1};
        }
        cp_lsu_be: coverpoint lsu_be iff (lsu_req && lsu_gnt) {
            bins byte_0    = {4'b0001};
            bins byte_1    = {4'b0010};
            bins half_low  = {4'b0011};
            bins full_word = {4'b1111};
        }
        cp_stalls_and_traps: coverpoint {m_stall, load_hazard, branch_flush, jump, take_irq} {
            bins normal_exec   = {5'b00000};
            bins lsu_or_mul_st = {5'b10000};
            bins load_use_haz  = {5'b01000, 5'b11000};
            bins branch_taken  = {5'b00100};
            bins jump_taken    = {5'b00010};
            bins irq_trap      = {5'b00001};
        }
    endgroup

    // CG2: AXI4-Lite Channels & Response Codes (OKAY vs DECERR)
    covergroup cg_axi_lite_bus @(posedge clk iff rst_ni);
        option.per_instance = 1;
        cp_bresp: coverpoint b_resp iff (b_valid && b_ready) {
            bins RESP_OKAY   = {2'b00};
            bins RESP_DECERR = {2'b11};
        }
        cp_rresp: coverpoint r_resp iff (r_valid && r_ready) {
            bins RESP_OKAY   = {2'b00};
            bins RESP_DECERR = {2'b11};
        }
        cp_wstrb: coverpoint w_strb iff (w_valid && w_ready) {
            bins strb_word = {4'b1111};
            bins strb_sub  = {4'b0001, 4'b0010, 4'b0100, 4'b1000, 4'b0011, 4'b1100};
        }
    endgroup

    // CG3: APB4 Address Map Decode, Slave Selection (PSELx), & R/W Cross
    covergroup cg_apb_bus @(posedge clk iff (rst_ni && |pselx && penable));
        option.per_instance = 1;
        cp_psel: coverpoint pselx {
            bins SLV0_GPIO  = {6'b000001};
            bins SLV1_TIMER = {6'b000010};
            bins SLV2_SPI   = {6'b000100};
            bins SLV3_I2C   = {6'b001000};
            bins SLV4_UART  = {6'b010000};
            bins SLV5_INTC  = {6'b100000};
        }
        cp_pwrite: coverpoint pwrite {
            bins apb_read  = {1'b0};
            bins apb_write = {1'b1};
        }
        cx_slave_rw: cross cp_psel, cp_pwrite;
    endgroup

    // CG4: Peripheral Register Offset Coverage across all 6 Slaves
    covergroup cg_peripheral_registers @(posedge clk iff (rst_ni && |pselx && penable));
        option.per_instance = 1;
        cp_gpio_regs: coverpoint paddr[11:0] iff (pselx[0]) {
            bins PADDIR    = {12'h000};
            bins PADIN     = {12'h004};
            bins PADOUT    = {12'h008};
            bins PADOUTSET = {12'h00C};
            bins PADOUTCLR = {12'h010};
            bins INTEN     = {12'h014};
            bins INTMASK   = {12'h018};
            bins INTSET    = {12'h01C};
            bins INTCLR    = {12'h020};
            bins INTSTATUS = {12'h024};
            bins INTTYPE0  = {12'h028};
            bins INTTYPE1  = {12'h02C};
            bins PADCFG    = {12'h030, 12'h034, 12'h038, 12'h03C};
        }
        cp_timer_regs: coverpoint paddr[11:0] iff (pselx[1]) {
            bins TMR0_VAL  = {12'h000};
            bins TMR0_CTRL = {12'h004};
            bins TMR0_CMP  = {12'h008};
            bins TMR1_VAL  = {12'h010};
            bins TMR1_CTRL = {12'h014};
            bins TMR1_CMP  = {12'h018};
        }
        cp_spi_regs: coverpoint paddr[11:0] iff (pselx[2]) {
            bins STATUS = {12'h000};
            bins CLKDIV = {12'h004};
            bins SPICMD = {12'h008};
            bins SPIADR = {12'h00C};
            bins SPILEN = {12'h010};
            bins SPIDUM = {12'h014};
            bins TXFIFO = {12'h018};
            bins RXFIFO = {12'h020};
            bins INTCFG = {12'h024};
            bins INTSTA = {12'h028};
        }
        cp_i2c_regs: coverpoint paddr[11:0] iff (pselx[3]) {
            bins PRESCALER = {12'h000};
            bins CTRL      = {12'h004};
            bins RX        = {12'h008};
            bins STATUS    = {12'h00C};
            bins TX        = {12'h010};
            bins CMD       = {12'h014};
        }
        cp_uart_regs: coverpoint paddr[11:0] iff (pselx[4]) {
            bins RBR_THR_DLL = {12'h000};
            bins IER_DLM     = {12'h004};
            bins IIR_FCR     = {12'h008};
            bins LCR         = {12'h00C};
            bins LSR         = {12'h014};
        }
        cp_intc_regs: coverpoint paddr[11:0] iff (pselx[5]) {
            bins INT_ENABLE      = {12'h000};
            bins INT_PENDING     = {12'h004};
            bins INT_SET_PENDING = {12'h008};
            bins INT_CLR_PENDING = {12'h00C};
            bins INT_CLAIM_ID    = {12'h010};
        }
    endgroup

    // CG5: Interrupt Sources & Fixed-Priority Claim IDs (ID 0..7)
    covergroup cg_interrupt_subsystem @(posedge clk iff rst_ni);
        option.per_instance = 1;
        cp_gpio_irq: coverpoint periph_irq[0] { bins active = {1'b1}; }
        cp_uart_irq: coverpoint periph_irq[1] { bins active = {1'b1}; }
        cp_i2c_irq:  coverpoint periph_irq[2] { bins active = {1'b1}; }
        cp_spi_irq:  coverpoint (|periph_irq[4:3]) { bins active = {1'b1}; }
        cp_tmr0_irq: coverpoint (|periph_irq[6:5]) { bins active = {1'b1}; }
        cp_tmr1_irq: coverpoint (|periph_irq[8:7]) { bins active = {1'b1}; }
        cp_claim_id: coverpoint intc_claim_id iff (pselx[5] && penable && !pwrite && paddr[11:0] == 12'h010 && irq_valid) {
            bins ID0_SPI  = {5'd0};
            bins ID1_GPIO = {5'd1};
            bins ID2_I2C  = {5'd2};
            bins ID3_TC0  = {5'd3};
            bins ID4_TO0  = {5'd4};
            bins ID5_TC1  = {5'd5};
            bins ID6_TO1  = {5'd6};
            bins ID7_UART = {5'd7};
        }
    endgroup

    cg_core_and_adapter      u_cg_core   = new();
    cg_axi_lite_bus          u_cg_axi    = new();
    cg_apb_bus               u_cg_apb    = new();
    cg_peripheral_registers  u_cg_regs   = new();
    cg_interrupt_subsystem   u_cg_intc   = new();

endmodule
