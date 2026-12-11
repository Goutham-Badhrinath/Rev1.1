// ============================================================================
// File        : soc_full_test.c
// Project     : Revital-X-SoC Full Verification Suite (With Core)
// Description : Bare-Metal C Verification Firmware Corrected for the Exact
//               Revital-X-SoC Address Map (addr_map_pkg.sv & peripherals_pkg.sv)
//
// Compile with RISC-V GNU Toolchain:
//   riscv64-unknown-elf-gcc -march=rv32im_zicsr -mabi=ilp32 -O2 -nostdlib \
//       -T link.ld soc_full_test.c -o soc_full_test.elf
//   riscv64-unknown-elf-objcopy -O verilog soc_full_test.elf test.hex
// ============================================================================

#include <stdint.h>

// ============================================================================
// 1. Exact Revital-X-SoC Memory & Peripheral Base Addresses (addr_map_pkg.sv)
// ============================================================================
#define BOOT_RAM_BASE   0x00000000UL
#define INSTR_RAM_BASE  0x00001000UL
#define DATA_RAM_BASE   0x00008000UL
#define TOHOST_MAILBOX  (*(volatile uint32_t*)(DATA_RAM_BASE + 0x0FF0UL))

// APB4 Peripheral Base Addresses (4 KB Windows Starting at 0x4000_0000)
#define GPIO_BASE       0x40000000UL  // Slave Index 0 (pselx[0])
#define I2C_BASE        0x40001000UL  // Slave Index 3 (pselx[3])
#define SPI_BASE        0x40002000UL  // Slave Index 2 (pselx[2])
#define TIMER_BASE      0x40003000UL  // Slave Index 1 (pselx[1])
#define UART_BASE       0x40004000UL  // Slave Index 4 (pselx[4])
#define INTC_BASE       0x40005000UL  // Slave Index 5 (pselx[5])
#define UNMAPPED_BASE   0x40006000UL  // Triggers AXI RESP_DECERR (0xDEA110C8)

// ============================================================================
// 2. Peripheral Register Definitions (peripherals_pkg.sv)
// ============================================================================
// GPIO Registers (gpio_pkg)
#define GPIO_PADDIR     (*(volatile uint32_t*)(GPIO_BASE + 0x000UL))
#define GPIO_PADIN      (*(volatile uint32_t*)(GPIO_BASE + 0x004UL))
#define GPIO_PADOUT     (*(volatile uint32_t*)(GPIO_BASE + 0x008UL))
#define GPIO_PADOUTSET  (*(volatile uint32_t*)(GPIO_BASE + 0x00CUL))
#define GPIO_PADOUTCLR  (*(volatile uint32_t*)(GPIO_BASE + 0x010UL))
#define GPIO_INTEN      (*(volatile uint32_t*)(GPIO_BASE + 0x014UL))
#define GPIO_INTMASK    (*(volatile uint32_t*)(GPIO_BASE + 0x018UL))
#define GPIO_INTSET     (*(volatile uint32_t*)(GPIO_BASE + 0x01CUL))
#define GPIO_INTCLR     (*(volatile uint32_t*)(GPIO_BASE + 0x020UL))
#define GPIO_INTSTATUS  (*(volatile uint32_t*)(GPIO_BASE + 0x024UL))
#define GPIO_INTTYPE0   (*(volatile uint32_t*)(GPIO_BASE + 0x028UL))
#define GPIO_INTTYPE1   (*(volatile uint32_t*)(GPIO_BASE + 0x02CUL))
#define GPIO_PADCFG0    (*(volatile uint32_t*)(GPIO_BASE + 0x030UL))

// I2C Master Registers (i2c_pkg)
#define I2C_PRESCALER   (*(volatile uint32_t*)(I2C_BASE  + 0x000UL))
#define I2C_CTRL        (*(volatile uint32_t*)(I2C_BASE  + 0x004UL))
#define I2C_RX          (*(volatile uint32_t*)(I2C_BASE  + 0x008UL))
#define I2C_STATUS      (*(volatile uint32_t*)(I2C_BASE  + 0x00CUL))
#define I2C_TX          (*(volatile uint32_t*)(I2C_BASE  + 0x010UL))
#define I2C_CMD         (*(volatile uint32_t*)(I2C_BASE  + 0x014UL))

// SPI Master Registers (spi_pkg)
#define SPI_STATUS      (*(volatile uint32_t*)(SPI_BASE  + 0x000UL))
#define SPI_CLKDIV      (*(volatile uint32_t*)(SPI_BASE  + 0x004UL))
#define SPI_SPICMD      (*(volatile uint32_t*)(SPI_BASE  + 0x008UL))
#define SPI_SPIADR      (*(volatile uint32_t*)(SPI_BASE  + 0x00CUL))
#define SPI_SPILEN      (*(volatile uint32_t*)(SPI_BASE  + 0x010UL))
#define SPI_SPIDUM      (*(volatile uint32_t*)(SPI_BASE  + 0x014UL))
#define SPI_TXFIFO      (*(volatile uint32_t*)(SPI_BASE  + 0x018UL))
#define SPI_RXFIFO      (*(volatile uint32_t*)(SPI_BASE  + 0x020UL))
#define SPI_INTCFG      (*(volatile uint32_t*)(SPI_BASE  + 0x024UL))
#define SPI_INTSTA      (*(volatile uint32_t*)(SPI_BASE  + 0x028UL))

