args section target height
local out "`section'/results"
import delimited using "`out'/boundary_lines.csv", clear numericcols(_all)
tempfile boundaries
save "`boundaries'"
use "`out'/spatial_grid.dta", clear
local cells=_N
set obs `=`cells'+181'
gen double theta=(_n-`cells'-1)*_pi/90 if _n>`cells'
foreach r in 15 25 {
    gen double ring_x`r'=`r'*cos(theta)
    gen double ring_y`r'=`r'*sin(theta)
}
append using "`boundaries'"

twoway (line by bx if layer==1, cmissing(n) lcolor("94 103 110") lwidth(medthin)) ///
    (rbar ylo yhi x if band==1, barwidth(.98) color("218 232 240%82") lwidth(none)) ///
    (rbar ylo yhi x if band==2, barwidth(.98) color("186 210 225%82") lwidth(none)) ///
    (rbar ylo yhi x if band==3, barwidth(.98) color("141 177 200%82") lwidth(none)) ///
    (rbar ylo yhi x if band==4, barwidth(.98) color("90 137 167%82") lwidth(none)) ///
    (rbar ylo yhi x if band==5, barwidth(.98) color("$g16_blue%82") lwidth(none)) ///
    (line by bx if layer==1, cmissing(n) lcolor("63 74 83%72") lwidth(vthin)) ///
    (line ring_y15 ring_x15 if !missing(theta), lcolor(gs7%75) lpattern(dash) lwidth(thin)) ///
    (line ring_y25 ring_x25 if !missing(theta), lcolor(gs7%75) lpattern(dash) lwidth(thin)) ///
    (line by bx if layer==2, cmissing(n) lcolor("84 94 103") lpattern(solid) lwidth(medthin)) ///
    (line by bx if layer==3, lcolor("$g16_rust") lpattern(solid) lwidth(medium)) ///
    (scatteri 0 0, mcolor("$g16_rust") msymbol(D) msize(medsmall)) ///
    (pci -27 -27 -27 -22, lcolor(black) lwidth(medthick)), ///
    text(33 0 "Detailed view with 1 km cells", size(4.1)) ///
    text(33 57 "Beijing municipality", size(4.1)) ///
    text(-29 57 "Box marks the detailed view", size(3.35) color(gs5)) ///
    text(26 -27 "N {&uarr}", size(3.65)) text(-29 -24.5 "5 km", size(3.15)) ///
    text(13 -14 "Haidian", size(3.45) box bcolor(white%90) lcolor(none) margin(tiny)) ///
    text(8 14 "Chaoyang", size(3.45) box bcolor(white%90) lcolor(none) margin(tiny)) ///
    text(-8 -11 "Fengtai", size(3.45) box bcolor(white%90) lcolor(none) margin(tiny)) ///
    text(-14 23 "Tongzhou", size(3.45) box bcolor(white%90) lcolor(none) margin(tiny)) ///
    text(1 1.5 "Tian'anmen", place(e) size(3.5) box bcolor(white%90) lcolor(none) margin(tiny)) ///
    text(8 51 "Yanqing", size(2.95)) text(7.5 67.5 "Miyun", size(2.95)) ///
    text(-14 44.5 "Fangshan", size(2.95)) ///
    xscale(range(-32 80) off) yscale(range(-33 36) off) xlabel(none) ylabel(none) aspectratio(.616) ///
    legend(order(2 "<20%" 3 "20–<40%" 4 "40–<60%" 5 "60–<80%" 6 "80–100%") ///
        size(3.7) rows(1) position(6) region(lcolor(none))) ///
    graphregion(color(white) margin(small)) plotregion(color(white) margin(zero)) xsize(10) ysize(`height')
graph export "`target'", replace fontface("Times New Roman")
