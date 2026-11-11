version 16.0
clear all
set more off
set linesize 120
set sortseed 20261116
args root kaggle_csv
do "00_reproduction/stata_helpers.do"
do "01_data_overview_quality/code/clean_kaggle.do" "`root'" "`kaggle_csv'"
local section "`root'/03_relationships_and_patterns/07_subway"
do "03_relationships_and_patterns/07_subway/code/run.do" "`root'" "`section'"
do "03_relationships_and_patterns/07_subway/code/draw_report_figure.do" "`section'" "`root'/figures"
display "GROUP16_SUBWAY_COMPLETE"
