* Common helpers for Stata/SE 16. The caller owns sample definitions.
capture program drop save_table
program define save_table
    args target
    save "`target'.dta", replace
    export delimited using "`target'.csv", replace nolabel
end

capture program drop save_graph
program define save_graph
    args target
    graph export "`target'.svg", replace fontface("Times New Roman")
    graph save "`target'.gph", replace
end

capture program drop post_gap
program define post_gap
    args handle key yr
    post `handle' ("`key'") (`yr') (e(N)) (e(N_clust)) ///
        (100*(exp(r(estimate))-1)) (100*(exp(r(lb))-1)) (100*(exp(r(ub))-1))
end

capture program drop add_study_period
program define add_study_period
    args first_year
    if "`first_year'"=="" local first_year 2011
    assert inrange(year,`first_year',2020)
    gen byte study_period=cond(year<2015,1,cond(year<2018,2,3))
    label define study_period 1 "2011–2014" 2 "2015–2017" 3 "2018–2020", replace
    label values study_period study_period
end

set scheme s2mono
graph set window fontface "Times New Roman"
global g16_blue "44 75 104"
global g16_rust "166 98 61"
global g16_base "graphregion(color(white) margin(small)) plotregion(color(white) margin(small))"
global g16_grid "glcolor(gs14) glwidth(vthin) labsize(medium) angle(0)"
global g16_legend "region(lcolor(none) fcolor(none)) size(medium)"
