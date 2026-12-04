.section .text.init
.global _start
_start:
    li   sp, 0x00000A00
    call main
1:  j    1b
