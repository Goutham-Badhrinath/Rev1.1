#!/usr/bin/env bash
set -e

rm -rf cov_work/simv.vdb simv.daidir urgReport_SoC regression_logs
mkdir -p cov_work regression_logs

ln -sf ../Revital-X-SoC_1/src/tsmc/TS3N28HPCPA1024X32M8FBS.rom.v .
ln -sf ../Revital-X-SoC_1/src/tsmc/instr.ram.v .
ln -sf ../Revital-X-SoC_1/src/tsmc/data.ram.v .

vcs +error+100 -full64 -sverilog +define+UNIT_DELAY +define+TSMC_INITIALIZE_MEM -timescale=1ns/1ps -debug_access+all -cm line+cond+fsm+tgl+branch+assert -cm_dir cov_work/simv.vdb -cm_hier cov_hier.cfg ../Revital-X-SoC_1/src/tsmc/ts1n28hpcphvtb8192x32m4swbaso_180a_tt1v25c.v ../Revital-X-SoC_1/src/tsmc/ts3n28hpcpa1024x32m8fbs_130a_tt1v25c.v ../Revital-X-SoC_1/src/bus/common_cells/cc_pkg.sv $(find ../Revital-X-SoC_1/src -type d | sed 's|^|+incdir+|') ../Revital-X-SoC_1/src/bus/axi_lite/axi_pkg.sv $(find ../Revital-X-SoC_1/src -type f -name "*.sv" ! -name "axi_pkg.sv" ! -name "cc_pkg.sv") *.sv -top tb_soc_top_axi_lite_apb -o simv

TESTS=(
  TC_BUS_01 TC_BUS_02 TC_BUS_03 TC_BUS_04
  TC_INT_01 TC_INT_02 TC_INT_03 TC_INT_04
  TC_PER_01 TC_PER_02 TC_PER_03 TC_PER_04 TC_PER_05
  TC_BOOT_01 TC_BOOT_SPI_01 TC_MEM_01
  TC_BUG_01 TC_BUG_02 TC_BUG_03 TC_BUG_04 TC_BUG_05
  TC_STRESS_01
)

if [ -n "$1" ]; then
  TESTS=("$1")
fi

for t in "${TESTS[@]}"; do
  printf "Running %-16s ... " "$t"
  ./simv -no_save +TESTNAME="$t" \
    -cm line+cond+fsm+tgl+branch+assert \
    -cm_dir cov_work/simv.vdb -cm_name "$t" \
    -l "regression_logs/${t}.log" > /dev/null 2>&1 || true

  if grep -q "\*\*\* TEST PASSED \*\*\*" "regression_logs/${t}.log"; then
    echo "[PASS]"
  else
    echo "[FAIL] -> check regression_logs/${t}.log"
  fi
done
