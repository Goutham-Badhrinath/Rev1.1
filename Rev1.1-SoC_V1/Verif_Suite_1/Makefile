PREFIX ?= riscv32-unknown-elf
CFLAGS  = -march=rv32i_zicsr -mabi=ilp32 -O2 -ffreestanding -nostdlib -Wall

test.hex: mem_test.elf
	$(PREFIX)-objcopy -O verilog --verilog-data-width=4 $< $@

mem_test.elf: crt0.S mem_test.c link.ld
	$(PREFIX)-gcc $(CFLAGS) -T link.ld crt0.S mem_test.c -o $@

clean:
	rm -f mem_test.elf test.hex
