* Figure 4. Plot mean CESD-8 in six-year marriage duration groups.
use "$work/main.dta", clear
drop if p_age < 16
drop if missing(cesd8)
keep if mm12 != .
gen duration = year - marriageyear if !missing(year,marriageyear)
replace duration = . if duration < 0

local oldscheme "`c(scheme)'"
set scheme s2color
preserve
keep if marriageyear > 1980

gen duration_bin = floor(duration/6)*6
collapse (mean) cesd8, by(duration_bin mm12 gender)

* Female: gender == 0
twoway ///
    (line cesd8 duration_bin if mm12 == 1 & gender == 0, sort lwidth(medthick)) ///
    (line cesd8 duration_bin if mm12 == 0 & gender == 0, sort lpattern(dash) lwidth(medthick)), ///
    legend(off) ///
    xtitle("Marriage duration") ///
    ytitle("") ///
    xlabel(, labsize(small)) ///
    ylabel(5(1)7, noticks nogrid) ///
    yscale(range(5 7)) ///
    title("Female") ///
    graphregion(color(white)) ///
    plotregion(color(white)) ///
    bgcolor(white) ///
    name(g_female, replace)

* Male: gender == 1
twoway ///
    (line cesd8 duration_bin if mm12 == 1 & gender == 1, sort lwidth(medthick)) ///
    (line cesd8 duration_bin if mm12 == 0 & gender == 1, sort lpattern(dash) lwidth(medthick)), ///
    legend(off) ///
    xtitle("Marriage duration") ///
    ytitle("") ///
    xlabel(, labsize(small)) ///
    ylabel(5(1)7, noticks nogrid) ///
    yscale(range(5 7)) ///
    title("Male") ///
    graphregion(color(white)) ///
    plotregion(color(white)) ///
    bgcolor(white) ///
    name(g_male, replace)

tempfile bysex
gen str7 sample = cond(gender==0, "Female", "Male")
drop gender
save `bysex'

restore

preserve
keep if marriageyear > 1980

gen duration_bin = floor(duration/6)*6
collapse (mean) cesd8, by(duration_bin mm12)

* Overall
twoway ///
    (line cesd8 duration_bin if mm12 == 1, sort lwidth(medthick)) ///
    (line cesd8 duration_bin if mm12 == 0, sort lpattern(dash) lwidth(medthick)), ///
    legend(order(1 "XiangQin" 2 "Non-XiangQin") pos(6) ring(0) cols(1)) ///
    xtitle("Marriage duration") ///
    ytitle("CESD8") ///
    xlabel(, labsize(small)) ///
    ylabel(5(1)7, angle(horizontal)) ///
    yscale(range(5 7)) ///
    title("Overall") ///
    graphregion(color(white)) ///
    plotregion(color(white)) ///
    bgcolor(white) ///
    name(g_all, replace)

gen str7 sample = "Overall"
append using `bysex'
order sample mm12 duration_bin cesd8
sort sample mm12 duration_bin
export delimited if !missing(duration_bin) using "$out/Figure4.csv", replace nolabel

restore

graph combine g_all g_female g_male, name(g_duration, replace) ///
    rows(1) ///
    ycommon ///
    imargin(small) ///
    xsize(15) ysize(6.5) ///
    graphregion(color(white))
graph export "$out/Figure4.png", name(g_duration) width(3183) height(1379) replace
set scheme `oldscheme'

* Table 8, column (1). Estimate how the XQ gap changes with marriage duration.
* As in allcode.do, the 60-year category includes missing durations.
replace duration = 60 if duration >= 60
gen mm_dura = mm12*duration if !missing(mm12) & !missing(duration)
local controls female p_age urban work p_incomelevel p_socialstatus
local fe absorb(year provcd) cluster(couple_id)
label variable mm12 "XQ"
label variable mm_dura "XQ × duration"
label variable duration "Duration"
reghdfe cesd8 mm12 mm_dura duration `controls', `fe'
outreg2 using "$work/Table8.txt", replace nonotes label ///
    title("Table 8: Dynamic Effect Regressions") ctitle("Full sample", "All years") ///
    keep(mm12 mm_dura duration) dec(3) rdec(3) ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes)

