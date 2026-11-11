* Stata/SE 16. Input: lossless CSV extraction of the workbook's 36 columns.
args root mark_csv first_year
if "`first_year'"=="" local first_year 2011
local section "`root'/01_data_overview_quality"
local out "`section'/results"

import delimited using "`mark_csv'", clear varnames(1) stringcols(_all) encoding("UTF-8") bindquotes(strict)
destring source_row, replace
isid source_row
postfile flow str75 stage long remaining using "`out'/mark_flow.dta", replace
post flow ("Workbook transaction rows") (_N)

gen str32 trade_iso = subinstr(ustrtrim(trade_date), ".", "-", .)
gen int year = real(substr(trade_iso,1,4)) if regexm(trade_iso,"^[0-9][0-9][0-9][0-9]-[0-9][0-9]?(-[0-9][0-9]?)?$")
gen int month = real(word(subinstr(trade_iso,"-"," ",.),2))
gen double day = daily(trade_iso,"YMD") if wordcount(subinstr(trade_iso,"-"," ",.))==3
format day %td
gen byte month_only = wordcount(subinstr(trade_iso,"-"," ",.))==2 & inrange(month,1,12) & !missing(year)
gen byte valid_date = inrange(month,1,12) & (month_only | !missing(day))
gen byte baseline_period = inrange(year,2010,2020) & valid_date
gen byte in_period = baseline_period & year>=`first_year'
assert year==real(recorded_year) if baseline_period
quietly count if in_period
post flow ("Valid transaction dates in `first_year' to 2020") (r(N))
gen byte ordinary = ustrtrim(usage)=="普通住宅"
quietly count if in_period & ordinary
post flow ("Ordinary residential use") (r(N))

* Full-row equality is the only duplicate rule. Source row and derived dates
* are excluded from the fingerprint. Do not equate same-month comparable homes.
ds source_row trade_iso year month day month_only valid_date baseline_period in_period ordinary, not
local raw_fields "`r(varlist)'"
compress
bysort `raw_fields' (source_row): gen byte exact_duplicate = _n>1 if baseline_period & ordinary
gen byte ordinary_unique = baseline_period & ordinary & exact_duplicate==0
quietly count if in_period & ordinary_unique
post flow ("Remove identical source rows") (r(N))

gen double total_wan = real(ustrtrim(total_price))
gen double area = real(ustrtrim(gross_area))
gen byte point_price = total_wan>0 & total_wan<.
gen byte range_price = ustrregexm(ustrtrim(total_price),"^[0-9.]+ *[-–—~～至] *[0-9.]+$")
gen byte other_price = !point_price & !range_price
gen byte price_area = point_price & area>0 & area<.
gen double unit_price = round(total_wan*10000/area,.01) if price_area
gen byte area_outside = price_area & !inrange(area,10,500)
gen byte unit_price_outside = price_area & !inrange(unit_price,1000,200000)
gen byte bound_exclusion = area_outside | unit_price_outside
gen byte eligible = price_area & !bound_exclusion
gen byte row = 1

* Apply the same eligibility rules to 2010 for the coverage audit only.
preserve
keep if ordinary_unique & eligible & inrange(year,2010,2011)
gen str40 recorded_area=ustrtrim(district)
contract year recorded_area, freq(n)
bysort year: egen long annual_n=total(n)
by year: egen byte covered_areas=total(recorded_area!="")
by year: egen byte areas_with_100_sales=total(n>=100 & recorded_area!="")
gen double area_share=100*n/annual_n
gsort year -n recorded_area
save_table "`out'/start_year_coverage"
restore

preserve
keep if in_period & ordinary_unique
collapse (sum) ordinary_rows=row point_price range_price other_price price_area eligible month_only ///
    area_outside unit_price_outside bound_exclusion, by(year)
assert ordinary_rows==point_price+range_price+other_price
assert price_area-eligible==bound_exclusion
save_table "`out'/mark_coverage"
restore

preserve
keep if ordinary & valid_date & inrange(year,2021,2023)
gen double dated_point=day if price_area
collapse (sum) ordinary_rows=row price_area (max) last_dated_point=dated_point, by(year)
format last_dated_point %tdCCYY-NN-DD
save_table "`out'/later_workbook_coverage"
restore

gen byte screen = 0
replace screen=1 if !in_period
replace screen=2 if in_period & !ordinary
replace screen=3 if in_period & ordinary & exact_duplicate==1
replace screen=4 if in_period & ordinary_unique & range_price
replace screen=5 if in_period & ordinary_unique & other_price
replace screen=6 if in_period & ordinary_unique & point_price & !price_area
replace screen=7 if in_period & ordinary_unique & bound_exclusion
label define screen 0 "Retained" 1 "Outside date window or invalid date" ///
    2 "Other use" 3 "Exact duplicate" 4 "Price interval" 5 "Other unusable price" ///
    6 "Invalid floor area" 7 "Outside plausibility bounds"
label values screen screen
assert (screen==0)==(in_period & ordinary_unique & eligible)
preserve
keep source_row year month screen exact_duplicate price_area area_outside unit_price_outside
sort source_row
isid source_row
save "`section'/data/mark_screening_ledger.dta", replace
restore

