* Figure 1. Estimate the XQ gap in each standardized spousal difference.
* These regressions precede the restriction to nonmissing CESD-8.
use "$work/main.dta", clear
postfile components str30 variable double(coef se n lo hi) using "$work/components.dta", replace
foreach x in hsdiff_cv age_diff_cv sos_diff_cv hukou_diff_cv intel_diff_cv ///
             exercise_diff_cv trust_diff_cv confidence_diff_cv incdiff_cv {
    reghdfe `x' mm12 female health_condi work, absorb(year provcd) vce(cluster couple_id)
    post components ("`x'") (_b[mm12]) (_se[mm12]) (e(N)) ///
        (_b[mm12]-1.645*_se[mm12]) (_b[mm12]+1.645*_se[mm12])
}
postclose components
use "$work/components.dta", clear
format coef se lo hi %23.16g
export delimited using "$out/Figure1.csv", replace datafmt

* Plot the nine 90% confidence intervals in the manuscript order.
gen byte row = .
replace row = 5 if variable == "hukou_diff_cv"
replace row = 4 if variable == "exercise_diff_cv"
replace row = 3 if variable == "hsdiff_cv"
replace row = 2 if variable == "age_diff_cv"
replace row = 1 if variable == "incdiff_cv"
replace row = 9 if variable == "intel_diff_cv"
replace row = 8 if variable == "confidence_diff_cv"
replace row = 7 if variable == "sos_diff_cv"
replace row = 6 if variable == "trust_diff_cv"

gen label = strtrim(string(coef,"%8.3f"))
* Keep labels next to zero clear of the reference line.
gen label_x = cond(inrange(hi,-.035,0), 0, hi)

local axes xlabel(-.2 "-0.20" -.1 "-0.10" 0 "0" .1 "0.10", ///
        noticks labgap(2) labsize(3.35) grid glcolor("226 232 236") glwidth(vthin)) ///
    xscale(range(-.25 .17)) xline(0, lcolor(gs8) lwidth(medthin)) ///
    xtitle("Coefficient on XiangQin", size(3.2) color(gs5) margin(t=1.7)) ytitle("") ///
    legend(off) plotregion(color(white) margin(zero))

twoway ///
    (rspike lo hi row, horizontal lcolor("32 81 125") lwidth(thick)) ///
    (scatter row coef, msymbol(O) msize(large) mcolor("32 81 125")) ///
    (scatter row label_x, msymbol(none) mlabel(label) mlabcolor(black) mlabsize(2.7) mlabgap(.6)) ///
    if row <= 5, ///
    ylabel(5 "Hukou" 4 "Exercise" 3 "High school" 2 "Age" 1 "Income group", ///
        angle(horizontal) labgap(2) labsize(3.35) noticks nogrid) yscale(range(.5 5.5) noline) ///
    title("Observable characteristics", size(5) color(black) margin(b=3)) ///
    graphregion(color(white) margin(l=9 r=1.5 t=5 b=5)) ///
    `axes' name(g_obs, replace)

twoway ///
    (rspike lo hi row, horizontal lcolor("153 57 59") lwidth(thick)) ///
    (scatter row coef, msymbol(O) msize(large) mcolor("153 57 59")) ///
    (scatter row label_x, msymbol(none) mlabel(label) mlabcolor(black) mlabsize(2.7) mlabgap(.6)) ///
    if row > 5, ///
    ylabel(9 "Intelligence" 8 "Future confidence" 7 "Social status" 6 "Trust", ///
        angle(horizontal) labgap(2) labsize(3.35) noticks nogrid) yscale(range(5.5 9.5) noline) ///
    title("Unobservable characteristics", size(5) color(black) margin(b=3)) ///
    graphregion(color(white) margin(l=2.3 r=1.5 t=5 b=5)) ///
    `axes' name(g_unobs, replace)

graph combine g_obs g_unobs, name(mismatch, replace) rows(1) ///
    xsize(11) ysize(4.9) graphregion(color(white) margin(l=6 r=7 t=3 b=3))
graph export "$out/Figure1.png", name(mismatch) replace width(2200) height(980)