* Table 8, columns (2)-(4). Estimate the mismatch gradient for years 0-25, pooled and by channel.
gen mis_dura = unob_mismatch*duration if !missing(unob_mismatch) & !missing(duration)
label variable unob_mismatch "Unobservable mismatch"
label variable mis_dura "Unobservable mismatch × duration"
reghdfe cesd8 unob_mismatch mis_dura duration `controls' if inrange(duration,0,25), `fe'
outreg2 using "$work/Table8.txt", append label nonotes ///
    ctitle("Pooled", "0–25 years") keep(duration unob_mismatch mis_dura) ///
    dec(3) rdec(3) addtext(Controls, Yes, Year FE, Yes, Province FE, Yes)

* Save the two channel-specific models for Figure 6.
reghdfe cesd8 unob_mismatch mis_dura duration `controls' if mm12 == 1 & duration <= 25, `fe'
est store dur3
outreg2 using "$work/Table8.txt", append label nonotes ///
    ctitle("XQ", "0–25 years") keep(duration unob_mismatch mis_dura) ///
    dec(3) rdec(3) addtext(Controls, Yes, Year FE, Yes, Province FE, Yes)

reghdfe cesd8 unob_mismatch mis_dura duration `controls' if mm12 == 0 & duration <= 25, `fe'
est store dur4
outreg2 using "$work/Table8.txt", append label nonotes ///
    ctitle("Non-XQ", "0–25 years") keep(duration unob_mismatch mis_dura) ///
    dec(3) rdec(3) addtext(Controls, Yes, Year FE, Yes, Province FE, Yes)

* Test whether the mismatch slopes in columns (3) and (4) differ.
reghdfe cesd8 i.mm12##c.(unob_mismatch mis_dura duration `controls') ///
    if inrange(duration,0,25), absorb(mm12#provcd mm12#year) vce(cluster couple_id)
lincom 1.mm12#c.mis_dura

* Figure 5. Compute the XQ gap at each duration using the model in column (1).
reghdfe cesd8 i.mm12##c.duration `controls', `fe'
margins, dydx(mm12) at(duration=(0(1)25)) level(90) saving("$work/margins5.dta", replace)

use "$work/margins5.dta", clear
rename (_at2 _margin _se_margin _ci_lb _ci_ub) (duration coef se lo hi)
keep duration coef se lo hi
order duration coef se lo hi
gen series = "XiangQin effect"
sort duration
export delimited using "$out/Figure5.csv", replace nolabel

* Figure 5. Six evenly spaced grid lines around the 90% confidence band.
quietly summarize lo, meanonly
local low = r(min)
quietly summarize hi, meanonly
local span = r(max) - `low'
local low = `low' - .16*`span'
local step = 1.32*`span'/5
local high = `low' + 5*`step'

twoway ///
    (rarea hi lo duration, sort color("232 241 249") fintensity(100)) ///
    (line coef duration, lcolor("31 78 121") lwidth(.65)) ///
    (scatter coef duration if mod(duration,5)==0, msymbol(O) msize(1.45) mcolor("31 78 121")), ///
    title("Dynamic Effect of XiangQin", size(5.43) color("30 30 30") span margin(1.35 0 0 0)) ///
    subtitle("Effect on CESD-8", size(3.15) color("30 30 30") pos(11) margin(0 0 2.85 2.55)) ///
    ytitle("") xtitle("Marriage duration", size(3.15) margin(t=1 b=0)) ///
    yline(`low'(`step')`high', lcolor("220 228 232") lwidth(.2)) ///
    yline(0, lcolor(gs8) lwidth(.3)) ///
    ylabel(`low'(`step')`high', format(%5.2f) labsize(2.6) angle(horizontal) noticks labgap(1.6) nogrid) ///
    xlabel(0(5)25, labsize(2.6) labgap(1.6) tlength(1.2) tlwidth(.3)) ///
    yscale(titlegap(0) outergap(0) noextend lwidth(.4) lcolor("30 30 30")) ///
    xscale(outergap(1.2) noextend lwidth(.4) lcolor("30 30 30")) ///
    legend(order(2 "XiangQin effect") pos(7) rows(1) size(2.6) symxsize(8.5) keygap(2) ///
        region(lstyle(none) margin(zero)) bmargin(2.8 0 0 .4)) ///
    graphregion(color(white) margin(l-4.45 r=1.52 t-3.9 b-4)) plotregion(color(white) margin(zero)) ///
    xsize(10.61) ysize(5.9) scheme(s1color) name(xq_margin, replace)
graph export "$out/Figure5.png", name(xq_margin) width(3183) height(1770) replace

* Figure 6. Combine the mismatch coefficient and interaction at each duration.
* The two regressions in columns (3) and (4) supply the couple-clustered standard errors.
tempfile split_dynamic_results
tempname posth
postfile `posth' duration group double(coef se ci_low ci_high) using `split_dynamic_results', replace
forvalues d = 0/25 {
    quietly estimates restore dur3
    quietly lincom unob_mismatch + `d' * mis_dura, level(90)
    post `posth' (`d') (1) (r(estimate)) (r(se)) (r(lb)) (r(ub))

    quietly estimates restore dur4
    quietly lincom unob_mismatch + `d' * mis_dura, level(90)
    post `posth' (`d') (0) (r(estimate)) (r(se)) (r(lb)) (r(ub))
}
postclose `posth'
use `split_dynamic_results', clear
label define split_group 0 "Non-XiangQin" 1 "XiangQin", replace
label values group split_group
decode group, gen(series)
export delimited using "$out/Figure6.csv", replace

