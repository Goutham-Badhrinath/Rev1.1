#!/usr/bin/env bash
# ============================================================================
# File        : run_soc_regression.sh
# Project     : Revital-X-SoC Full Verification Suite (With Core)
# Description : End-to-End Synopsys VCS Compilation, Multi-Test Regression
#               Execution, and Unified Coverage Merging (URG) Script.
#
# Usage:
#   chmod +x run_soc_regression.sh
#   ./run_soc_regression.sh
# ============================================================================

set -euo pipefail

# ----------------------------------------------------------------------------
# 1. Directory & Environment Setup
# ----------------------------------------------------------------------------
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="${ROOT_DIR}/regression_logs"
COV_DIR="${ROOT_DIR}/cov_work"
MERGED_DB="${COV_DIR}/merged_soc_cov.vdb"
URG_REPORT="${ROOT_DIR}/urgReport_SoC"

mkdir -p "${LOG_DIR}" "${COV_DIR}"

# List of all 16 directed, protocol, boot, bug-regression, and stress tests
TESTS=(
    "TC_BUS_01"
    "TC_BUS_02"
    "TC_BUS_03"
    "TC_BUS_04"
    "TC_INT_01"
    "TC_INT_02"
    "TC_INT_03"
    "TC_INT_04"
    "TC_PER_01"
    "TC_PER_02"
    "TC_PER_03"
    "TC_PER_04"
    "TC_PER_05"
    "TC_BOOT_01"
    "TC_BUG_01"
    "TC_BUG_02"
    "TC_BUG_03"
    "TC_BUG_04"
    "TC_BUG_05"
    "TC_STRESS_01"
)

echo "===================================================================="
echo " Step 1: Compiling Revital-X-SoC RTL + Verification Suite in VCS"
echo "===================================================================="

# Compile RTL (design.sv includes all packages, common_cells, bridge, CoreRV,
# and peripherals in compile order) + VIPs + Scoreboard + Coverage/SVA + TB
vcs -full64 -sverilog \
    -timescale=1ns/1ps \
    -debug_access+all \
    +incdir+"${ROOT_DIR}" \
    -cm line+cond+fsm+tgl+branch+assert \
    -cm_dir "${COV_DIR}/simv.vdb" \
    -cm_hier "${ROOT_DIR}/cov_hier.cfg" \
    "${ROOT_DIR}/design.sv" \
    "${ROOT_DIR}/rtl_fixes_patch.sv" \
    "${ROOT_DIR}/soc_vips.sv" \
    "${ROOT_DIR}/soc_ref_model_and_scoreboard.sv" \
    "${ROOT_DIR}/soc_coverage_and_assertions.sv" \
    "${ROOT_DIR}/tb_soc_top_axi_lite_apb.sv" \
    -top tb_soc_top_axi_lite_apb \
    -o "${ROOT_DIR}/simv" \
    -l "${LOG_DIR}/vcs_compile.log"

echo "===================================================================="
echo " Step 2: Running All ${#TESTS[@]} SoC Regression Tests in VCS"
echo "===================================================================="

PASS_COUNT=0
FAIL_COUNT=0
VDB_LIST=()

for t in "${TESTS[@]}"; do
    echo -n "  -> Running ${t} ... "
    TEST_LOG="${LOG_DIR}/${t}.log"
    ./simv \
        +TESTNAME="${t}" \
        -cm line+cond+fsm+tgl+branch+assert \
        -cm_dir "${COV_DIR}/simv.vdb" \
        -cm_name "${t}" \
        -l "${TEST_LOG}" > /dev/null 2>&1

    if grep -q "\*\*\* TEST PASSED \*\*\*" "${TEST_LOG}"; then
        echo "[PASS]"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        echo "[FAIL] (See ${TEST_LOG})"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
done

echo "===================================================================="
echo " Step 3: Merging Code + Functional + SVA Coverage via Synopsys URG"
echo "===================================================================="

urg -full64 \
    -dir "${COV_DIR}/simv.vdb" \
    -dbname "${MERGED_DB}" \
    -report "${URG_REPORT}" \
    -format both \
    -metric line+cond+fsm+tgl+branch+assert+group \
    > "${LOG_DIR}/urg_merge.log" 2>&1

echo "===================================================================="
echo " Revital-X-SoC Regression & Coverage Merge Complete!"
echo "   Tests Passed       : ${PASS_COUNT} / ${#TESTS[@]}"
echo "   Tests Failed       : ${FAIL_COUNT} / ${#TESTS[@]}"
echo "   Merged Coverage DB : ${MERGED_DB}"
echo "   URG Text Summary   : ${URG_REPORT}/dashboard.txt"
echo "   URG HTML Report    : ${URG_REPORT}/dashboard.html"
echo "===================================================================="

if [ -f "${URG_REPORT}/dashboard.txt" ]; then
    cat "${URG_REPORT}/dashboard.txt"
fi
