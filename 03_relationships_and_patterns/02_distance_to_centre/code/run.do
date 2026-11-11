args root section
local out "`section'/results"
use "`root'/01_data_overview_quality/data/mark_clean.dta",clear

* Amap geocoding documentation, Tian'anmen example, longitude and latitude.
* https://lbs.amap.com/api/webservice/guide/api/georegeo
local centre_lon=116.397499
local centre_lat=39.908722
local rad=_pi/180
keep if inrange(lon,115,118) & inrange(lat,38,42)
gen double h = sin((lat-`centre_lat')*`rad'/2)^2 + ///
    cos(lat*`rad')*cos(`centre_lat'*`rad')*sin((lon-`centre_lon')*`rad'/2)^2
gen double distance_km=2*6371.0088*asin(sqrt(min(1,max(0,h))))
gen byte distance_band=1+(distance_km>=5)+(distance_km>=15)+(distance_km>=25)+(distance_km>=40)
assert inrange(distance_band,1,5) & !missing(distance_km)
label variable distance_km "Approximate straight-line km from Tian'anmen"
label define distances 1 "Below 5 km" 2 "5 to under 15 km" 3 "15 to under 25 km" ///
    4 "25 to under 40 km" 5 "40 km or more"
label values distance_band distances
preserve
keep source_row distance_km distance_band
sort source_row
isid source_row
save "`out'/distance_measures.dta", replace
restore

egen long recorded_area_year=group(area_name year)
keep if !missing(recorded_area_year,community_id,rooms,age,stories,building_form, ///
    floor_band,has_elevator,orientation_group)
preserve
keep source_row year community_id recorded_area_year distance_km distance_band
isid source_row
save "`out'/city_model_rows.dta", replace
restore
preserve
collapse (count) n=unit_price (mean) high_share=high_price (median) median_price=unit_price,by(distance_band)
replace high_share=100*high_share
save_table "`out'/observed_bands"
restore

local controls "c.ln_area i.rooms c.age##c.age i.stories i.building_form i.floor_band##i.has_elevator i.reno i.orientation_group"
postfile city byte distance_band long n clusters double pct lower upper using "`out'/citywide_effects.dta", replace
regress ln_price ib2.distance_band i.year `controls', vce(cluster community_id)
estimates save "`out'/citywide_year_property.ster", replace
forvalues band=1/5 {
    if `band'==2 {
        post city (2) (e(N)) (e(N_clust)) (0) (0) (0)
    }
    else {
        quietly lincom `band'.distance_band
        post city (`band') (e(N)) (e(N_clust)) ///
            (100*(exp(r(estimate))-1)) (100*(exp(r(lb))-1)) (100*(exp(r(ub))-1))
    }
}
postclose city

* For the local comparison, each area-year must contain sales in both bands.
keep if inlist(distance_band,2,3)
gen byte farther=distance_band==3
bysort recorded_area_year: egen byte nearest=min(farther)
bysort recorded_area_year: egen byte farthest=max(farther)
keep if nearest==0 & farthest==1
drop nearest farthest
preserve
keep source_row year community_id recorded_area_year distance_km farther
isid source_row
save "`out'/local_model_rows.dta", replace
restore

postfile localgap str25 estimate_id int model_year long n clusters double pct lower upper ///
    using "`out'/local_effects.dta", replace
regress ln_price i.farther i.year `controls', vce(cluster community_id)
estimates save "`out'/overlap_year_property.ster", replace
quietly lincom 1.farther
post_gap localgap "Year and property" 0
areg ln_price i.farther `controls', absorb(recorded_area_year) vce(cluster community_id)
estimates save "`out'/overlap_area_year_property.ster", replace
quietly lincom 1.farther
post_gap localgap "Area-year and property" 0

* Coordinates are approximate. Verify the local comparison away from cutoffs.
keep if abs(distance_km-5)>1 & abs(distance_km-15)>1 & abs(distance_km-25)>1
bysort recorded_area_year: egen byte nearest=min(farther)
bysort recorded_area_year: egen byte farthest=max(farther)
keep if nearest==0 & farthest==1
areg ln_price i.farther `controls', absorb(recorded_area_year) vce(cluster community_id)
estimates save "`out'/overlap_away_from_boundaries.ster", replace
quietly lincom 1.farther
post_gap localgap "Away from cutoffs" 0
postclose localgap
preserve
keep source_row year community_id recorded_area_year distance_km farther
isid source_row
save "`out'/boundary_check_rows.dta", replace
restore

use "`out'/citywide_effects.dta",clear
assert lower<=pct & pct<=upper & !missing(pct,lower,upper)
save_table "`out'/citywide_effects"
twoway (rcap lower upper distance_band,horizontal lcolor(gs9) lwidth(thin)) ///
    (scatter distance_band pct,mcolor("$g16_blue") msymbol(O) msize(medium)), ///
    ylabel(1 "<5" 2 "5–<15" 3 "15–<25" 4 "25–<40" 5 "40+",angle(0) labsize(small) noticks nogrid) ///
    yscale(reverse range(.5 5.5)) xscale(range(-80 60)) ///
    xlabel(-80(40)40,labsize(small) grid glcolor(gs14)) xline(0,lcolor(gs9) lpattern(dash)) ///
    ytitle("Distance from Tian'anmen (km)",size(small)) ///
    xtitle("Unit price difference from 5–<15 km (%)",size(small)) ///
    title("Panel A  All recorded areas",size(medsmall)) legend(off) ///
    $g16_base name(geo_city,replace) xsize(4) ysize(3.2)

use "`out'/local_effects.dta",clear
assert lower<=pct & pct<=upper & !missing(pct,lower,upper)
assert n[1]==n[2]
save_table "`out'/local_effects"
keep if estimate_id!="Away from cutoffs"
gen byte position=_n
save_table "`out'/local_figure_data"
twoway (rcap lower upper position,horizontal lcolor(gs9) lwidth(medthin)) ///
    (scatter position pct if position==1,mcolor("$g16_rust") msymbol(Dh) msize(medium)) ///
    (scatter position pct if position==2,mcolor("$g16_blue") msymbol(O) msize(medium)), ///
    ylabel(1 "Year + property" 2 "Area-year + property",angle(0) labsize(small) noticks nogrid) ///
    yscale(reverse range(.45 2.55)) xscale(range(-45 0)) ///
    xlabel(-40(10)0,labsize(small) grid glcolor(gs14)) xline(0,lcolor(gs9) lpattern(dash)) ///
    ytitle("") xtitle("15–<25 km relative to 5–<15 km (%)",size(small)) ///
    title("Panel B  Same comparison sample",size(medsmall)) legend(off) ///
    $g16_base name(geo_local,replace) xsize(4) ysize(3.2)
graph combine geo_city geo_local, cols(2) graphregion(color(white) margin(zero)) ///
    imargin(1 2 1 1) iscale(1.24) xsize(7.5) ysize(3.05)
save_graph "`section'/figures/figure_06_centre_distance"
