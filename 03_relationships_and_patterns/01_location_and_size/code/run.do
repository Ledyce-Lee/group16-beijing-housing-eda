args root section
local out "`section'/results"
local clean "`root'/01_data_overview_quality/data/mark_clean.dta"
use "`clean'",clear
preserve
keep if !missing(area_name)
collapse (count) n=unit_price (mean) high_share=high_price (median) median_price=unit_price, by(area_name)
replace high_share=100*high_share
gsort -high_share area_name
gen byte rank=_n
save_table "`out'/area_totals"
keep area_name rank
tempfile area_order
save "`area_order'"
restore

preserve
keep if !missing(area_name)
collapse (count) n=unit_price (mean) high_share=high_price (median) median_price=unit_price, by(year area_name)
replace high_share=100*high_share
save_table "`out'/area_year"
fillin year area_name
replace n=0 if missing(n)
merge m:1 area_name using "`area_order'", keep(match) nogen
gen str22 display_name=subinstr(area_name," Development","",.)
local labels ""
quietly summarize rank
forvalues row=1/`r(max)' {
    quietly levelsof display_name if rank==`row', local(name)
    local labels `"`labels' `row' `name'"'
}
gen double lo=rank-.48
gen double hi=rank+.48
gen byte band=min(5,floor(high_share/20)+1) if n>=100
gen str3 cell=string(high_share,"%2.0f") if n>=100
replace cell="*" if n>0 & n<100
replace cell="–" if n==0
save_table "`out'/heatmap_cells"

twoway (rbar lo hi year if band==1,barwidth(.96) color("241 245 249") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==2,barwidth(.96) color("205 218 230") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==3,barwidth(.96) color("159 185 205") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==4,barwidth(.96) color("94 136 166") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if band==5,barwidth(.96) color("$g16_blue") lcolor(white) lwidth(vthin)) ///
    (rbar lo hi year if missing(band),barwidth(.96) color(white) lcolor(gs12) lwidth(vthin)) ///
    (scatter rank year if band<=4 | missing(band),msymbol(none) mlabel(cell) mlabposition(0) mlabcolor(black) mlabsize(small)) ///
    (scatter rank year if band==5,msymbol(none) mlabel(cell) mlabposition(0) mlabcolor(white) mlabsize(small)), ///
    xlabel(2011(1)2020,labsize(small) noticks) ylabel(`labels',angle(0) labsize(small) noticks nogrid) ///
    yscale(reverse noline) xscale(noline) xtitle("Sale year",size(small)) ytitle("") ///
    legend(order(1 "<20%" 2 "20–<40%" 3 "40–<60%" 4 "60–<80%" 5 "80–100%") rows(1) position(6) ///
        region(lcolor(none) fcolor(none)) size(small)) $g16_base xsize(7.5) ysize(4.65)
save_graph "`section'/figures/figure_04_area_heatmap"
restore

* Express prices relative to the annual sample medians before pooling years.
bysort year (total_m): gen double annual_total_median = ///
    (total_m[floor((_N+1)/2)]+total_m[floor((_N+2)/2)])/2
gen double unit_index=100*unit_price/annual_median
gen double total_index=100*total_m/annual_total_median
postfile correl str20 price_measure long n double rho using "`out'/size_correlations.dta", replace
foreach var in unit_index total_index {
    quietly spearman area `var'
    post correl ("`var'") (r(N)) (r(rho))
}
postclose correl
preserve
use "`out'/size_correlations.dta",clear
assert !missing(rho) & abs(rho)<=1
save_table "`out'/size_correlations"
restore

preserve
gen byte size_band=1+(area>=60)+(area>=90)+(area>=120)
collapse (count) n=unit_price (mean) high_share=high_price ///
    (median) median_unit_index=unit_index median_total_index=total_index, by(size_band)
replace high_share=100*high_share
save_table "`out'/size_groups"
restore

* The same points appear in both panels. Summary points use every sale
* in the display window. The correlation and size-group tables use all eligible sales.
local all_sales=_N
keep if area<=220
local plotted_sales=_N
xtile bin=area,nq(16)
preserve
collapse (count) n=area (median) center=area unit_median=unit_index total_median=total_index, by(bin)
gen byte layer=1
save_table "`out'/binned_medians"
tempfile medians
save "`medians'"
restore
sort source_row
set seed 20261116
gen double draw=runiform()
sort draw source_row
keep in 1/3500
keep source_row year area unit_index total_index
gen byte layer=0
save_table "`out'/display_points"
local scatter_n=_N
append using "`medians'"
preserve
clear
set obs 1
gen long all_sales=`all_sales'
gen long window_sales=`plotted_sales'
gen long scatter_n=`scatter_n'
save_table "`out'/plot_counts"
restore

twoway (scatter unit_index area if layer==0,mcolor("$g16_blue%14") msymbol(O) msize(vtiny)) ///
    (connected unit_median center if layer==1,sort lcolor("$g16_rust") mcolor("$g16_rust") msize(vsmall)), ///
    xlabel(0(50)200,labsize(small)) ylabel(25 50 100 200 400,glcolor(gs14) labsize(small) angle(0)) ///
    yscale(log) yline(100,lcolor(gs9) lpattern(dash)) ///
    xtitle("Gross floor area (m{sup:2})",size(small)) ytitle("Unit-price index (annual median = 100)",size(small)) ///
    title("Panel A  Price per square metre",size(medsmall)) legend(off) ///
    $g16_base name(size_a,replace) xsize(4) ysize(3.15)
twoway (scatter total_index area if layer==0,mcolor("$g16_blue%14") msymbol(O) msize(vtiny)) ///
    (connected total_median center if layer==1,sort lcolor("$g16_rust") mcolor("$g16_rust") msize(vsmall)), ///
    xlabel(0(50)200,labsize(small)) ylabel(25 50 100 200 400,glcolor(gs14) labsize(small) angle(0)) ///
    yscale(log) yline(100,lcolor(gs9) lpattern(dash)) ///
    xtitle("Gross floor area (m{sup:2})",size(small)) ytitle("Total-price index (annual median = 100)",size(small)) ///
    title("Panel B  Total purchase price",size(medsmall)) legend(off) ///
    $g16_base name(size_b,replace) xsize(4) ysize(3.15)
graph combine size_a size_b, cols(2) graphregion(color(white) margin(zero)) ///
    imargin(1 2 1 1) iscale(1.25) xsize(7.5) ysize(2.65)
save_graph "`section'/figures/figure_05_size_and_prices"
