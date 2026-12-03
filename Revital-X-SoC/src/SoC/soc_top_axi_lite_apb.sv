module soc_top_axi_lite_apb
  import addr_map_pkg::*;
(
  input  logic clk,
  input  logic rst,

  input  logic [31:0] gpio_in_i,
  output logic [31:0] gpio_out_o,
  output logic [31:0] gpio_dir_o,
  output logic [31:0] gpio_in_sync_o,

  output logic       spi_flash_clk_o,
  output logic       spi_flash_csn_o,
  output logic [1:0] spi_flash_mode_o,
  output logic       spi_flash_sdo_o,
  input  logic       spi_flash_sdi_i,
  

  input  logic scl_pad_i,
  output logic scl_pad_o,
  output logic scl_padoen_o,
  input  logic sda_pad_i,
  output logic sda_pad_o,
  output logic sda_padoen_o,

  input  logic uart_rx_i,
  output logic uart_tx_o,

  output logic [8:0] periph_irq_o
);
//our peripherals does not support byte enables, so we can just tie this to all 1s
  assign pstrb_o = 4'b1111;
  AXI_LITE #(
    .AXI_ADDR_WIDTH(32),
    .AXI_DATA_WIDTH(32))
  core_lite_bus();

  corerv_axi_lite_top corerv_i (
    .clk(clk),
    .rst(rst),
    .irq_valid_i(irq_valid),
    .irq_ack_o(),
    .irq_id_o(),
    .core_axi_lite_master(core_lite_bus)
  );

  addr_rule_t [5:0] addr_map;
  assign addr_map[0] = GPIO_RULE;
  assign addr_map[1] = TIMER_RULE;
  assign addr_map[2] = SPI_RULE;
  assign addr_map[3] = I2C_RULE;
  assign addr_map[4] = UART_RULE;
  assign addr_map[5] = INTC_RULE;

  logic [31:0] paddr, pwdata;
  logic [2:0]  pprot;
  logic [5:0]  pselx, pready, pslverr;
  logic [5:0][31:0] prdata;
  logic penable, pwrite;
  logic [3:0] pstrb;

  axi_lite_to_apb_intf #(
    .NoApbSlaves(6),
    .NoRules(6),
    .AddrWidth(32),
    .DataWidth(32),
    .PipelineRequest (1'b1),
    .PipelineResponse(1'b1),
    .rule_t(addr_rule_t)
  )
  i_axi_lite_to_apb (
    .clk_i(clk),
    .rst_ni(~rst),
    .slv(core_lite_bus),
    .paddr_o(paddr),
    .pprot_o(pprot),
    .pselx_o(pselx),
    .penable_o(penable),
    .pwrite_o(pwrite),
    .pwdata_o(pwdata),
    .pstrb_o(pstrb),
    .pready_i(pready),
    .prdata_i(prdata),
    .pslverr_i(pslverr),
    .addr_map_i(addr_map)
  );

  logic gpio_irq, i2c_irq, uart_irq;
  logic [3:0] timer_irq;
  logic [1:0] spi_events;
  assign periph_irq_o = {timer_irq, spi_events, i2c_irq, uart_irq, gpio_irq};

  apb_gpio i_gpio (
    .HCLK(clk),
    .HRESETn(~rst),
    .PADDR(paddr[11:0]),
    .PWDATA(pwdata),
    .PWRITE(pwrite),
    .PSEL(pselx[0]),
    .PENABLE(penable),
    .PRDATA(prdata[0]),
    .PREADY(pready[0]),
    .PSLVERR(pslverr[0]),
    .gpio_in(gpio_in_i),
    .gpio_in_sync(gpio_in_sync_o),   // now exported instead of left open
    .gpio_out(gpio_out_o),
    .gpio_dir(gpio_dir_o),
    .gpio_padcfg(),
    .interrupt(gpio_irq)
  );

  apb_timer i_timer (
    .HCLK(clk),
    .HRESETn(~rst),
    .PADDR(paddr[11:0]),
    .PWDATA(pwdata),
    .PWRITE(pwrite),
    .PSEL(pselx[1]),
    .PENABLE(penable),
    .PRDATA(prdata[1]),
    .PREADY(pready[1]),
    .PSLVERR(pslverr[1]),
    .irq_o(timer_irq)
  );

  apb_spi_master i_spi (
    .HCLK       (clk),
    .HRESETn    (~rst),

    // APB interface
    .PADDR      (paddr[11:0]),
    .PWDATA     (pwdata),
    .PWRITE     (pwrite),
    .PSEL       (pselx[2]),
    .PENABLE    (penable),
    .PRDATA     (prdata[2]),
    .PREADY     (pready[2]),
    .PSLVERR    (pslverr[2]),

    // SPI interrupt/events
    .events_o   (spi_events),

    // SPI clock and mode
    .spi_clk    (spi_flash_clk_o),
    .spi_mode   (spi_flash_mode_o),

    // Single-bit chip select and data output
    .spi_csn0   (spi_flash_csn_o),
    .spi_sdo0   (spi_flash_sdo_o),

    // Single-bit data input
    .spi_sdi0   (spi_flash_sdi_i),

    // Unused chip-select outputs
    .spi_csn1   (),
    .spi_csn2   (),
    .spi_csn3   (),

    // Unused data outputs
    .spi_sdo1   (),
    .spi_sdo2   (),
    .spi_sdo3   (),

    // Unused quad data inputs: prevent floating inputs
    .spi_sdi1   (1'b0),
    .spi_sdi2   (1'b0),
    .spi_sdi3   (1'b0)
  );


  apb_i2c i_i2c (
    .HCLK(clk),
    .HRESETn(~rst),
    .PADDR(paddr[11:0]),
    .PWDATA(pwdata),
    .PWRITE(pwrite),
    .PSEL(pselx[3]),
    .PENABLE(penable),
    .PRDATA(prdata[3]),
    .PREADY(pready[3]),
    .PSLVERR(pslverr[3]),
    .interrupt_o(i2c_irq),
    .scl_pad_i(scl_pad_i),
    .scl_pad_o(scl_pad_o),
    .scl_padoen_o(scl_padoen_o),
    .sda_pad_i(sda_pad_i),
    .sda_pad_o(sda_pad_o),
    .sda_padoen_o(sda_padoen_o)
  );

  apb_uart_sv i_uart (
    .CLK(clk),
    .RSTN(~rst),
    .PADDR(paddr[11:0]),
    .PWDATA(pwdata),
    .PWRITE(pwrite),
    .PSEL(pselx[4]),
    .PENABLE(penable),
    .PRDATA(prdata[4]),
    .PREADY(pready[4]),
    .PSLVERR(pslverr[4]),
    .rx_i(uart_rx_i),
    .tx_o(uart_tx_o),
    .event_o(uart_irq)
  );

  logic irq_valid;
  logic spi_irq;

  assign spi_irq = |spi_events;

  apb_interrupt i_interrupt (
      .HCLK     (clk),
      .HRESETn  (~rst),
      .PADDR    (paddr[11:0]),
      .PWDATA   (pwdata),
      .PWRITE   (pwrite),
      .PSEL     (pselx[5]),
      .PENABLE  (penable),
      .PRDATA   (prdata[5]),
      .PREADY   (pready[5]),
      .PSLVERR  (pslverr[5]),

    .i2c    (i2c_irq),
    // .i2c1     (1'b0),          // second I2C is not present yet
    .spi      (spi_irq),
    .tc0(timer_irq[1]),
    .to0(timer_irq[0]),
    .tc1(timer_irq[3]),
    .to1(timer_irq[2]),
    .uart     (uart_irq),      // UART now integrated
    .gpio     (gpio_irq),

    .irq_valid(irq_valid)
);


endmodule
