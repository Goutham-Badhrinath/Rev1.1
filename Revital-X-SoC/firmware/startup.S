/* CoreRV bare-metal startup.  Linked at instruction address 0x00000400. */
.section .text.init
.globl _start
.type _start, @function
_start:
  la   sp, __stack_top
  la   gp, __global_pointer$

  /* Clear all C globals in data RAM; the inferred RAM has no reset clear. */
  la   t0, __bss_start
  la   t1, __bss_end
1:
  bgeu t0, t1, 2f
  sw   zero, 0(t0)
  addi t0, t0, 4
  j    1b
2:
  call main
3:
  j    3b

.globl core_irq_enable
.type core_irq_enable, @function
core_irq_enable:
  la    t0, core_trap_entry
  csrw  mtvec, t0
  li    t0, 0x800             /* machine external interrupt enable */
  csrw  mie, t0
  csrr  t0, mstatus
  ori   t0, t0, 0x8           /* global machine interrupt enable */
  csrw  mstatus, t0
  ret
