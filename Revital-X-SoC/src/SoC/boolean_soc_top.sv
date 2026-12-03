// FPGA wrapper for the RealDigital Boolean (XC7S50) board.
//
// I2C uses the dedicated IOBUF primitives because the APB I2C peripheral
// provides separate pad input, output, and active-low output-enable signals.
// Pmod A is constrained in XDC/boolean.xdc as: 1=SCL, 2=SDA, 3=MAX30102 INT#.
module boolean_soc_top (
  input  logic        clk,
  input  logic        rst_btn_i,

  input  logic [15:0] gpio_sw_i,
  output logic [15:0] gpio_led_o,

  inout  wire         i2c_scl,
  inout  wire         i2c_sda,
  input  logic        max30102_int_n_i
);

  logic [31:0] gpio_in;
  logic [31:0] gpio_out;
  logic [31:0] gpio_dir;
  logic [31:0] gpio_in_sync;
  logic [7:0]  periph_irq;

  // clk_wiz_0 is a Vivado Clocking Wizard IP configured for 100 MHz in and
  // 50 MHz out. Keep the SoC in reset until its generated clock is stable.
  logic soc_clk;
  logic clk_locked;
  logic soc_rst;

  logic scl_pad_i;
  logic scl_pad_o;
  logic scl_padoen_o;
  logic sda_pad_i;
  logic sda_pad_o;
  logic sda_padoen_o;

  assign gpio_in       = {16'b0, gpio_sw_i};
  assign gpio_led_o    = gpio_out[15:0];
  assign soc_rst       = rst_btn_i | ~clk_locked;

  clk_wiz_0 clock_wiz_i (
    .clk_in1 (clk),
    .reset   (rst_btn_i),
    .clk_out1(soc_clk),
    .locked  (clk_locked)
  );

  // In the OpenCores I2C block, *_padoen_o is active-low: 0 drives the
  // output low and 1 releases the line.  IOBUF.T has that same polarity.
  IOBUF i2c_scl_iobuf (
    .I (scl_pad_o),
    .O (scl_pad_i),
    .T (scl_padoen_o),
    .IO(i2c_scl)
  );

  IOBUF i2c_sda_iobuf (
    .I (sda_pad_o),
    .O (sda_pad_i),
    .T (sda_padoen_o),
    .IO(i2c_sda)
  );

  soc_top_axi_lite_apb soc_i (
    .clk                (soc_clk),
    .rst                (soc_rst),
    .gpio_in_i          (gpio_in),
    .gpio_out_o         (gpio_out),
    .gpio_dir_o         (gpio_dir),
    .gpio_in_sync_o     (gpio_in_sync),
    .spi_flash_clk_o    (),
    .spi_flash_csn_o    (),
    .spi_flash_mode_o   (),
    .spi_flash_sdo_o    (),
    .spi_flash_sdi_i    (4'b0),
    .scl_pad_i          (scl_pad_i),
    .scl_pad_o          (scl_pad_o),
    .scl_padoen_o       (scl_padoen_o),
    .sda_pad_i          (sda_pad_i),
    .sda_pad_o          (sda_pad_o),
    .sda_padoen_o       (sda_padoen_o),
    .max30102_int_n_i   (max30102_int_n_i),
    .periph_irq_o       (periph_irq)
  );

endmodule
