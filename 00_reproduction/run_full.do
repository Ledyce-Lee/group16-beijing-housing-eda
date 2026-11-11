version 16.0
clear all
set more off
set linesize 120
set sortseed 20261116
args root mark_csv baseline
do "00_reproduction/stata_helpers.do"
do "01_data_overview_quality/code/clean_data.do" "`root'" "`mark_csv'"
do "01_data_overview_quality/code/quality_summary.do" "`root'" "`root'/01_data_overview_quality"
do "02_descriptive_analysis/code/run.do" "`root'" "`root'/02_descriptive_analysis"

local topics "03_relationships_and_patterns"
foreach topic in 01_location_and_size 02_distance_to_centre 03_floor_elevator 06_building_age {
    do "`topics'/`topic'/code/run.do" "`root'" "`root'/`topics'/`topic'"
}
do "`topics'/01_location_and_size/code/size_location.do" "`root'" "`root'/`topics'/01_location_and_size"
do "`topics'/02_distance_to_centre/code/spatial_grid.do" "`root'" "`root'/`topics'/02_distance_to_centre"
do "04_interpretation_implications/code/run.do" "`root'" "`root'/04_interpretation_implications"

* Re-estimate the three retained comparisons on the 2010–2020 sample.
do "01_data_overview_quality/code/clean_data.do" "`baseline'" "`mark_csv'" 2010
foreach topic in 02_distance_to_centre 03_floor_elevator 06_building_age {
    do "`topics'/`topic'/code/run.do" "`baseline'" "`baseline'/`topics'/`topic'" 2010
}
do "01_data_overview_quality/code/start_year_sensitivity.do" "`root'" "`baseline'"
display "GROUP16_FULL_COMPLETE"
