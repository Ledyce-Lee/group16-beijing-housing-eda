args root section
local out "`section'/results"

use "`out'/mark_coverage.dta",clear
gen double pct_eligible=100*eligible/ordinary_rows
gen double pct_range=100*range_price/ordinary_rows
gen double pct_other=100-pct_eligible-pct_range
assert inrange(pct_other,-1e-8,100)
save_table "`out'/price_coverage_plot"
twoway (connected pct_eligible year,lcolor("$g16_blue") mcolor("$g16_blue") msymbol(O) msize(small)) ///
    (connected pct_range year,lcolor("$g16_rust") mcolor("$g16_rust") msymbol(Th) msize(small) lpattern(dash)), ///
    xlabel(2011 2013 2015 2017 2019 2020,labsize(small)) ylabel(0(25)100,glcolor(gs14) labsize(small) angle(0)) ///
    ytitle("Ordinary residential records (%)",size(small)) xtitle("Sale year",size(small)) ///
    title("Panel A  Transaction price coverage",size(medsmall)) ///
    legend(order(1 "Eligible" 2 "Price interval") position(6) rows(1) size(small) region(lcolor(none))) ///
    $g16_base name(quality_a,replace) xsize(4.25) ysize(3.25)

use "`out'/mark_field_coverage.dta",clear
keep if inrange(year,2011,2020)
gen byte period=cond(year<=2013,1,2)
collapse (sum) n reno_known age_known floor_known elevator_known orientation_known, by(period)
foreach field in reno age floor elevator orientation {
    gen double pct_`field'=100*(n-`field'_known)/n
}
keep period n pct_*
reshape long pct_,i(period) j(field) string
rename pct_ unavailable
gen byte order=1 if field=="reno"
replace order=2 if field=="age"
replace order=3 if field=="floor"
replace order=4 if field=="elevator"
replace order=5 if field=="orientation"
sort order period
save_table "`out'/field_coverage_plot"
reshape wide unavailable n,i(order field) j(period)
label define fields 1 "Renovation" 2 "Building age" 3 "Floor and storeys" 4 "Elevator" 5 "Orientation"
label values order fields
graph hbar unavailable1 unavailable2, over(order,label(labsize(small))) ///
    bar(1,color("$g16_rust")) bar(2,color("$g16_blue")) ///
    ylabel(0(25)100,glcolor(gs14) labsize(small)) ytitle("Unusable entries (%)",size(small)) ///
    title("Panel B  Field coverage among eligible sales",size(medsmall)) ///
    legend(order(1 "2011–2013" 2 "2014–2020") rows(1) position(6) size(small) region(lcolor(none))) ///
    $g16_base name(quality_b,replace) xsize(4.25) ysize(3.25)
graph combine quality_a quality_b, cols(2) graphregion(color(white) margin(zero)) ///
    imargin(1 2 1 1) iscale(1.15) xsize(7.5) ysize(3.1)
save_graph "`section'/figures/figure_01_data_quality"
