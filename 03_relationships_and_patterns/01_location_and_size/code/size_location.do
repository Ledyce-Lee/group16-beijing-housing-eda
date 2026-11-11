args root section
local out "`section'/results"
use "`root'/01_data_overview_quality/data/mark_clean.dta", clear
keep if area<60 | area>=120
gen byte small=area<60
merge 1:1 source_row using "`root'/03_relationships_and_patterns/02_distance_to_centre/results/distance_measures.dta", ///
    keep(match) keepusing(distance_band) nogen
gen byte near=distance_band<=2
preserve
collapse (count) n=near (mean) near_share=near, by(small)
replace near_share=100*near_share
save_table "`out'/size_central_share"
restore

keep if !missing(community_year,rooms,age,stories,building_form,floor_band,has_elevator,orientation_group)
bysort community_year (small): keep if small[1]!=small[_N]
preserve
keep source_row year community_year rooms small near
isid source_row
save "`out'/size_matched_sales.dta", replace
collapse (count) n=near (mean) near_share=near, by(small)
replace near_share=100*near_share
save_table "`out'/size_matched_central_share"
restore
local matched_n=_N
local features "c.age##c.age i.stories i.building_form i.floor_band##i.has_elevator i.orientation_group i.reno"
postfile size_models str30 estimate_id int model_year long n clusters double pct lower upper ///
    using "`out'/size_adjusted.dta", replace
regress ln_price i.small i.year, vce(cluster community_id)
quietly lincom 1.small
post_gap size_models "Sale year" 0
estimates save "`out'/size_year.ster", replace
regress ln_price i.small i.year i.distance_band, vce(cluster community_id)
quietly lincom 1.small
post_gap size_models "Add distance bands" 0
estimates save "`out'/size_distance.ster", replace
areg ln_price i.small, absorb(community_year) vce(cluster community_id)
quietly lincom 1.small
post_gap size_models "Within community and year" 0
estimates save "`out'/size_community_year.ster", replace
areg ln_price i.small i.rooms `features', absorb(community_year) vce(cluster community_id)
quietly lincom 1.small
post_gap size_models "Add property controls" 0
estimates save "`out'/size_property.ster", replace

egen long community_year_rooms=group(community_year rooms)
bysort community_year_rooms (small): keep if small[1]!=small[_N]
areg ln_price i.small `features', absorb(community_year_rooms) vce(cluster community_id)
quietly lincom 1.small
post_gap size_models "Same bedroom group" 0
estimates save "`out'/size_bedroom_overlap.ster", replace
postclose size_models
use "`out'/size_adjusted.dta", clear
assert n==`matched_n' in 1/4
assert lower<=pct & pct<=upper
gen byte stage=_n
save_table "`out'/size_adjusted"
