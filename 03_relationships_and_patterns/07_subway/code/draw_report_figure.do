args section out
local tick "labsize(4)"
local xgrid "`tick' grid glcolor(gs14) glwidth(vthin)"
local axis "size(4.1)"
local region "graphregion(color(white) margin(l=2 r=2 b=2 t=2)) plotregion(color(white) margin(small))"
local model_canvas "xsize(10) ysize(4.35) scale(1.12)"
local export `"replace fontface("Times New Roman")"'

* Figure 9. Subway gaps from the supplementary Kaggle sample.
use "`section'/results/figure_data.dta", clear
twoway (rcap lower upper rank, horizontal lcolor(gs9) lwidth(medium)) ///
    (scatter rank pct if rank<3, mcolor("$g16_blue") msymbol(D) msize(medium) ///
        mlabel(effect_label) mlabposition(12) mlabsize(4.7) mlabcolor("$g16_blue")) ///
    (scatter rank pct if rank==3, mcolor("$g16_rust") msymbol(D) msize(medium) ///
        mlabel(effect_label) mlabposition(12) mlabsize(4.7) mlabcolor("$g16_rust")), ///
    ylabel(1 "Unadjusted" 2 "Year and district" 3 "Property controls", `tick' angle(0) noticks nogrid) ///
    yscale(reverse range(.4 3.45)) xlabel(0(5)35, `xgrid') ///
    xline(0, `reference') xtitle("Unit price gap for subway access (%)", `axis') ///
    ytitle("") legend(off) `region' `model_canvas'
graph export "`out'/figure_09_subway.svg", `export'
