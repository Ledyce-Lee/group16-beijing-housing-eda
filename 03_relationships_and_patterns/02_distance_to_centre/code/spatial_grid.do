args root section
local out "`section'/results"
use "`root'/01_data_overview_quality/data/mark_clean.dta", clear
merge 1:1 source_row using "`out'/distance_measures.dta", keep(match) keepusing(distance_km) nogen

* The coordinate check supports treating workbook points as BD-09 for the map.
* BD-09 to GCJ-02 formula from https://github.com/wandergis/coordtransform.
gen double bd_x=lon-.0065
gen double bd_y=lat-.006
local x_pi=_pi*3000/180
gen double z=sqrt(bd_x^2+bd_y^2)-.00002*sin(bd_y*`x_pi')
gen double theta=atan(bd_y/bd_x)-.000003*cos(bd_x*`x_pi')
gen double map_lon=z*cos(theta)
gen double map_lat=z*sin(theta)

* Local kilometre grid centred on the same reference point as the distance analysis.
local km_per_degree=6371.0088*_pi/180
gen double east=(map_lon-116.397499)*`km_per_degree'*cos(39.908722*_pi/180)
gen double north=(map_lat-39.908722)*`km_per_degree'
keep if east>=-30 & east<30 & north>=-30 & north<30
postfile grid_coverage byte cell_km int minimum long eligible_sales shown_sales displayed_cells ///
    using "`out'/spatial_grid_coverage.dta", replace
local eligible_sales=_N
foreach cell in 1 2 {
    preserve
    gen int col=floor(east/`cell')
    gen int row=floor(north/`cell')
    contract col row, freq(n)
    foreach minimum in 50 100 {
        quietly summarize n if n>=`minimum', meanonly
        post grid_coverage (`cell') (`minimum') (`eligible_sales') (r(sum)) (r(N))
    }
    restore
}
postclose grid_coverage
preserve
use "`out'/spatial_grid_coverage.dta", clear
gen double shown_share=100*shown_sales/eligible_sales
save_table "`out'/spatial_grid_coverage"
restore

gen double x=floor(east)+.5
gen double y=floor(north)+.5
collapse (count) n=high_price (mean) share=high_price, by(x y)
gen byte band=min(5,1+floor(5*share)) if n>=100
gen double ylo=y-.49
gen double yhi=y+.49
gen double radius=sqrt(x^2+y^2)
replace share=100*share
save_table "`out'/spatial_grid"
keep if n>=100
gen byte ring=1+(radius>=5)+(radius>=15)+(radius>=25)+(radius>=40)
collapse (count) cells=share (p25) p25=share (median) median=share (p75) p75=share, by(ring)
save_table "`out'/spatial_ring_summary"
