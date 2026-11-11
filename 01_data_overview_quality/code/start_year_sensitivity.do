args root baseline
local out "`root'/01_data_overview_quality/results"

capture program drop post_start_year_estimate
program define post_start_year_estimate
    args handle window comparison source metric condition
    quietly use "`source'.dta", clear
    quietly keep if `condition'
    assert _N==1 & !missing(`metric',lower,upper)
    post `handle' ("`comparison'") ("`window'") (n[1]) (`metric'[1]) (lower[1]) (upper[1])
end

tempfile estimates
tempname handle
postfile `handle' str32 comparison str12 window long n double estimate lower upper ///
    using "`estimates'", replace
foreach window in _with2010 _without2010 {
    local sample_root "`root'"
    if "`window'"=="_with2010" local sample_root "`baseline'"
    local topics "`sample_root'/03_relationships_and_patterns"
    post_start_year_estimate `handle' "`window'" "Distance within area and year" ///
        "`topics'/02_distance_to_centre/results/local_effects" pct `"estimate_id=="Area-year and property""'
    post_start_year_estimate `handle' "`window'" "Top-floor gap by elevator status" ///
        "`topics'/03_floor_elevator/results/floor_interaction" pp `"specification=="Main""'
    post_start_year_estimate `handle' "`window'" "Age 30 to 39 vs 10 to 19" ///
        "`topics'/06_building_age/results/age_effects" pct `"specification=="adjusted" & age_band==4"'
}
postclose `handle'
program drop post_start_year_estimate

use "`estimates'", clear
reshape wide n estimate lower upper, i(comparison) j(window) string
gen double change_pp=estimate_without2010-estimate_with2010
gen long removed=n_with2010-n_without2010
assert inrange(removed,0,578)
assert inrange(estimate_with2010,lower_with2010,upper_with2010)
assert inrange(estimate_without2010,lower_without2010,upper_without2010)
save_table "`out'/start_year_model_sensitivity"
