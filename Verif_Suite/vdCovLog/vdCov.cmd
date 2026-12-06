verdiWindowResize -win $_vdCoverage_1 "42" "7" "1853" "1011"
gui_set_pref_value -category {coveragesetting} -key {geninfodumping} -value 1
gui_exclusion -set_force true
gui_assert_mode -mode flat
gui_class_mode -mode hier
gui_excl_mgr_flat_list -on  0
gui_covdetail_select -id  CovDetail.1   -name   Line
verdiWindowWorkMode -win $_vdCoverage_1 -coverageAnalysis
gui_open_cov  -hier cov_work/simv.vdb -testdir {} -test {cov_work/simv/TC_BUS_01 cov_work/simv/TC_BUS_02 cov_work/simv/TC_BUS_03 cov_work/simv/TC_BUS_04 cov_work/simv/TC_INT_01 cov_work/simv/TC_INT_02 cov_work/simv/TC_INT_03 cov_work/simv/TC_INT_04 cov_work/simv/TC_PER_01 cov_work/simv/TC_PER_02 cov_work/simv/TC_PER_03 cov_work/simv/TC_PER_04 cov_work/simv/TC_PER_05 cov_work/simv/TC_BOOT_01 cov_work/simv/TC_BOOT_SPI_01 cov_work/simv/TC_MEM_01 cov_work/simv/TC_BUG_01 cov_work/simv/TC_BUG_02 cov_work/simv/TC_BUG_03 cov_work/simv/TC_BUG_04 cov_work/simv/TC_BUG_05 cov_work/simv/TC_STRESS_01 cov_work/simv/TC_BOOT_SPI_01_seed1 cov_work/simv/TC_BOOT_SPI_01_seed2 cov_work/simv/TC_BOOT_SPI_01_seed3 cov_work/simv/TC_BOOT_SPI_01_seed4 cov_work/simv/TC_BOOT_SPI_01_seed5} -merge MergedTest -db_max_tests 10 -fsm transition
gui_set_pref_value -category {ColumnCfg} -key {covtblAssertList_Assert} -value {true}
gui_set_pref_value -category {ColumnCfg} -key {covtblAssertList_Match} -value {false}
gui_set_pref_value -category {ColumnCfg} -key {covtblAssertList_Success} -value {false}
gui_list_expand -id  CoverageTable.1   -list {covtblInstancesList} tb_soc_top_axi_lite_apb
gui_covtable_show -show  { Tests } -id  CoverageTable.1  -test  MergedTest
gui_covtable_show -show  { Statistics } -id  CoverageTable.1  -test  MergedTest
gui_list_expand -id  CoverageTable.1   -list {covtblStatModuleList} Assert
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertInstList} Assertion
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertInstList} {Cover Property}
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertInstList} {Cover Sequence}
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertInstList} Total
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertDefList} Assertion
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertDefList} {Cover Property}
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertDefList} {Cover Sequence}
gui_list_expand -id  CoverageTable.1   -list {covtblStatAssertDefList} Total