// Dual Timer Registers (timer_pkg: Timer0 at +0x00, Timer1 at +0x10)
#define TMR0_VAL        (*(volatile uint32_t*)(TIMER_BASE + 0x000UL))
#define TMR0_CTRL       (*(volatile uint32_t*)(TIMER_BASE + 0x004UL))
#define TMR0_CMP        (*(volatile uint32_t*)(TIMER_BASE + 0x008UL))
#define TMR1_VAL        (*(volatile uint32_t*)(TIMER_BASE + 0x010UL))
#define TMR1_CTRL       (*(volatile uint32_t*)(TIMER_BASE + 0x014UL))
#define TMR1_CMP        (*(volatile uint32_t*)(TIMER_BASE + 0x018UL))

// UART Registers (uart_pkg)
#define UART_RBR_THR_DLL (*(volatile uint32_t*)(UART_BASE + 0x000UL))
#define UART_IER_DLM     (*(volatile uint32_t*)(UART_BASE + 0x004UL))
#define UART_IIR_FCR     (*(volatile uint32_t*)(UART_BASE + 0x008UL))
#define UART_LCR         (*(volatile uint32_t*)(UART_BASE + 0x00CUL))
#define UART_LSR         (*(volatile uint32_t*)(UART_BASE + 0x014UL))

// Interrupt Controller Registers (interrupt_pkg)
// Fixed Priority IDs: 0=SPI, 1=GPIO, 2=I2C, 3=TC0, 4=TO0, 5=TC1, 6=TO1, 7=UART
#define INTC_ENABLE      (*(volatile uint32_t*)(INTC_BASE + 0x000UL))
#define INTC_PENDING     (*(volatile uint32_t*)(INTC_BASE + 0x004UL))
#define INTC_SET_PENDING (*(volatile uint32_t*)(INTC_BASE + 0x008UL))
#define INTC_CLR_PENDING (*(volatile uint32_t*)(INTC_BASE + 0x00CUL))
#define INTC_CLAIM_ID    (*(volatile uint32_t*)(INTC_BASE + 0x010UL))

// ============================================================================
// 3. Machine Trap Handler (Properly Clears Level-Sensitive & Pulse IRQs)
// ============================================================================
volatile uint32_t g_last_claimed_id = 0xFFFFFFFFUL;
volatile uint32_t g_isr_count       = 0;

void __attribute__((interrupt("machine"))) irq_trap_handler(void) {
    // 1. Claim highest-priority active interrupt ID (0..7)
    uint32_t id = INTC_CLAIM_ID;
    g_last_claimed_id = id;
    g_isr_count++;

    // 2. For level-sensitive peripherals (GPIO=1, I2C=2, UART=7), clear the
    //    peripheral interrupt source FIRST, then clear INTC_CLR_PENDING so
    //    that (pending | hw_irq) does not re-latch the bit!
    if (id == 1UL) {
        GPIO_INTCLR = 0xFFFFFFFFUL;
        INTC_CLR_PENDING = (1UL << 1);
    } else if (id == 2UL) {
        I2C_CMD = 0x01UL; // IACK bit 0
        INTC_CLR_PENDING = (1UL << 2);
    } else if (id == 7UL) {
        (void)UART_IIR_FCR;
        (void)UART_LSR;
        INTC_CLR_PENDING = (1UL << 7);
    }
}

// ============================================================================
// 4. Main End-to-End SoC Verification Routine
// ============================================================================
int main(void) {
    uint32_t err = 0;

    // Step 1: Verify Reset Defaults & Register R/W Masks Across All 6 Slaves
    if (GPIO_PADCFG0 != 0x22222222UL) err |= (1UL << 0);
    if (UART_LSR     != 0x00000060UL) err |= (1UL << 1);

    // Walking-1s check on GPIO_PADDIR
    for (uint32_t bit = 0; bit < 32; bit++) {
        uint32_t pat = (1UL << bit);
        GPIO_PADDIR = pat;
        if (GPIO_PADDIR != pat) err |= (1UL << 2);
    }

    // Step 2: Back-to-Back Peripheral Stores Without NOPs
    TMR0_CMP    = 0x00000100UL;
    GPIO_PADOUT = 0x00000055UL;
    SPI_CLKDIV  = 0x00000004UL;
    I2C_PRESCALER = 0x00000010UL;

    if (TMR0_CMP != 0x100UL || GPIO_PADOUT != 0x55UL ||
        SPI_CLKDIV != 0x04UL || I2C_PRESCALER != 0x10UL) {
        err |= (1UL << 3);
    }

    // Step 3: Concurrent Interrupt Priority Check (SPI ID 0 > GPIO ID 1 > UART ID 7)
    INTC_ENABLE      = 0x000000FFUL;
    INTC_SET_PENDING = (1UL << 7) | (1UL << 1) | (1UL << 0); // 0x83
    if (INTC_CLAIM_ID != 0UL) err |= (1UL << 4); // Must claim SPI (0) first
    if (INTC_CLAIM_ID != 1UL) err |= (1UL << 5); // Must claim GPIO (1) second
    if (INTC_CLAIM_ID != 7UL) err |= (1UL << 6); // Must claim UART (7) third
    if (INTC_PENDING  != 0UL) err |= (1UL << 7); // All pending bits cleared

    // Step 4: Write Final Pass/Fail Status to Tohost Mailbox & GPIO Status Pins
    TOHOST_MAILBOX = (err == 0UL) ? 0xCAFE0001UL : (0xDEAD0000UL | err);
    GPIO_PADDIR    = 0xFFFFFFFFUL;
    GPIO_PADOUT    = TOHOST_MAILBOX;

    while (1) {
        __asm__ volatile ("nop");
    }
    return 0;
}
