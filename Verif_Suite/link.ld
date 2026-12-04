ENTRY(_start)
MEMORY {
    BOOT_RAM (rx)  : ORIGIN = 0x00000000, LENGTH = 0x00000100
    IMEM     (rx)  : ORIGIN = 0x00000100, LENGTH = 0x00000100
    DMEM     (rw)  : ORIGIN = 0x00000200, LENGTH = 0x00000800
}
SECTIONS {
    .text : {
        *(.text.init)
        *(.text*)
        *(.rodata*)
    } > BOOT_RAM
    .data : {
        *(.data*)
        *(.bss*)
    } > DMEM
}
