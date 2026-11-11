* Render large-type figures from the reviewed 2011–2020 report result tables.
version 16.0
set more off
args root out layout
if "`root'"=="" local root "output"
if "`out'"=="" local out "`root'/figures"
capture mkdir "`out'"
do "00_reproduction/stata_helpers.do"

local quality "`root'/01_data_overview_quality/results"
local description "`root'/02_descriptive_analysis/results"
local topics "`root'/03_relationships_and_patterns"
local area "`topics'/01_location_and_size/results"
local distance "`topics'/02_distance_to_centre/results"
local fit "`root'/04_interpretation_implications/results"

local canvas "xsize(10) ysize(5)"
local panel "xsize(5) ysize(4.8)"
local region "graphregion(color(white) margin(l=2 r=2 b=2 t=2)) plotregion(color(white) margin(small))"
local combined "cols(2) iscale(1) imargin(small) graphregion(color(white) margin(small)) `canvas'"
local annual_canvas "`canvas'"
local paired_lines "`canvas'"
local model_canvas "`canvas'"
local quality_combined "`combined'"
local histogram_combined "`combined'"
local relationship_combined "`combined'"
local coverage_title "Ordinary residential records (%)"
local map_height 6.1
if "`layout'"=="word" {
    local coverage_title "Residential records (%)"
    local annual_canvas "xsize(10) ysize(3.75) scale(1.25)"
    local paired_lines "xsize(10) ysize(3.85) scale(1.20)"
    local map_height 5.4
    local model_canvas "xsize(10) ysize(4.35) scale(1.12)"
    local quality_combined "cols(2) iscale(1.18) imargin(small) graphregion(color(white) margin(small)) xsize(10) ysize(4.06)"
    local histogram_combined "cols(2) iscale(1.25) imargin(small) graphregion(color(white) margin(small)) xsize(10) ysize(3.75)"
    local relationship_combined "cols(2) iscale(1.10) imargin(small) graphregion(color(white) margin(small)) xsize(10) ysize(4.45)"
}
local tick "labsize(4)"
local axis "size(4.1)"
local ygrid "`tick' angle(0) glcolor(gs14) glwidth(vthin)"
local xgrid "`tick' grid glcolor(gs14) glwidth(vthin)"
local legend "position(6) rows(1) size(3.9) region(lcolor(none))"
local reference "lcolor(gs9) lpattern(dash)"
local export `"replace fontface("Times New Roman")"'

* Figure 1. Coverage of transaction prices and property fields.
use "`quality'/price_coverage_plot.dta", clear
twoway (connected pct_eligible year, sort lwidth(medthick) lcolor("$g16_blue") mcolor("$g16_blue") msymbol(O) msize(medium)) ///
    (connected pct_range year, sort lwidth(medthick) lcolor("$g16_rust") mcolor("$g16_rust") msymbol(Th) msize(small) lpattern(dash)), ///
    xlabel(2011 2014 2017 2020, `tick') xscale(range(2010.65 2020.65)) ylabel(0(25)100, `ygrid') ///
    ytitle("`coverage_title'", `axis') xtitle("Sale year", `axis') ///
    title("A   Transaction price coverage", size(4.55)) ///
    legend(order(1 "Eligible" 2 "Price interval") `legend') ///
    `region' `panel' name(ppt_quality_a, replace)

use "`quality'/field_coverage_plot.dta", clear
reshape wide unavailable n, i(order field) j(period)
label define ppt_fields 1 "Renovation" 2 "Building age" 3 "Floor and storeys" 4 "Elevator" 5 "Orientation", replace
label values order ppt_fields
graph hbar unavailable1 unavailable2, over(order, label(`tick')) ///
    bar(1, color("$g16_rust")) bar(2, color("$g16_blue")) ///
    ylabel(0(25)100, `ygrid') yscale(range(0 104)) ytitle("Unusable entries (%)", `axis') ///
    title("B   Field availability", size(4.55)) ///
    legend(order(1 "2011–2013" 2 "2014–2020") `legend') ///
    `region' `panel' name(ppt_quality_b, replace)
graph combine ppt_quality_a ppt_quality_b, `quality_combined'
graph export "`out'/figure_01_data_quality.svg", `export'

* Figure 2. Annual median and interquartile range.
use "`description'/annual_prices.dta", clear
gen double low = p25/1000
gen double middle = median_price/1000
gen double high = p75/1000
twoway (rarea low high year, sort color("$g16_blue%17") lwidth(none)) ///
    (connected middle year, sort lwidth(medthick) lcolor("$g16_blue") mcolor("$g16_blue") msymbol(O) msize(medium)), ///
    xlabel(2011(1)2020, `tick') xscale(range(2010.65 2020.4)) ylabel(0(20)80, `ygrid') ///
    xtitle("Sale year", `axis') ytitle("Unit price (1,000 CNY/m{sup:2})", `axis') ///
    legend(order(2 "Median" 1 "Interquartile range") `legend') `region' `annual_canvas'
graph export "`out'/figure_02_annual_prices.svg", `export'

* Figure 3. Distributions using the report's original bin counts.
use "`description'/price_histogram_bins.dta", clear
twoway bar pct price_bin, barwidth(4.7) color("$g16_blue") lwidth(none) ///
    xlabel(0(50)200, `tick') xscale(range(0 210)) ylabel(, `ygrid') ///
    xtitle("Unit price (1,000 CNY/m{sup:2})", `axis') ytitle("Eligible sales (%)", `axis') ///
    title("A   Unit price", size(4.55)) `region' `panel' name(ppt_hist_a, replace)
use "`description'/area_histogram_bins.dta", clear
twoway bar pct area_bin, barwidth(9.5) color("$g16_blue") lwidth(none) ///
    xlabel(0(100)500, `tick') xscale(range(0 515)) ylabel(, `ygrid') ///
    xtitle("Gross floor area (m{sup:2})", `axis') ytitle("Eligible sales (%)", `axis') ///
    title("B   Floor area", size(4.55)) `region' `panel' name(ppt_hist_b, replace)
graph combine ppt_hist_a ppt_hist_b, `histogram_combined'
graph export "`out'/figure_03_distributions.svg", `export'

* Figure 4. All report heatmap cells, including the two sparse-sample markers.
use "`area'/heatmap_cells.dta", clear
local area_labels ""
quietly summarize rank
forvalues row=1/`=r(max)' {
    quietly levelsof display_name if rank==`row', local(area_name)
    local area_labels `"`area_labels' `row' `area_name'"'
}
twoway (rbar lo hi year if band==1, barwidth(.96) color("241 245 248") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==2, barwidth(.96) color("213 224 234") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==3, barwidth(.96) color("174 195 210") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==4, barwidth(.96) color("127 161 183") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==5, barwidth(.96) color("$g16_blue") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if missing(band), barwidth(.96) color(white) lcolor(gs12) lwidth(vthin)) ///
    (scatter rank year if band<=4 | missing(band), msymbol(none) mlabel(cell) mlabposition(0) mlabsize(3.8) mlabcolor(black)) ///
    (scatter rank year if band==5, msymbol(none) mlabel(cell) mlabposition(0) mlabsize(3.8) mlabcolor(white)), ///
    xlabel(2011(1)2020, labsize(3.8) noticks) ylabel(`area_labels', angle(0) labsize(3.8) noticks nogrid) ///
    yscale(reverse noline) xscale(noline) xtitle("Sale year", size(3.9)) ytitle("") ///
    legend(order(1 "<20%" 2 "20–<40%" 3 "40–<60%" 4 "60–<80%" 5 "80–100%") `legend') ///
    note("*  1–99 eligible sales       –  No eligible sales", size(3.5)) ///
    `region' xsize(10) ysize(5.7)
graph export "`out'/figure_04_area_heatmap.svg", `export'

* Figure 5. Identical sales and median lines in the two size panels.
use "`area'/display_points.dta", clear
append using "`area'/binned_medians.dta"
local size_axes `"xlabel(0(50)200, `tick') ylabel(25 50 100 200 400, `ygrid') yscale(log) yline(100, `reference') xtitle("Gross floor area (m{sup:2})", `axis')"'
twoway (scatter unit_index area if layer==0, mcolor("$g16_blue%14") msymbol(O) msize(vtiny)) ///
    (connected unit_median center if layer==1, sort lwidth(medthick) lcolor("$g16_rust") mcolor("$g16_rust") msize(vsmall)), ///
    `size_axes' ytitle("Unit-price index", `axis') title("A   Price per square metre", size(4.55)) ///
    legend(off) `region' `panel' name(ppt_size_a, replace)
twoway (scatter total_index area if layer==0, mcolor("$g16_blue%14") msymbol(O) msize(vtiny)) ///
    (connected total_median center if layer==1, sort lwidth(medthick) lcolor("$g16_rust") mcolor("$g16_rust") msize(vsmall)), ///
    `size_axes' ytitle("Total-price index", `axis') title("B   Total purchase price", size(4.55)) ///
    legend(off) `region' `panel' name(ppt_size_b, replace)
graph combine ppt_size_a ppt_size_b, `relationship_combined' ///
    note("Each price measure uses its own sale-year median = 100. Vertical axes use a log scale.", size(3.5))
graph export "`out'/figure_05a_size_and_prices.svg", `export'

use "`area'/size_adjusted.dta", clear
gen str10 value=string(pct,"%5.1f")+"%"
twoway (rcap lower upper stage, horizontal lcolor(gs8) lwidth(medium)) ///
    (scatter stage pct if stage<5, mcolor("$g16_blue") msymbol(O) msize(medium) ///
        mlabel(value) mlabsize(4.1) mlabposition(12) mlabcolor("$g16_blue")) ///
    (scatter stage pct if stage==5, mcolor("$g16_rust") msymbol(Dh) msize(medium) ///
        mlabel(value) mlabsize(4.1) mlabposition(12) mlabcolor("$g16_rust")), ///
    ylabel(1 "Sale year" 2 "Add distance bands" 3 "Within community and year" ///
        4 "Add property controls" 5 "Same bedroom group", `tick' angle(0) nogrid noticks) ///
    yscale(reverse range(.4 5.5)) xscale(range(-1 43)) xlabel(0(10)40, `xgrid') xline(0, `reference') ///
    ytitle("") xtitle("Unit price gap for small homes (%)", `axis') ///
    legend(off) `region' `model_canvas'
graph export "`out'/figure_05b_size_adjusted.svg", `export'

* Figure 6a. Fine transaction grid over the Beijing district outlines.
do "03_relationships_and_patterns/02_distance_to_centre/code/draw_map.do" ///
    "`root'/03_relationships_and_patterns/02_distance_to_centre" "`out'/figure_06a_location_map.svg" "`map_height'"

* Figure 6. Citywide and matched distance comparisons.
use "`distance'/citywide_effects.dta", clear
twoway (rcap lower upper distance_band, horizontal lcolor(gs9) lwidth(medium)) ///
    (scatter distance_band pct, mcolor("$g16_blue") msymbol(O) msize(medium)), ///
    ylabel(1 "<5" 2 "5–<15" 3 "15–<25" 4 "25–<40" 5 "40+", angle(0) `tick' noticks nogrid) ///
    yscale(reverse range(.5 5.5)) xscale(range(-80 60)) ///
    xlabel(-80(40)40, `xgrid') xline(0, `reference') ///
    ytitle("Distance from Tian'anmen (km)", `axis') xtitle("Unit price gap (%)", `axis') ///
    title("A   All recorded areas", size(4.55)) legend(off) ///
    `region' `panel' name(ppt_distance_a, replace)
use "`distance'/local_figure_data.dta", clear
twoway (rcap lower upper position, horizontal lcolor(gs9) lwidth(medium)) ///
    (scatter position pct if position==1, mcolor("$g16_rust") msymbol(Dh) msize(medium)) ///
    (scatter position pct if position==2, mcolor("$g16_blue") msymbol(O) msize(medium)), ///
    ylabel(1 "Year + property" 2 `" "Area-year" "+ property" "', angle(0) `tick' noticks nogrid) ///
    yscale(reverse range(.45 2.55)) xscale(range(-45 0)) ///
    xlabel(-40(10)0, `xgrid') xline(0, `reference') ///
    ytitle("") xtitle("Unit price gap (%)", `axis') title("B   Matched area-years", size(4.55)) ///
    legend(off) `region' `panel' name(ppt_distance_b, replace)
graph combine ppt_distance_a ppt_distance_b, `relationship_combined' ///
    note("Gaps are relative to 5–<15 km. Panel B compares sales 15–<25 km away with the reference band.", size(3.5))
graph export "`out'/figure_06b_centre_distance.svg", `export'

* Figure 7. Adjusted floor differences by elevator status.
use "`topics'/03_floor_elevator/results/figure_data.dta", clear
twoway (rcap lower upper x if elevator==0 & floor!=3, lcolor("$g16_blue") lwidth(medium)) ///
    (rcap lower upper x if elevator==1 & floor!=3, lcolor("$g16_rust") lwidth(medium)) ///
    (connected pct x if elevator==0, sort lwidth(medthick) lcolor("$g16_blue") mcolor("$g16_blue") msymbol(O) msize(medium)) ///
    (connected pct x if elevator==1, sort lwidth(medthick) lcolor("$g16_rust") mcolor("$g16_rust") msymbol(Dh) msize(medium) lpattern(dash)), ///
    xlabel(1 "Bottom" 2 "Low" 3 "Middle" 4 "High" 5 "Top", `tick') ///
    xscale(range(.75 5.25)) ylabel(, `ygrid') yline(0, `reference') ///
    ytitle("Unit price gap vs middle floor (%)", `axis') xtitle("Recorded floor category", `axis') ///
    legend(order(3 "No elevator" 4 "Elevator") `legend') `region' `paired_lines'
graph export "`out'/figure_07_floor_elevator.svg", `export'

* Figure 8. Age contrasts, with the reference group retained.
use "`topics'/06_building_age/results/figure_data.dta", clear
twoway (rcap lower upper position if specification=="raw" & age_band!=2, horizontal lcolor("$g16_rust") lwidth(medium)) ///
    (rcap lower upper position if specification=="adjusted" & age_band!=2, horizontal lcolor("$g16_blue") lwidth(medium)) ///
    (scatter position pct if specification=="raw", mcolor("$g16_rust") msymbol(Dh) msize(medium)) ///
    (scatter position pct if specification=="adjusted", mcolor("$g16_blue") msymbol(O) msize(medium)), ///
    ylabel(1 "0–9 years" 2 "10–19 years (reference)" 3 "20–29 years" 4 "30–39 years" ///
        5 "40 years or more", `tick' angle(0) noticks nogrid) ///
    yscale(reverse range(.65 5.35)) xlabel(, `xgrid') xline(0, `reference') ///
    ytitle("") xtitle("Unit price gap vs ages 10–19 (%)", `axis') ///
    legend(order(3 "Unadjusted" 4 "Business area, year and property controls") `legend') `region' `model_canvas'
graph export "`out'/figure_08_building_age.svg", `export'

do "03_relationships_and_patterns/07_subway/code/draw_report_figure.do" "`topics'/07_subway" "`out'"

* Figure 10. Fit of the four models on the same sales.
use "`fit'/baseline_fit.dta", clear
twoway (bar variance_pct stage if stage==1, barwidth(.62) color(gs11) lwidth(none)) ///
    (bar variance_pct stage if stage==2, barwidth(.62) color("$g16_rust") lwidth(none)) ///
    (bar variance_pct stage if stage>=3, barwidth(.62) color("$g16_blue") lwidth(none)) ///
    (scatter variance_pct stage, msymbol(none) mlabel(value) mlabposition(12) mlabsize(4.7) mlabcolor(black)), ///
    xlabel(1 "Sale year" 2 "Add recorded area" 3 "Add distance band" 4 "Add property features", `tick' noticks) ///
    xscale(range(.45 4.55)) ylabel(0(20)100, `ygrid') yscale(range(0 100)) ///
    ytitle("In-sample R{sup:2} (%)", `axis') xtitle("") legend(off) `region' `model_canvas'
graph export "`out'/figure_10_baseline_fit.svg", `export'
display "GROUP16_FIGURES_COMPLETE"
