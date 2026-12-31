* Figure 3. Reassign XQ status and re-estimate the regression 1,000 times.
permute mm12 beta = _b[mm12] se = _se[mm12] df=e(df_m), reps(1000) saving("$work/placebo_results0104.dta", replace): reghdfe cesd8 mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus , absorb(year provcd) vce(robust)

* Compare the placebo coefficients with zero and the baseline estimate in Table 2.
use "$work/placebo_results0104.dta", clear
dpplot beta, xline(0.118, lc(black*0.5) lp(dash)) xline(0, lc(black*0.5) lp(solid)) ylabel(0(2)10) xtitle("Placebo Effect") ytitle("Density") note("") caption("") graphregion(fcolor(white))
graph export "$out/Figure3.png", name(Graph) replace width(1882) height(1369)
gen draw = _n
export delimited draw beta se df using "$out/Figure3.csv", replace
