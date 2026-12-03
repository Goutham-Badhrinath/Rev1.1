/*
 * CoreRV does not automatically save GPRs.  Main stays in a nop loop after
 * initialization, so only the five persistent sample registers need saving.
 * GCC may freely use x8..x12 while max30102_irq_body executes.
 */
.section .text.trap
.globl core_trap_entry
.type core_trap_entry, @function
.extern max30102_irq_body
.extern max30102_fifo_push
.extern max30102_new_ir_sample

core_trap_entry:
  la   t0, fifo_save
  sw   x8,  0(t0)
  sw   x9,  4(t0)
  sw   x10, 8(t0)
  sw   x11, 12(t0)
  sw   x12, 16(t0)

  call max30102_irq_body

  la   t0, fifo_save
  lw   x8,  0(t0)
  lw   x9,  4(t0)
  lw   x10, 8(t0)
  lw   x11, 12(t0)
  lw   x12, 16(t0)

  la   t0, max30102_fifo_push
  lw   t1, 0(t0)
  beqz t1, 1f
  la   t0, max30102_new_ir_sample
  lw   t1, 0(t0)
  mv   x8, x9
  mv   x9, x10
  mv   x10, x11
  mv   x11, x12
  mv   x12, t1
  la   t0, max30102_fifo_push
  sw   zero, 0(t0)
1:
  mret

.section .bss
.align 2
fifo_save:
  .space 20
