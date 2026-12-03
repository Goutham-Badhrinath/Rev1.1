OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY {
  INSTR (rx)  : ORIGIN = 0x00000400, LENGTH = 0x00000c00
  DATA  (rwx) : ORIGIN = 0x00001000, LENGTH = 0x00001000
}

SECTIONS {
  .text : {
    *(.text.init)
    *(.text.trap)
    *(.text*)
    *(.rodata*)
  } > INSTR

  .data : {
    *(.data*)
  } > DATA AT > INSTR

  .bss (NOLOAD) : {
    __bss_start = .;
    *(.bss*)
    *(COMMON)
    __bss_end = .;
  } > DATA

  __global_pointer$ = ORIGIN(DATA) + 0x800;
  __stack_top = ORIGIN(DATA) + LENGTH(DATA);
}
