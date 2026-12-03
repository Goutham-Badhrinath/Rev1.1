/*
 * MAX30102 firmware reference for CoreRV.
 *
 * This is deliberately C-like reference code, not the final FPGA image.
 * Convert it to RV32 assembly/hex after preserving the marked x1..x5 block.
 * The CoreRV trap mechanism does not save GPRs automatically.
 */

typedef unsigned char  u8;
typedef unsigned int   u32;

#define MMIO32(a) (*(volatile u32 *)(a))

#define I2C_BASE       0x40001000u
#define I2C_PRE         MMIO32(I2C_BASE + 0x00)
#define I2C_CTRL        MMIO32(I2C_BASE + 0x04)
#define I2C_RX          MMIO32(I2C_BASE + 0x08)
#define I2C_STATUS      MMIO32(I2C_BASE + 0x0c)
#define I2C_TX          MMIO32(I2C_BASE + 0x10)
#define I2C_CMD         MMIO32(I2C_BASE + 0x14)

#define INTC_BASE       0x40004000u
#define INTC_ENABLE     MMIO32(INTC_BASE + 0x00)
#define INTC_CLAIM      MMIO32(INTC_BASE + 0x10)

#define MAX30102_W      0xaeu /* 7-bit address 0x57, write */
#define MAX30102_R      0xafu /* 7-bit address 0x57, read  */

#define I2C_CMD_STA_WR  0x90u
#define I2C_CMD_WR       0x10u
#define I2C_CMD_RD_ACK   0x20u
#define I2C_CMD_RD_NACK_STOP 0x68u
#define I2C_CMD_IACK     0x01u

/* APB interrupt sources in apb_interrupt. */
#define IRQ_I2C_DONE     0u
#define IRQ_MAX30102_INT 1u

/* MAX30102 registers and selected 100 samples/s SpO2 configuration. */
#define MAX_INT_STATUS1  0x00u
#define MAX_INT_STATUS2  0x01u
#define MAX_INT_ENABLE1  0x02u
#define MAX_INT_ENABLE2  0x03u
#define MAX_FIFO_WR_PTR  0x04u
#define MAX_OVF_COUNTER  0x05u
#define MAX_FIFO_RD_PTR  0x06u
#define MAX_FIFO_DATA    0x07u
#define MAX_FIFO_CONFIG  0x08u
#define MAX_MODE_CONFIG  0x09u
#define MAX_SPO2_CONFIG  0x0au
#define MAX_LED1_PA      0x0cu
#define MAX_LED2_PA      0x0du

enum transfer_state {
  ST_IDLE,
  ST_STATUS_ADDR_W, ST_STATUS_REG, ST_STATUS_ADDR_R,
  ST_STATUS_1, ST_STATUS_2,
  ST_FIFO_ADDR_W, ST_FIFO_REG, ST_FIFO_ADDR_R,
  ST_FIFO_B0, ST_FIFO_B1, ST_FIFO_B2, ST_FIFO_B3, ST_FIFO_B4, ST_FIFO_B5,
  ST_ERROR
};

static volatile enum transfer_state state = ST_IDLE;
static volatile u8 sample_byte[6];
static volatile u8 status1;
/* Consumed by trap.S after it restores the x8..x12 hardware FIFO. */
volatile u32 max30102_new_ir_sample;
volatile u32 max30102_fifo_push;

extern void core_irq_enable(void);

static void i2c_wait_done(void) {
  /*
   * TIP is initially low immediately after the command write, so polling it
   * alone can return before the byte controller has accepted the command.
   * IRQ_FLAG (status bit 0) is asserted only when that command completes.
   */
  while ((I2C_STATUS & 0x01u) == 0u) { }
  I2C_CMD = I2C_CMD_IACK;
  while (I2C_STATUS & 0x01u) { }
}

static void i2c_write_reg(u8 reg, u8 value) {
  I2C_TX = MAX30102_W; I2C_CMD = I2C_CMD_STA_WR; i2c_wait_done();
  I2C_TX = reg;        I2C_CMD = I2C_CMD_WR;     i2c_wait_done();
  I2C_TX = value;      I2C_CMD = 0x50u;          i2c_wait_done(); /* WR + STOP */
}

