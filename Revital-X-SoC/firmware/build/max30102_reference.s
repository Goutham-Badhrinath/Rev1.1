	.file	"max30102_reference.c"
	.option nopic
	.option norelax
	.attribute arch, "rv32i2p1_m2p0_zicsr2p0"
	.attribute unaligned_access, 0
	.attribute stack_align, 16
	.text
	.align	2
	.type	i2c_wait_done, @function
i2c_wait_done:
	li	a4,1073745920
	addi	a4,a4,12
.L2:
	lw	a5,0(a4)
	andi	a5,a5,1
	beq	a5,zero,.L2
	li	a5,1073745920
	li	a4,1
	sw	a4,20(a5)
	addi	a4,a5,12
.L3:
	lw	a5,0(a4)
	andi	a5,a5,1
	bne	a5,zero,.L3
	ret
	.size	i2c_wait_done, .-i2c_wait_done
	.align	2
	.type	i2c_write_reg, @function
i2c_write_reg:
	addi	sp,sp,-32
	sw	ra,28(sp)
	sw	s1,20(sp)
	sw	s2,16(sp)
	sw	s3,12(sp)
	sw	s0,24(sp)
	li	s1,1073745920
	li	a5,174
	sw	a5,16(s1)
	li	a5,144
	sw	a5,20(s1)
	mv	s3,a0
	mv	s2,a1
	call	i2c_wait_done
	li	a5,16
	sw	s3,16(s1)
	sw	a5,20(s1)
	call	i2c_wait_done
	li	a5,80
	sw	s2,16(s1)
	lw	s0,24(sp)
	lw	ra,28(sp)
	lw	s2,16(sp)
	lw	s3,12(sp)
	sw	a5,20(s1)
	lw	s1,20(sp)
	addi	sp,sp,32
	tail	i2c_wait_done
	.size	i2c_write_reg, .-i2c_write_reg
	.align	2
	.globl	max30102_init
	.type	max30102_init, @function
max30102_init:
	addi	sp,sp,-16
	sw	ra,12(sp)
	li	a4,24
	sw	s0,8(sp)
	li	a5,1073745920
	sw	a4,0(a5)
	mv	s0,a5
	li	a5,128
	sw	a5,4(s0)
	li	a1,0
	li	a0,4
	call	i2c_write_reg
	li	a1,0
	li	a0,5
	call	i2c_write_reg
	li	a1,0
	li	a0,6
	call	i2c_write_reg
	li	a1,16
	li	a0,8
	call	i2c_write_reg
	li	a1,39
	li	a0,10
	call	i2c_write_reg
	li	a1,36
	li	a0,12
	call	i2c_write_reg
	li	a1,36
	li	a0,13
	call	i2c_write_reg
	li	a1,64
	li	a0,2
	call	i2c_write_reg
	li	a1,0
	li	a0,3
	call	i2c_write_reg
	li	a1,3
	li	a0,9
	call	i2c_write_reg
	li	a5,1073758208
	li	a4,3
	sw	a4,0(a5)
	li	a5,192
	lw	ra,12(sp)
	sw	a5,4(s0)
	lw	s0,8(sp)
	addi	sp,sp,16
	jr	ra
	.size	max30102_init, .-max30102_init
	.align	2
	.globl	max30102_irq_body
	.type	max30102_irq_body, @function
max30102_irq_body:
	li	a5,1073758208
	lw	a5,16(a5)
	li	a4,1
	bne	a5,a4,.L12
	lui	a4,%hi(state)
	lw	a3,%lo(state)(a4)
	bne	a3,zero,.L11
	sw	a5,%lo(state)(a4)
.L42:
	li	a5,1073745920
	li	a4,174
.L38:
	sw	a4,16(a5)
	li	a4,144
	j	.L35
.L12:
	bne	a5,zero,.L11
	lui	a5,%hi(state)
	lw	a3,%lo(state)(a5)
	beq	a3,zero,.L11
	li	a3,1073745920
	sw	a4,20(a3)
	lw	a4,12(a3)
	andi	a4,a4,160
	beq	a4,zero,.L14
.L15:
	li	a4,15
	sw	a4,%lo(state)(a5)
.L11:
	ret
.L14:
	lw	a4,%lo(state)(a5)
	li	a3,13
	addi	a4,a4,-1
	bgtu	a4,a3,.L15
	lui	a3,%hi(.L17)
	slli	a4,a4,2
	addi	a3,a3,%lo(.L17)
	add	a4,a4,a3
	lw	a4,0(a4)
	jr	a4
	.section	.rodata
	.align	2
	.align	2
.L17:
	.word	.L30
	.word	.L29
	.word	.L28
	.word	.L27
	.word	.L26
	.word	.L25
	.word	.L24
	.word	.L23
	.word	.L22
	.word	.L21
	.word	.L20
	.word	.L19
	.word	.L18
	.word	.L16
	.text