keep if in_period & ordinary_unique & price_area
post flow ("Positive point transaction price and gross floor area") (_N)
keep if eligible
post flow ("Floor area 10 to 500 m2 and unit price CNY 1,000 to 200,000") (_N)
postclose flow
assert !missing(unit_price) & unit_price>0
assert inrange(year,`first_year',2020)
bysort year (unit_price): gen double annual_median = ///
    (unit_price[floor((_N+1)/2)]+unit_price[floor((_N+2)/2)])/2
gen byte high_price = unit_price>annual_median
bysort year: egen long high_n = total(high_price)
by year: assert high_n<=floor(_N/2)
gen double ln_price = ln(unit_price)
gen double ln_area = ln(area)
gen double total_m = total_wan/100

replace district = ustrtrim(district)
gen str22 area_name = ""
replace area_name="Dongcheng" if district=="东城"
replace area_name="Xicheng" if district=="西城"
replace area_name="Chaoyang" if district=="朝阳"
replace area_name="Haidian" if district=="海淀"
replace area_name="Fengtai" if district=="丰台"
replace area_name="Shijingshan" if district=="石景山"
replace area_name="Mentougou" if district=="门头沟"
replace area_name="Fangshan" if district=="房山"
replace area_name="Tongzhou" if district=="通州"
replace area_name="Shunyi" if district=="顺义"
replace area_name="Changping" if district=="昌平"
replace area_name="Daxing" if district=="大兴"
replace area_name="Huairou" if district=="怀柔"
replace area_name="Pinggu" if district=="平谷"
replace area_name="Miyun" if district=="密云"
replace area_name="Yanqing" if district=="延庆"
replace area_name="Yizhuang Development" if district=="亦庄开发区"
tabulate district if missing(area_name), missing

replace business = ustrtrim(business)
replace community = ustrtrim(community)
egen long community_id = group(district business community) if !inlist(community,"","暂无数据","未知") & !missing(area_name)
egen long community_year = group(community_id year)

gen byte rooms = real(ustrregexs(1)) if ustrregexm(layout,"^([0-9]+)室")
replace rooms = . if !inrange(rooms,1,10)
replace rooms = 4 if inrange(rooms,4,10)
gen int construction_year = real(ustrregexs(1)) if ustrregexm(ustrtrim(built),"^([0-9]{4})(年)?$")
replace construction_year = . if !inrange(construction_year,1900,year)
gen int age = year-construction_year

gen byte stories = real(ustrregexs(1)) if ustrregexm(floor,"共([0-9]+)层")
replace stories=. if !inrange(stories,1,80)
gen byte floor_band = .
replace floor_band=1 if ustrregexm(floor,"^底层")
replace floor_band=2 if ustrregexm(floor,"^低楼层")
replace floor_band=3 if ustrregexm(floor,"^中楼层")
replace floor_band=4 if ustrregexm(floor,"^高楼层")
replace floor_band=5 if ustrregexm(floor,"^顶层")
label define floor_band 1 "Bottom" 2 "Low" 3 "Middle" 4 "High" 5 "Top"
label values floor_band floor_band
gen byte has_elevator = 1 if ustrtrim(elevator)=="有"
replace has_elevator=0 if ustrtrim(elevator)=="无"
gen byte reno = 0
replace reno=1 if ustrtrim(renovation)=="简装"
replace reno=2 if ustrtrim(renovation)=="精装"
replace reno=3 if ustrtrim(renovation)=="毛坯"
label define reno 0 "Other or unspecified" 1 "Simple" 2 "Finished" 3 "Unfinished"
label values reno reno
gen byte faces_south = ustrpos(orientation,"南")>0 if ustrregexm(ustrtrim(orientation),"^[东南西北]+$")
gen byte orientation_group = 4 if !missing(faces_south)
replace orientation_group=1 if ustrtrim(orientation)=="北"
replace orientation_group=2 if ustrtrim(orientation)=="南"
replace orientation_group=3 if inlist(ustrtrim(orientation),"南北","北南")
label define orientation_group 1 "North only" 2 "South only" 3 "North and south" 4 "Other recorded directions"
label values orientation_group orientation_group
gen byte building_form = 1 if building_type=="板楼"
replace building_form=2 if building_type=="塔楼"
replace building_form=3 if building_type=="板塔结合"
replace building_form=4 if building_type=="平房"
gen double lon = real(longitude)
gen double lat = real(latitude)
gen byte place_known = !missing(area_name)
gen byte reno_known = inrange(reno,1,3)
gen byte floor_known = !missing(floor_band) & !missing(stories)
gen byte elevator_known = !missing(has_elevator)
gen byte age_known = !missing(age)
gen byte orientation_known = !missing(faces_south)
gen byte layout_known = !missing(rooms)
gen byte building_known = !missing(building_form)
gen byte community_known = !missing(community_id)
gen byte has_geo = inrange(lon,115,118) & inrange(lat,38,42)

preserve
collapse (count) n=unit_price (sum) month_only reno_known floor_known elevator_known age_known ///
    orientation_known layout_known building_known community_known place_known has_geo, by(year)
save_table "`out'/mark_field_coverage"
restore
keep source_row year month day month_only area_name district business community community_id community_year ///
    area total_wan total_m unit_price ln_area ln_price annual_median high_price rooms age construction_year ///
    stories floor_band has_elevator reno faces_south orientation_group orientation building_form lon lat
label variable unit_price "Recorded transaction price per gross square metre (CNY)"
label variable high_price "Above the eligible Mark median in the sale year"
label variable source_row "Original Excel worksheet row"
sort source_row
isid source_row
compress
save "`section'/data/mark_clean.dta", replace

use "`out'/mark_flow.dta", clear
gen long removed=remaining[_n-1]-remaining if _n>1
save_table "`out'/mark_flow"