/* Boot-time configuration.  50 MHz / (5 * (24 + 1)) = 400 kHz SCL. */
void max30102_init(void) {
  I2C_PRE  = 24u;
  I2C_CTRL = 0x80u; /* core enabled; keep I2C completion IRQ disabled */

  i2c_write_reg(MAX_FIFO_WR_PTR, 0x00u);
  i2c_write_reg(MAX_OVF_COUNTER, 0x00u);
  i2c_write_reg(MAX_FIFO_RD_PTR, 0x00u);
  i2c_write_reg(MAX_FIFO_CONFIG, 0x10u); /* rollover, no averaging */
  i2c_write_reg(MAX_SPO2_CONFIG, 0x27u); /* 4096nA, 100sps, 411us */
  i2c_write_reg(MAX_LED1_PA,     0x24u);
  i2c_write_reg(MAX_LED2_PA,     0x24u);
  i2c_write_reg(MAX_INT_ENABLE1, 0x40u); /* PPG_RDY */
  i2c_write_reg(MAX_INT_ENABLE2, 0x00u);
  i2c_write_reg(MAX_MODE_CONFIG, 0x03u); /* SpO2 mode */

  INTC_ENABLE = (1u << IRQ_I2C_DONE) | (1u << IRQ_MAX30102_INT);
  I2C_CTRL = 0xc0u; /* core + command-complete IRQ */
}

static void issue_status_read(void) {
  state = ST_STATUS_ADDR_W;
  I2C_TX = MAX30102_W;
  I2C_CMD = I2C_CMD_STA_WR;
}

static void issue_fifo_read(void) {
  state = ST_FIFO_ADDR_W;
  I2C_TX = MAX30102_W;
  I2C_CMD = I2C_CMD_STA_WR;
}

/*
 * Called after the assembly trap entry saves temporary registers.  The APB
 * claim tells which level source asserted the one CPU external IRQ line.
 */
void max30102_irq_body(void) {
  u32 claim = INTC_CLAIM;

  if (claim == IRQ_MAX30102_INT) {
    /* The sensor's active-low INT remains asserted until STATUS1/2 are read. */
    if (state == ST_IDLE) issue_status_read();
    return;
  }

  if (claim != IRQ_I2C_DONE || state == ST_IDLE) return;

  /* Clear apb_i2c's IRQ flag before the next command is issued. */
  I2C_CMD = I2C_CMD_IACK;
  if (I2C_STATUS & 0xa0u) { state = ST_ERROR; return; } /* NACK or arbitration loss */

  switch (state) {
    case ST_STATUS_ADDR_W: state = ST_STATUS_REG;    I2C_TX = MAX_INT_STATUS1; I2C_CMD = I2C_CMD_WR; break;
    case ST_STATUS_REG:    state = ST_STATUS_ADDR_R; I2C_TX = MAX30102_R;      I2C_CMD = I2C_CMD_STA_WR; break;
    case ST_STATUS_ADDR_R: state = ST_STATUS_1;      I2C_CMD = I2C_CMD_RD_ACK; break;
    case ST_STATUS_1:      status1 = (u8)I2C_RX; state = ST_STATUS_2; I2C_CMD = I2C_CMD_RD_NACK_STOP; break;
    case ST_STATUS_2:
      (void)I2C_RX; /* reading both status registers releases MAX30102 INT */
      if (status1 & 0x40u) issue_fifo_read(); else state = ST_IDLE;
      break;

    case ST_FIFO_ADDR_W: state = ST_FIFO_REG;    I2C_TX = MAX_FIFO_DATA; I2C_CMD = I2C_CMD_WR; break;
    case ST_FIFO_REG:    state = ST_FIFO_ADDR_R; I2C_TX = MAX30102_R;    I2C_CMD = I2C_CMD_STA_WR; break;
    case ST_FIFO_ADDR_R: state = ST_FIFO_B0; I2C_CMD = I2C_CMD_RD_ACK; break;
    case ST_FIFO_B0: sample_byte[0] = (u8)I2C_RX; state = ST_FIFO_B1; I2C_CMD = I2C_CMD_RD_ACK; break;
    case ST_FIFO_B1: sample_byte[1] = (u8)I2C_RX; state = ST_FIFO_B2; I2C_CMD = I2C_CMD_RD_ACK; break;
    case ST_FIFO_B2: sample_byte[2] = (u8)I2C_RX; state = ST_FIFO_B3; I2C_CMD = I2C_CMD_RD_ACK; break;
    case ST_FIFO_B3: sample_byte[3] = (u8)I2C_RX; state = ST_FIFO_B4; I2C_CMD = I2C_CMD_RD_ACK; break;
    case ST_FIFO_B4: sample_byte[4] = (u8)I2C_RX; state = ST_FIFO_B5; I2C_CMD = I2C_CMD_RD_NACK_STOP; break;
    case ST_FIFO_B5:
      sample_byte[5] = (u8)I2C_RX;
      max30102_new_ir_sample = ((u32)(sample_byte[3] & 3u) << 16) |
                                 ((u32) sample_byte[4] << 8) |
                                 ((u32) sample_byte[5]);
      max30102_fifo_push = 1u;
      state = ST_IDLE;
      break;
    default: state = ST_ERROR; break;
  }
}

void main(void) {
  max30102_init();
  core_irq_enable();
  /* CoreRV currently implements MRET but not the optional RISC-V WFI opcode. */
  for (;;) { __asm__ volatile ("nop"); }
}
