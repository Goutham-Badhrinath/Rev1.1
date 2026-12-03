#!/usr/bin/env bash
set -euo pipefail

tool_prefix=riscv32-unknown-elf-
cflags=(
  -march=rv32im_zicsr -mabi=ilp32 -Os -ffreestanding -fno-builtin
  -fno-pic -fno-pie -fomit-frame-pointer -mno-relax
  -Wall -Wextra -Werror
)

mkdir -p build
"${tool_prefix}gcc" "${cflags[@]}" -S max30102_reference.c -o build/max30102_reference.s
"${tool_prefix}gcc" "${cflags[@]}" -c startup.S -o build/startup.o
"${tool_prefix}gcc" "${cflags[@]}" -c trap.S -o build/trap.o
"${tool_prefix}gcc" "${cflags[@]}" -c max30102_reference.c -o build/max30102_reference.o
"${tool_prefix}gcc" -nostdlib -nostartfiles -T linker.ld -Wl,--build-id=none \
  build/startup.o build/trap.o build/max30102_reference.o -o build/max30102.elf
"${tool_prefix}objdump" -d -M no-aliases build/max30102.elf > build/max30102.dis

# Relocate instruction addresses from 0x400 to instruction-RAM word index 0.
"${tool_prefix}objcopy" -O verilog --verilog-data-width=4 --change-addresses=-0x400 \
  build/max30102.elf max30102_main.mem

# Boot RAM only needs an unconditional JAL x0, +0x400; remaining words are not fetched.
printf '@00000000\n4000006f\n' > max30102_boot.mem
echo "Built build/max30102.elf, build/max30102.dis, max30102_boot.mem, max30102_main.mem"
