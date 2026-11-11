args root section first_year
local out "`section'/results"
use "`root'/01_data_overview_quality/data/mark_clean.dta", clear

postfile sample str78 stage long n using "`out'/sample_flow.dta", replace
post sample ("Eligible Mark sales in 2011 to 2020") (_N)
add_study_period `first_year'
egen long business_year=group(district business year) if !inlist(business,"","暂无数据","未知")
keep if !missing(business_year,community_id,age,rooms,stories,building_form,orientation_group,floor_band,has_elevator)
post sample ("Usable construction year, submarket and model covariates") (_N)
gen byte age_band=1+(age>=10)+(age>=20)+(age>=30)+(age>=40)
label define age_band 1 "0–9 years" 2 "10–19 years" 3 "20–29 years" 4 "30–39 years" 5 "40 years or more"
label values age_band age_band
bysort business_year: egen byte has_reference=max(age_band==2)
bysort business_year: egen byte has_comparator=max(age_band==4)
keep if has_reference & has_comparator
post sample ("Business-area-years with ages 10–19 and 30–39") (_N)
postclose sample
preserve
keep source_row year study_period community_id business_year age age_band
isid source_row
save "`out'/model_rows.dta", replace
restore
preserve
collapse (count) n=unit_price (median) median_price=unit_price (mean) high_share=high_price, by(age_band)
replace high_share=100*high_share
save_table "`out'/observed_groups"
restore

postfile effects str14 specification byte age_band long n clusters double pct lower upper ///
    using "`out'/age_effects.dta", replace
local covariates "c.ln_area i.rooms i.stories i.building_form i.floor_band##i.has_elevator i.orientation_group i.reno"
foreach spec in raw location adjusted {
    if "`spec'"=="raw" {
        regress ln_price ib2.age_band, vce(cluster community_id)
    }
    else if "`spec'"=="location" {
        areg ln_price ib2.age_band, absorb(business_year) vce(cluster community_id)
    }
    else {
        areg ln_price ib2.age_band `covariates', absorb(business_year) vce(cluster community_id)
    }
    estimates save "`out'/`spec'.ster", replace
    forvalues band=1/5 {
        if `band'==2 {
            post effects ("`spec'") (2) (e(N)) (e(N_clust)) (0) (0) (0)
        }
        else {
            quietly lincom `band'.age_band
            post effects ("`spec'") (`band') (e(N)) (e(N_clust)) ///
                (100*(exp(r(estimate))-1)) (100*(exp(r(lb))-1)) (100*(exp(r(ub))-1))
        }
    }
}
postclose effects

postfile windows str18 estimate_id int model_year long n clusters double pct lower upper ///
    using "`out'/age_period_effects.dta", replace
forvalues period=1/3 {
    local first_year : word `period' of 2011 2015 2018
    areg ln_price ib2.age_band `covariates' if study_period==`period', ///
        absorb(business_year) vce(cluster community_id)
    estimates save "`out'/adjusted_`first_year'.ster", replace
    quietly lincom 4.age_band
    post_gap windows "age_30_to_39" `first_year'
}
postclose windows
use "`out'/age_period_effects.dta",clear
save_table "`out'/age_period_effects"

use "`out'/sample_flow.dta",clear
save_table "`out'/sample_flow"
use "`out'/age_effects.dta",clear
assert lower<=pct & pct<=upper & !missing(pct,lower,upper)
save_table "`out'/age_effects"
keep if inlist(specification,"raw","adjusted")
gen double position=age_band+cond(specification=="raw",-.11,.11)
save_table "`out'/figure_data"
twoway (rcap lower upper position if specification=="raw" & age_band!=2, horizontal lcolor("$g16_rust") lwidth(thin)) ///
    (rcap lower upper position if specification=="adjusted" & age_band!=2, horizontal lcolor("$g16_blue") lwidth(thin)) ///
    (scatter position pct if specification=="raw",mcolor("$g16_rust") msymbol(Dh) msize(medsmall)) ///
    (scatter position pct if specification=="adjusted",mcolor("$g16_blue") msymbol(O) msize(medsmall)), ///
    ylabel(1 "0–9 years" 2 "10–19 years (reference)" 3 "20–29 years" 4 "30–39 years" ///
        5 "40 years or more",labsize(medsmall) angle(0) noticks nogrid) ///
    yscale(reverse range(.65 5.35)) xlabel(,labsize(medsmall) grid glcolor(gs14)) ///
    xline(0,lcolor(gs9) lpattern(dash)) ytitle("") ///
    xtitle("Unit price difference from ages 10–19 (%)",size(medsmall)) ///
    legend(order(3 "Unadjusted" 4 "Within business area and year, with controls") rows(1) position(6) ///
        region(lcolor(none) fcolor(none)) size(medsmall)) $g16_base xsize(7.5) ysize(3.05)
save_graph "`section'/figures/figure_10_building_age"
