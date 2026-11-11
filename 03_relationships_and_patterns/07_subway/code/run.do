args root section
local out "`section'/results"
use "`root'/01_data_overview_quality/data/kaggle_clean.dta",clear
keep if model_sample
preserve
keep id year community_id subway
isid id
save "`out'/model_rows.dta", replace
restore
preserve
collapse (count) n=price (median) median_price=price (mean) mean_price=price, by(subway)
save_table "`out'/observed_groups"
restore

postfile effect str18 estimate_id int model_year long n clusters double pct lower upper ///
    using "`out'/subway_effects.dta", replace
regress ln_price i.subway, vce(cluster community_id)
estimates save "`out'/unadjusted.ster", replace
quietly lincom 1.subway
post_gap effect "Unadjusted" 0
regress ln_price i.subway i.year i.district, vce(cluster community_id)
estimates save "`out'/location_year.ster", replace
quietly lincom 1.subway
post_gap effect "Year and district" 0
regress ln_price i.subway i.year i.district c.ln_area i.rooms i.elevator ///
    i.renovationcondition c.age##c.age i.buildingtype, vce(cluster community_id)
estimates save "`out'/with_property.ster", replace
quietly lincom 1.subway
post_gap effect "Property controls" 0
postclose effect

use "`out'/subway_effects.dta",clear
assert lower<=pct & pct<=upper & !missing(pct,lower,upper)
assert n==n[1]
save_table "`out'/subway_effects"
gen byte rank=_n
gen str8 effect_label=string(pct,"%4.1f")+"%"
save_table "`out'/figure_data"
twoway (rcap lower upper rank,horizontal lcolor(gs9) lwidth(medthin)) ///
    (scatter rank pct if rank<3,mcolor("$g16_blue") msymbol(D) msize(medium) ///
        mlabel(effect_label) mlabposition(12) mlabsize(medlarge) mlabcolor("$g16_blue")) ///
    (scatter rank pct if rank==3,mcolor("$g16_rust") msymbol(D) msize(medium) ///
        mlabel(effect_label) mlabposition(12) mlabsize(medlarge) mlabcolor("$g16_rust")), ///
    ylabel(1 "Unadjusted" 2 "Year and district" 3 "Property controls",labsize(large) angle(0) noticks nogrid) ///
    yscale(reverse range(.4 3.45)) xlabel(0(5)35,labsize(large) grid glcolor(gs14) glwidth(vthin)) ///
    xline(0,lcolor(gs9) lpattern(dash)) xtitle("Unit price difference for recorded subway access (%)",size(large)) ///
    ytitle("") legend(off) $g16_base xsize(7.5) ysize(2.55)
save_graph "`section'/figures/figure_11_subway"
