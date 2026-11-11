args root section first_year
local out "`section'/results"
use "`root'/01_data_overview_quality/data/mark_clean.dta",clear
keep if inrange(stories,5,7) & ///
    !missing(community_year,floor_band,has_elevator,age,rooms,building_form,faces_south)
add_study_period `first_year'
bysort community_year: keep if _N>=2
bysort community_year: egen byte min_elev=min(has_elevator)
bysort community_year: egen byte max_elev=max(has_elevator)
gen byte mixed_elevator=min_elev<max_elev
preserve
keep source_row year study_period community_id floor_band has_elevator mixed_elevator
isid source_row
save "`out'/model_rows.dta", replace
restore

local controls "c.ln_area c.age##c.age i.rooms i.stories i.building_form i.faces_south i.reno"
areg ln_price ib3.floor_band##ib0.has_elevator `controls', absorb(community_year) vce(cluster community_id)
estimates save "`out'/main_model.ster", replace
gen byte used=e(sample)
postfile effect str18 estimate_id int model_year long n clusters double pct lower upper ///
    using "`out'/floor_effects.dta", replace
postfile profile byte elevator floor long n double pct lower upper using "`out'/floor_profile.dta", replace
forvalues elevator=0/1 {
    forvalues band=1/5 {
        quietly count if used & has_elevator==`elevator' & floor_band==`band'
        local cell_n=r(N)
        assert `cell_n'>0
        if `band'==3 {
            post profile (`elevator') (`band') (`cell_n') (0) (0) (0)
        }
        else {
            local term "`band'.floor_band"
            if `elevator'==1 local term "`term' + `band'.floor_band#1.has_elevator"
            quietly lincom `term'
            post profile (`elevator') (`band') (`cell_n') ///
                (100*(exp(r(estimate))-1)) (100*(exp(r(lb))-1)) (100*(exp(r(ub))-1))
            if `band'==5 post_gap effect "top_elev`elevator'" 0
        }
    }
}
quietly lincom 5.floor_band#1.has_elevator
post_gap effect "top_ratio" 0

* Test the difference between the two percentage gaps directly.
capture program drop post_floor_pp
program define post_floor_pp
    args handle model
    tempname estimate variance
    quietly nlcom (gap: 100*(exp(_b[5.floor_band]+_b[5.floor_band#1.has_elevator])-exp(_b[5.floor_band])))
    matrix `estimate'=r(b)
    matrix `variance'=r(V)
    local pp=`estimate'[1,1]
    local margin=invttail(e(df_r),.025)*sqrt(`variance'[1,1])
    post `handle' ("`model'") (e(N)) (e(N_clust)) (`pp') (`pp'-`margin') (`pp'+`margin')
end
postfile interaction str18 specification long n clusters double pp lower upper ///
    using "`out'/floor_interaction.dta", replace
post_floor_pp interaction "Main"

* This narrower sample compares community-years with both elevator statuses.
areg ln_price ib3.floor_band##ib0.has_elevator `controls' if mixed_elevator, ///
    absorb(community_year) vce(cluster community_id)
estimates save "`out'/mixed_elevator_model.ster", replace
quietly lincom 5.floor_band
post_gap effect "overlap_no" 0
quietly lincom 5.floor_band + 5.floor_band#1.has_elevator
post_gap effect "overlap_yes" 0
quietly lincom 5.floor_band#1.has_elevator
post_gap effect "overlap_ratio" 0
post_floor_pp interaction "Mixed status"
forvalues period=1/3 {
    local window : word `period' of 2011-2014 2015-2017 2018-2020
    areg ln_price ib3.floor_band##ib0.has_elevator `controls' if study_period==`period', ///
        absorb(community_year) vce(cluster community_id)
    estimates save "`out'/period_`period'.ster", replace
    post_floor_pp interaction "`window'"
}
postclose interaction
postclose effect
postclose profile
keep if used
collapse (count) n=unit_price (mean) high_share=high_price (median) median_price=unit_price, by(has_elevator floor_band)
replace high_share=100*high_share
save_table "`out'/floor_observed"
foreach file in floor_effects floor_interaction floor_profile {
    use "`out'/`file'.dta",clear
    assert !missing(lower,upper) & lower<=upper
    save_table "`out'/`file'"
}

gen double x=floor+cond(elevator==0,-.07,.07)
save_table "`out'/figure_data"
twoway (rcap lower upper x if elevator==0 & floor!=3,lcolor("$g16_blue") lwidth(thin)) ///
    (rcap lower upper x if elevator==1 & floor!=3,lcolor("$g16_rust") lwidth(thin)) ///
    (connected pct x if elevator==0,sort lcolor("$g16_blue") mcolor("$g16_blue") msymbol(O) msize(small)) ///
    (connected pct x if elevator==1,sort lcolor("$g16_rust") mcolor("$g16_rust") msymbol(Dh) msize(small) lpattern(dash)), ///
    xlabel(1 "Bottom" 2 "Low" 3 "Middle" 4 "High" 5 "Top",labsize(medium)) ///
    xscale(range(.75 5.25)) ylabel(,$g16_grid) yline(0,lcolor(gs9) lpattern(dash)) ///
    ytitle("Unit price difference from middle floor (%)",size(medium)) ///
    xtitle("Recorded floor category",size(medium)) ///
    legend(order(3 "No elevator" 4 "Elevator") rows(1) position(6) $g16_legend) ///
    $g16_base xsize(7.5) ysize(3.15)
save_graph "`section'/figures/figure_07_floor_elevator"
