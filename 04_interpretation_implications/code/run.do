args root section
local out "`section'/results"
use "`root'/01_data_overview_quality/data/mark_clean.dta",clear
merge 1:1 source_row using "`root'/03_relationships_and_patterns/02_distance_to_centre/results/distance_measures.dta", ///
    keep(match) keepusing(distance_band) nogen
keep if !missing(area_name,community_id,rooms,age,stories,building_form,floor_band,has_elevator,orientation_group)
encode area_name,gen(area_code)
preserve
keep source_row year area_code distance_band
isid source_row
save "`out'/model_rows.dta", replace
restore

postfile results byte stage str56 specification long n double r2 adj_r2 using "`out'/baseline_fit.dta", replace
local common "i.year i.area_code"
local basic "c.ln_area i.rooms c.age##c.age i.stories i.building_form"
local detail "i.floor_band##i.has_elevator i.reno i.orientation_group"
regress ln_price i.year
estimates save "`out'/year.ster", replace
post results (1) ("Year") (e(N)) (e(r2)) (e(r2_a))
regress ln_price `common'
estimates save "`out'/year_area.ster", replace
post results (2) ("Year and area") (e(N)) (e(r2)) (e(r2_a))
regress ln_price `common' i.distance_band
estimates save "`out'/add_distance.ster", replace
post results (3) ("Add distance from Tian'anmen") (e(N)) (e(r2)) (e(r2_a))
regress ln_price `common' i.distance_band `basic' `detail'
estimates save "`out'/add_property_detail.ster", replace
post results (4) ("Add property features") (e(N)) (e(r2)) (e(r2_a))
postclose results
use "`out'/baseline_fit.dta",clear
assert n==n[1] & inrange(r2,0,1)
assert r2>=r2[_n-1] if _n>1
gen double variance_pct=100*r2
gen double increment_pp=variance_pct-variance_pct[_n-1] if _n>1
gen str8 value=string(variance_pct,"%4.1f")+"%"
save_table "`out'/baseline_fit"

twoway (bar variance_pct stage if stage==1,barwidth(.62) color(gs11) lwidth(none)) ///
    (bar variance_pct stage if stage==2,barwidth(.62) color("$g16_rust") lwidth(none)) ///
    (bar variance_pct stage if stage>=3,barwidth(.62) color("$g16_blue") lwidth(none)) ///
    (scatter variance_pct stage,msymbol(none) mlabel(value) mlabposition(12) mlabsize(medlarge) mlabcolor(black)), ///
    xlabel(1 "Sale year" 2 "Add recorded area" 3 "Add distance band" 4 "Add property features", ///
        labsize(medlarge) noticks) ///
    xscale(range(.45 4.55)) ylabel(0(20)100,$g16_grid) yscale(range(0 100)) ///
    ytitle("In-sample log-price variation explained (%)",size(medlarge)) ///
    xtitle("") legend(off) $g16_base xsize(7.5) ysize(2.85)
save_graph "`section'/figures/figure_12_baseline_fit"
