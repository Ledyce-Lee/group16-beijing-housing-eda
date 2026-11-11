args root section
local out "`section'/results"
use "`root'/01_data_overview_quality/data/mark_clean.dta",clear

postfile summary str20 measure long n double mean sd p1 p25 median p75 p99 using "`out'/summary.dta", replace
foreach var in unit_price area total_m age {
    quietly summarize `var',detail
    post summary ("`var'") (r(N)) (r(mean)) (r(sd)) (r(p1)) (r(p25)) (r(p50)) (r(p75)) (r(p99))
}
postclose summary
preserve
use "`out'/summary.dta",clear
save_table "`out'/summary"
restore

preserve
collapse (count) n=unit_price (p25) p25=unit_price (median) median_price=unit_price (p75) p75=unit_price, by(year)
assert p25<=median_price & median_price<=p75
save_table "`out'/annual_prices"
gen double low=p25/1000
gen double middle=median_price/1000
gen double high=p75/1000
twoway (rarea low high year, color("$g16_blue%17") lwidth(none)) ///
    (connected middle year,lcolor("$g16_blue") mcolor("$g16_blue") msymbol(O) msize(small)), ///
    xlabel(2011(1)2020,labsize(medsmall)) xscale(range(2010.65 2020.4)) ylabel(0(20)80,$g16_grid) ///
    xtitle("Sale year",size(medium)) ytitle("Unit price (thousand CNY per m{sup:2})",size(medium)) ///
    legend(order(2 "Median" 1 "Interquartile range") rows(1) position(6) $g16_legend) ///
    $g16_base xsize(7.5) ysize(2.7)
save_graph "`section'/figures/figure_02_annual_prices"
restore

* The categories include missing and unspecified values in their denominators.
postfile category str20 variable str60 category long n double share ///
    using "`out'/category_counts.dta", replace
foreach var in rooms has_elevator floor_band reno orientation_group {
    preserve
    local denom=_N
    contract `var', freq(n)
    local label : value label `var'
    if "`label'"!="" {
        decode `var',gen(description)
    }
    else {
        tostring `var',gen(description) force
    }
    replace description="Unusable" if missing(`var')
    replace description="Four or more" if "`var'"=="rooms" & `var'==4
    replace description="No" if "`var'"=="has_elevator" & `var'==0
    replace description="Yes" if "`var'"=="has_elevator" & `var'==1
    forvalues row=1/`=_N' {
        post category ("`var'") (description[`row']) (n[`row']) (100*n[`row']/`denom')
    }
    restore
}
postclose category
preserve
use "`out'/category_counts.dta",clear
save_table "`out'/category_counts"
restore

* Each display bin uses the complete eligible sample as its denominator.
gen double price_k=unit_price/1000
gen double price_bin=min(197.5,5*floor(price_k/5)+2.5)
gen int area_bin=min(495,10*floor(area/10)+5)
local denom=_N
preserve
contract price_bin,freq(n)
gen double pct=100*n/`denom'
save_table "`out'/price_histogram_bins"
twoway bar pct price_bin,barwidth(4.7) color("$g16_blue") lwidth(none) ///
    xlabel(0(50)200,labsize(small)) ylabel(,glcolor(gs14) labsize(small) angle(0)) ///
    xtitle("Unit price (thousand CNY per m{sup:2})",size(small)) ytitle("Eligible sales (%)",size(small)) ///
    title("Panel A  Unit price",size(medsmall)) $g16_base name(hist_price,replace) xsize(4) ysize(3.15)
restore
contract area_bin,freq(n)
gen double pct=100*n/`denom'
save_table "`out'/area_histogram_bins"
twoway bar pct area_bin,barwidth(9.5) color("$g16_blue") lwidth(none) ///
    xlabel(0(100)500,labsize(small)) ylabel(,glcolor(gs14) labsize(small) angle(0)) ///
    xtitle("Gross floor area (m{sup:2})",size(small)) ytitle("Eligible sales (%)",size(small)) ///
    title("Panel B  Floor area",size(medsmall)) $g16_base name(hist_area,replace) xsize(4) ysize(3.15)
graph combine hist_price hist_area, cols(2) graphregion(color(white) margin(zero)) ///
    imargin(1 2 1 1) iscale(1.18) xsize(7.5) ysize(2.95)
save_graph "`section'/figures/figure_03_distributions"
