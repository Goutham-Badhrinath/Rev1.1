$ErrorActionPreference = 'Stop'

# This is the local fallback.  The same test can be run with VCS/Xcelium once
# those simulators are available by compiling the listed RTL files as SV.
$rtl = @(
  'src/core/rtl/alu.sv',
  'src/core/rtl/alu_in1_mux.sv',
  'src/core/rtl/alu_in2_mux.sv',
  'src/core/rtl/alu_mul_csr_mux.sv',
  'src/core/rtl/Control_Unit.sv',
  'src/core/rtl/CoreRV.sv',
  'src/core/rtl/csr_register_file.sv',
  'src/core/rtl/csr_unit.sv',
  'src/core/rtl/data_ram.sv',
  'src/core/rtl/immediate_generator.sv',
  'src/core/rtl/instr_ram.sv',
  'src/core/rtl/interrupt_controller.sv',
  'src/core/rtl/LSU_RVX.sv',
  'src/core/rtl/Memory_Ctrl.sv',
  'src/core/rtl/memtoreg_mux.sv',
  'src/core/rtl/pc_mux.sv',
  'src/core/rtl/Pipelined_M.sv',
  'src/core/rtl/register_file.sv',
  'src/core/rtl/sp_ram.sv',
  'src/core/rtl/stall_controller.sv',
  'src/core/rtl/Stage1.sv',
  'src/core/rtl/Stage2.sv',
  'src/tb/core_boot_mem_tb.sv'
)

& iverilog -g2012 -s core_boot_mem_tb -o sim_core_boot.vvp @rtl
& vvp sim_core_boot.vvp