.L30:
	li	a4,2
	sw	a4,%lo(state)(a5)
	li	a5,1073745920
	sw	zero,16(a5)
.L36:
	li	a4,16
.L35:
	sw	a4,20(a5)
	ret
.L29:
	li	a4,3
.L39:
	sw	a4,%lo(state)(a5)
	li	a5,1073745920
	li	a4,175
	j	.L38
.L28:
	li	a4,4
.L40:
	sw	a4,%lo(state)(a5)
	li	a5,1073745920
	li	a4,32
	j	.L35
.L27:
	li	a4,1073745920
	lw	a4,8(a4)
	lui	a3,%hi(status1)
	andi	a4,a4,0xff
	sb	a4,%lo(status1)(a3)
	li	a4,5
.L41:
	sw	a4,%lo(state)(a5)
	li	a5,1073745920
	li	a4,104
	j	.L35
.L26:
	li	a4,1073745920
	lw	a4,8(a4)
	lui	a4,%hi(status1)
	lbu	a4,%lo(status1)(a4)
	andi	a4,a4,64
	beq	a4,zero,.L37
	li	a4,6
	sw	a4,%lo(state)(a5)
	j	.L42
.L25:
	li	a4,7
	sw	a4,%lo(state)(a5)
	li	a5,1073745920
	sw	a4,16(a5)
	j	.L36
.L24:
	li	a4,8
	j	.L39
.L23:
	li	a4,9
	j	.L40
.L22:
	li	a4,1073745920
	lw	a4,8(a4)
	lui	a3,%hi(sample_byte)
	andi	a4,a4,0xff
	sb	a4,%lo(sample_byte)(a3)
	li	a4,10
	j	.L40
.L21:
	li	a4,1073745920
	lw	a3,8(a4)
	lui	a4,%hi(sample_byte)
	addi	a4,a4,%lo(sample_byte)
	andi	a3,a3,0xff
	sb	a3,1(a4)
	li	a4,11
	j	.L40
.L20:
	li	a4,1073745920
	lw	a3,8(a4)
	lui	a4,%hi(sample_byte)
	addi	a4,a4,%lo(sample_byte)
	andi	a3,a3,0xff
	sb	a3,2(a4)
	li	a4,12
	j	.L40
.L19:
	li	a4,1073745920
	lw	a3,8(a4)
	lui	a4,%hi(sample_byte)
	addi	a4,a4,%lo(sample_byte)
	andi	a3,a3,0xff
	sb	a3,3(a4)
	li	a4,13
	j	.L40
.L18:
	li	a4,1073745920
	lw	a3,8(a4)
	lui	a4,%hi(sample_byte)
	addi	a4,a4,%lo(sample_byte)
	andi	a3,a3,0xff
	sb	a3,4(a4)
	li	a4,14
	j	.L41
.L16:
	li	a4,1073745920
	lw	a4,8(a4)
	lui	a3,%hi(sample_byte)
	addi	a3,a3,%lo(sample_byte)
	andi	a4,a4,0xff
	sb	a4,5(a3)
	lbu	a4,3(a3)
	lbu	a2,4(a3)
	lbu	a1,5(a3)
	slli	a4,a4,16
	li	a3,196608
	and	a4,a4,a3
	slli	a3,a2,8
	or	a3,a3,a1
	or	a4,a4,a3
	lui	a3,%hi(max30102_new_ir_sample)
	sw	a4,%lo(max30102_new_ir_sample)(a3)
	lui	a4,%hi(max30102_fifo_push)
	li	a3,1
	sw	a3,%lo(max30102_fifo_push)(a4)
.L37:
	sw	zero,%lo(state)(a5)
	ret
	.size	max30102_irq_body, .-max30102_irq_body
	.section	.text.startup,"ax",@progbits
	.align	2
	.globl	main
	.type	main, @function
main:
	addi	sp,sp,-16
	sw	ra,12(sp)
	call	max30102_init
	call	core_irq_enable
.L44:
 #APP
# 174 "max30102_reference.c" 1
	nop
# 0 "" 2
 #NO_APP
	j	.L44
	.size	main, .-main
	.globl	max30102_fifo_push
	.globl	max30102_new_ir_sample
	.section	.sbss,"aw",@nobits
	.align	2
	.type	max30102_fifo_push, @object
	.size	max30102_fifo_push, 4
max30102_fifo_push:
	.zero	4
	.type	max30102_new_ir_sample, @object
	.size	max30102_new_ir_sample, 4
max30102_new_ir_sample:
	.zero	4
	.type	status1, @object
	.size	status1, 1
status1:
	.zero	1
	.zero	3
	.type	sample_byte, @object
	.size	sample_byte, 6
sample_byte:
	.zero	6
	.zero	2
	.type	state, @object
	.size	state, 4
state:
	.zero	4
	.ident	"GCC: (GNU) 14.2.0"
	.section	.note.GNU-stack,"",@progbits