twoway ///
    (rarea ci_high ci_low duration if group == 0, sort color("215 228 241") fintensity(100) lwidth(none)) ///
    (rarea ci_high ci_low duration if group == 1, sort color("238 216 218") fintensity(100) lwidth(none)) ///
    (pci .25 0 .25 25 .5 0 .5 25 .75 0 .75 25 1 0 1 25 1.25 0 1.25 25 1.5 0 1.5 25, ///
        lcolor("220 226 232") lwidth(.18)) ///
    (line coef duration if group == 0, sort lcolor("31 78 121") lwidth(.4)) ///
    (line coef duration if group == 1, sort lcolor("154 52 58") lwidth(.4)) ///
    (scatter coef duration if group == 0 & mod(duration,5)==0, mcolor("31 78 121") msize(.88)) ///
    (scatter coef duration if group == 1 & mod(duration,5)==0, mcolor("154 52 58") msize(.88)), ///
    xlabel(0(5)25, labsize(3.05) tlength(.8) labgap(1.1) nogrid) ///
    ylabel(.25 "0.25" .5 "0.5" .75 "0.75" 1 "1" 1.25 "1.25" 1.5 "1.5", ///
        angle(horizontal) labsize(3.05) noticks labgap(1.9) nogrid) ///
    yscale(titlegap(0) range(.2 1.7) lcolor("35 35 35") lwidth(.28)) ///
    xscale(lcolor("35 35 35") lwidth(.28)) ///
    xtitle("Marriage duration", size(3.6) margin(t=3)) ///
    ytitle("Effect of unobservable mismatch on CESD-8", size(3.6) margin(zero)) ///
    legend(order(4 "Non-XiangQin" 5 "XiangQin") rows(1) size(3.25) ///
        symxsize(12) keygap(2.2) colgap(1.5) region(lcolor(none) margin(zero)) margin(zero) bmargin(t=4.2 l=0 b=0 r=2)) ///
    graphregion(color(white) margin(l=2.5 r=9.45 t=7.1 b=5.7)) plotregion(margin(zero) lcolor(none)) ///
    xsize(7.5) ysize(5.25) scheme(s1color) name(split_margin, replace)
graph export "$out/Figure6.png", name(split_margin) width(3000) height(2100) replace
