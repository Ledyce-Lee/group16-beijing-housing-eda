* Kaggle is analysed on its own, using the source unit price.
args root kaggle_csv
local section "`root'/01_data_overview_quality"
local out "`section'/results"

import delimited using "`kaggle_csv'", clear varnames(1) stringcols(_all) bindquotes(strict) encoding("UTF-8")
isid id
postfile flow str75 stage long remaining using "`out'/kaggle_flow.dta", replace
post flow ("Kaggle source rows") (_N)
gen int year=year(daily(tradetime,"YMD"))
keep if inrange(year,2011,2017)
post flow ("Transaction years 2011 to 2017") (_N)
destring price square livingroom elevator subway district renovationcondition buildingtype constructiontime, replace force
keep if inrange(price,1000,200000) & inrange(square,10,500)
post flow ("Common area and unit price bounds") (_N)
keep if inlist(subway,0,1) & inrange(district,1,13) & !missing(cid)
post flow ("Usable subway indicator, district and community ID") (_N)

egen long community_id=group(cid)
gen double ln_price=ln(price)
gen double ln_area=ln(square)
gen byte rooms=livingroom if inrange(livingroom,0,10) & livingroom==floor(livingroom)
replace rooms=4 if inrange(rooms,4,10)
gen int age=year-constructiontime if inrange(constructiontime,1900,year)
replace buildingtype=. if !inrange(buildingtype,1,4)
replace renovationcondition=. if !inrange(renovationcondition,1,4)
replace elevator=. if !inlist(elevator,0,1)
gen byte model_sample=!missing(age,buildingtype,rooms,elevator,renovationcondition)
quietly count if model_sample
post flow ("Common cases for all subway models") (r(N))
postclose flow
keep id year cid community_id district price square subway ln_price ln_area rooms age buildingtype renovationcondition elevator model_sample
compress
save "`section'/data/kaggle_clean.dta", replace

use "`out'/kaggle_flow.dta", clear
gen long removed=remaining[_n-1]-remaining if _n>1
save_table "`out'/kaggle_flow"
