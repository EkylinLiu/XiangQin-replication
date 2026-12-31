* Table 3, Tables A1-A2 and Figures 2, A1-A2
* The DID sample follows respondents observed before and after marriage.

use "$data/all1208.dta", clear

* Sample and marriage channel
foreach var of varlist pid - traditional_village {
    capture confirm numeric variable `var'
    if !_rc {
        replace `var' = . if `var' < 0
    }
}

gen female = .
replace female = 1 if gender == 0
replace female = 0 if gender == 1

replace edu = . if edu == 0
replace p_incomelevel = . if p_incomelevel == 79
replace p_socialstatus = . if p_socialstatus == 79

drop if year == 2010

foreach v in howmeet_nowcouple_qea howmeet_nowcouple_eeb {
    replace `v' = . if inlist(`v', -8, -9)
}

egen how = rowmax(howmeet_nowcouple_qea howmeet_nowcouple_eeb)

sort pid year
replace how = . if marriage_condi_now != 2
by pid: replace how = how[_n-1] if missing(how) ///
    & _n > 1 ///
    & marriage_condi_now == 2 ///
    & marriage_condi_now[_n-1] == 2

replace how = . if how < 0

gen byte mm12 = .
replace mm12 = 1 if inlist(how, 5, 7, 8)
replace mm12 = 0 if inlist(how, 1, 2, 3, 4, 6, 9)

* Identify the first observed transition from never married to married.
by pid: gen prev_marriage_status = marriage_condi_now[_n-1]

gen byte enter_1to2 = ///
    marriage_condi_now == 2 ///
    & prev_marriage_status == 1

by pid (year): gen enter_order = sum(enter_1to2)
gen byte first_enter_1to2 = enter_1to2 == 1 & enter_order == 1

gen event_year_tmp = year if first_enter_1to2 == 1
by pid: egen event_year = min(event_year_tmp)

* XQ status is defined from the first observed marriage-entry wave.
gen xq_entry_tmp = mm12 if first_enter_1to2 == 1
by pid: egen xq_entry = max(xq_entry_tmp)

gen byte transition_person = !missing(event_year, xq_entry)
keep if transition_person == 1

* xq = 1 for XiangQin marriages, xq = 0 for non-XiangQin marriages.
gen byte xq = .
replace xq = 1 if transition_person == 1 & xq_entry == 1
replace xq = 0 if transition_person == 1 & xq_entry == 0

gen byte marriage = .
replace marriage = 0 if year < event_year & marriage_condi_now == 1
replace marriage = 1 if year >= event_year & marriage_condi_now == 2
keep if inlist(marriage, 0, 1)

* Require a CESD-8 observation on each side of marriage entry.
gen byte has_cesd = !missing(cesd8)
by pid: egen pre_cesd_obs  = total(has_cesd == 1 & marriage == 0)
by pid: egen post_cesd_obs = total(has_cesd == 1 & marriage == 1)
keep if pre_cesd_obs > 0 & post_cesd_obs > 0

* Keep rows with nonmissing outcome and treatment definitions for estimation.
keep if !missing(cesd8, xq, marriage)

* Table 3, columns (1)-(2). The interaction measures the difference in CESD-8 changes.
local controls female p_age health_condi hs work p_incomelevel p_socialstatus
gen double term = xq * marriage
label variable marriage "Marriage"
label variable term "Marriage × XQ"

reghdfe cesd8 marriage term, absorb(pid year)
outreg2 using "$work/Table3.txt", replace keep(marriage term) label dec(3) rdec(3) nonotes ///
    title("Table 3: DID and PSM-DID Estimates around Marriage Entry") ///
    ctitle(DID) addtext(Controls, No, Year FE, Yes, Individual FE, Yes)

reghdfe cesd8 marriage term `controls', absorb(pid year)
outreg2 using "$work/Table3.txt", append keep(marriage term) label dec(3) rdec(3) nonotes ///
    ctitle(DID) addtext(Controls, Yes, Year FE, Yes, Individual FE, Yes)

* Match at the last complete premarital observation of each person.
local balance_covars female cesd8 p_age urban hs familysize
local bw = 0.02
tempfile psm_pid
preserve
    keep if marriage == 0
    egen byte psm_missing = rowmiss(`balance_covars')
    keep if psm_missing == 0
    sort pid year
    by pid: keep if _n == _N

    * Pooled logit score. Keep this AUC separate from pstest's probit diagnostics.
    quietly logit xq `balance_covars'
    local psm_N = e(N)
    predict double pscore_hat, pr
    quietly roctab xq pscore_hat
    local auc = r(area)

    * Exact matching by gender with common support in each stratum.
    tempvar exact_support exact_weight

    gen byte   `exact_support' = .
    gen double `exact_weight'  = .

    forvalues f = 0/1 {
        quietly psmatch2 xq if female == `f', pscore(pscore_hat) ///
            kernel kerneltype(epan) bwidth(`bw') common
        replace `exact_support' = _support if female == `f'
        replace `exact_weight'  = _weight if female == `f'
    }

    * Combine the two gender-specific matches for the balance tests.
    foreach v in _treated _support _weight _pscore _id _nn _pdif {
        capture drop `v'
    }
    gen byte   _treated = xq
    gen byte   _support = `exact_support'
    gen double _weight  = `exact_weight'

    * Table A2. Sample sizes and matching diagnostics
    quietly count if xq == 1
    local ntreat_all = r(N)

    quietly count if xq == 1 & _support == 1
    local ntreat_on = r(N)

    quietly count if xq == 0
    local ncontrol_all = r(N)

    quietly count if xq == 0 & _support == 1
    local ncontrol_on = r(N)

    quietly count if _support == 1
    local nsupport = r(N)

    * Figure A2 and Table A2 use the same balance test.
    pstest `balance_covars', ///
        both graph ///
        ytitle("") ///
        graphregion(fcolor(white) lcolor(white)) ///
        plotregion(fcolor(white) lcolor(white))
    * Save the pstest balance statistics before they are overwritten.
    local r2_before       = r(r2bef)
    local r2_after        = r(r2aft)

    local p_before        = r(chiprobbef)
    local p_after         = r(chiprobaft)

    local meanbias_before = r(meanbiasbef)
    local meanbias_after  = r(meanbiasaft)

    local medbias_before  = r(medbiasbef)
    local medbias_after   = r(medbiasaft)

    local B_before        = abs(r(Bbef))
    local B_after         = abs(r(Baft))

    local R_before        = r(Rbef)
    local R_after         = r(Raft)
    graph export "$out/FigureA2.png", name(Graph) width(2400) replace

    * Recover LR chi2 before matching.
    quietly probit xq `balance_covars'
    local chi_before = e(chi2)

    * Recover LR chi2 after matching.
    quietly probit xq `balance_covars' ///
        [iw=_weight] ///
        if _support == 1 & _weight > 0

    local chi_after = e(chi2)

    file open diagnostics using "$out/TableA2.csv", write text replace
    file write diagnostics "Table A2: Propensity-Score Matching Diagnostics,," _n
    file write diagnostics ",Before matching,After matching" _n
    file write diagnostics "Panel A: Propensity-score diagnostics,," _n
    file write diagnostics "LR χ2," (string(`chi_before',"%9.2f")) "," (string(`chi_after',"%9.2f")) _n
    file write diagnostics "Joint-test p-value," (string(`p_before',"%9.4f")) "," (string(`p_after',"%9.4f")) _n
    file write diagnostics "Area under ROC curve," (string(`auc',"%9.4f")) ",–" _n
    file write diagnostics "Observations,`psm_N',–" _n
    file write diagnostics "Pseudo-R2," (string(`r2_before',"%9.4f")) "," (string(`r2_after',"%9.4f")) _n
    file write diagnostics "Panel B: Matching and common support,," _n
    file write diagnostics "Matching method,–,Epanechnikov kernel" _n
    file write diagnostics "Bandwidth,–," (string(`bw',"%9.2f")) _n
    file write diagnostics "Treated individuals on support,–,`ntreat_on'/`ntreat_all'" _n
    file write diagnostics "Control individuals on support,–,`ncontrol_on'/`ncontrol_all'" _n
    file write diagnostics "Total individuals on support,–,`nsupport'" _n
    file write diagnostics "Panel C: Overall covariate balance,," _n
    file write diagnostics "Mean standardized bias (%)," ///
        (string(`meanbias_before',"%9.2f")) "," (string(`meanbias_after',"%9.2f")) _n
    file write diagnostics "Median standardized bias (%)," ///
        (string(`medbias_before',"%9.2f")) "," (string(`medbias_after',"%9.2f")) _n
    file write diagnostics "Rubin’s B," (string(`B_before',"%9.2f")) "," (string(`B_after',"%9.2f")) _n
    file write diagnostics "Rubin’s R," (string(`R_before',"%9.2f")) "," (string(`R_after',"%9.2f")) _n
    file close diagnostics

    * Table A1. Standardize both differences using the unmatched variances.
    file open balance using "$out/TableA1.csv", write text replace
    file write balance "Table A1: Covariate Balance Before and After Matching,,,,,," _n
    file write balance ",Before matching,,,After matching,," _n
    file write balance "Variables,XQ,Non-XQ,Bias (%),XQ,Non-XQ,Bias (%)" _n
    file open bias using "$out/FigureA2.csv", write text replace
    file write bias "covariate,bias_before,bias_after" _n
    label variable female "Female"
    label variable cesd8 "CESD-8"
    label variable p_age "Age"
    label variable urban "Urban"
    label variable hs "High school or above"
    label variable familysize "Family size"

    foreach v of local balance_covars {
        quietly summarize `v' if xq == 1
        local mt0 = r(mean)
        local vt0 = r(Var)
        quietly summarize `v' if xq == 0
        local mc0 = r(mean)
        local vc0 = r(Var)
        local denom = sqrt((`vt0' + `vc0') / 2)
        local bias0 = 100 * (`mt0' - `mc0') / `denom'

        quietly summarize `v' if xq == 1 & _support == 1
        local mt1 = r(mean)
        quietly summarize `v' [aw=_weight] if xq == 0 & _support == 1 & _weight > 0
        local mc1 = r(mean)
        local bias1 = 100 * (`mt1' - `mc1') / `denom'

        file write bias "`v',`bias0',`bias1'" _n
        local name : variable label `v'
        file write balance "`name'"
        foreach stat in mt0 mc0 bias0 mt1 mc1 bias1 {
            file write balance "," (subinstr(string(``stat'',"%9.3f"),"-","−",.))
        }
        file write balance _n
    }
    file close bias
    file close balance

    * Figure A1. Draw and export the same four propensity-score densities.
    quietly summarize pscore_hat if xq == 1, meanonly
    gen double xq0_score = r(min) + (_n-1)*(r(max)-r(min))/299 in 1/300
    quietly kdensity pscore_hat if xq == 1, at(xq0_score) gen(xq0_density) nograph

    quietly summarize pscore_hat if xq == 0, meanonly
    gen double nonxq0_score = r(min) + (_n-1)*(r(max)-r(min))/299 in 1/300
    quietly kdensity pscore_hat if xq == 0, at(nonxq0_score) gen(nonxq0_density) nograph

    quietly summarize pscore_hat if xq == 1 & _support == 1, meanonly
    gen double xq1_score = r(min) + (_n-1)*(r(max)-r(min))/299 in 1/300
    quietly kdensity pscore_hat if xq == 1 & _support == 1, ///
        at(xq1_score) gen(xq1_density) nograph

    quietly summarize pscore_hat [aw=_weight] if xq == 0 & _support == 1 & _weight > 0, meanonly
    gen double nonxq1_score = r(min) + (_n-1)*(r(max)-r(min))/299 in 1/300
    quietly kdensity pscore_hat [aw=_weight] if xq == 0 & _support == 1 & _weight > 0, ///
        at(nonxq1_score) gen(nonxq1_density) nograph

    export delimited xq0_score xq0_density nonxq0_score nonxq0_density ///
        xq1_score xq1_density nonxq1_score nonxq1_density ///
        in 1/300 using "$out/FigureA1.csv", replace

    twoway ///
        (line xq0_density xq0_score, ///
            lcolor(black) ///
            lpattern(solid) ///
            lwidth(medthick)) ///
        (line nonxq0_density nonxq0_score, ///
            lcolor(gs8) ///
            lpattern(dash) ///
            lwidth(medthick)), ///
        xtitle("Propensity score", size(medsmall)) ///
        ytitle("Density", size(medsmall)) ///
        title("Before kernel matching", size(medium)) ///
        xlabel(, labsize(small)) ///
        ylabel(, labsize(small) angle(horizontal)) ///
        legend( ///
            order(1 "XiangQin" 2 "Non-XiangQin") ///
            position(6) ///
            ring(1) ///
            cols(2) ///
            size(small) ///
            region(lcolor(none)) ///
        ) ///
        graphregion(color(white)) ///
        plotregion(color(white)) ///
        name(ps_before, replace) ///
        nodraw

    twoway ///
        (line xq1_density xq1_score, ///
            lcolor(black) ///
            lpattern(solid) ///
            lwidth(medthick)) ///
        (line nonxq1_density nonxq1_score, ///
            lcolor(gs8) ///
            lpattern(dash) ///
            lwidth(medthick)), ///
        xtitle("Propensity score", size(medsmall)) ///
        ytitle("Weighted density", size(medsmall)) ///
        title("After Epanechnikov kernel matching", size(medium)) ///
        xlabel(, labsize(small)) ///
        ylabel(, labsize(small) angle(horizontal)) ///
        legend( ///
            order(1 "XiangQin" 2 "Weighted non-XiangQin") ///
            position(6) ///
            ring(1) ///
            cols(2) ///
            size(small) ///
            region(lcolor(none)) ///
        ) ///
        graphregion(color(white)) ///
        plotregion(color(white)) ///
        name(ps_after, replace) ///
        nodraw

    graph combine ///
        ps_before ps_after, name(overlap, replace) ///
        cols(2) ///
        xsize(12) ///
        ysize(5) ///
        imargin(2 2 2 2) ///
        graphregion(color(white))
    graph export "$out/FigureA1.png", name(overlap) width(3600) replace
    graph drop ps_before ps_after

    keep pid _support _weight
    rename _support psm_support
    rename _weight psm_weight
    save `psm_pid'
restore

* Table 3, column (3). Apply each individual's matching weight to all their survey waves.
merge m:1 pid using `psm_pid', ///
    keep(master match) nogen

* Only matched / positively weighted individuals enter PSM-DID.
gen byte psm_did_sample = ///
    psm_support == 1 ///
    & !missing(psm_weight) ///
    & psm_weight > 0

reghdfe cesd8 marriage term `controls' ///
    if psm_did_sample == 1 ///
    [aw=psm_weight], ///
    absorb(pid year)
outreg2 using "$work/Table3.txt", append keep(marriage term) label dec(3) rdec(3) nonotes ///
    ctitle(PSM-DID) addtext(Controls, Yes, Year FE, Yes, Individual FE, Yes)

* Figure 2. Count two-year waves from entry and use the preceding wave as the reference.
gen distance = (year - event_year) / 2 if transition_person == 1

* Observe the actual support; do not pool tails.
summ distance if transition_person == 1, meanonly
local min_dist = floor(r(min))
local max_dist = ceil(r(max))

* Generate common event-time indicators and XiangQin interactions separately.
* pre1 and xq_pre1 are created but omitted as the common reference period.
local event_main_terms
local event_diff_terms

forvalues k = `=abs(`min_dist')'(-1)1 {
    gen byte pre`k' = distance == -`k'
    replace pre`k' = 0 if missing(pre`k')
    gen xq_pre`k' = xq * pre`k'

    if `k' != 1 {
        local event_main_terms `event_main_terms' pre`k'
        local event_diff_terms `event_diff_terms' xq_pre`k'
    }
}

* Current period
gen byte current = distance == 0
replace current = 0 if missing(current)
gen xq_current = xq * current
local event_main_terms `event_main_terms' current
local event_diff_terms `event_diff_terms' xq_current

* Generate every observed post-period interaction separately.
forvalues k = 1/`max_dist' {
    gen byte post`k' = distance == `k'
    replace post`k' = 0 if missing(post`k')
    gen xq_post`k' = xq * post`k'

    * With individual and year FE, the common event-time path requires a
    * second normalization because event time equals year minus event year.
    * Omit the final common event-time indicator explicitly; keep its XQ
    * interaction so the between-channel difference remains reported.
    if `k' != `max_dist' {
        local event_main_terms `event_main_terms' post`k'
    }
    local event_diff_terms `event_diff_terms' xq_post`k'
}

reghdfe cesd8 `event_main_terms' `event_diff_terms', absorb(pid year)

matrix b_event = e(b)
matrix V_event = e(V)

tempfile es_results
postfile es_post rel beta se using `es_results', replace

* Pre-period coefficients, excluding pre1 because it is the reference period.
forvalues k = `=abs(`min_dist')'(-1)2 {
    local vname xq_pre`k'
    local c = colnumb(b_event, "`vname'")
    if `c' < . {
        post es_post (-`k') (b_event[1, `c']) (sqrt(V_event[`c', `c']))
    }
}

* Reference period
post es_post (-1) (0) (0)

* Current period
local c = colnumb(b_event, "xq_current")
if `c' < . {
    post es_post (0) (b_event[1, `c']) (sqrt(V_event[`c', `c']))
}

* Post-period coefficients
forvalues k = 1/`max_dist' {
    local vname xq_post`k'
    local c = colnumb(b_event, "`vname'")
    if `c' < . {
        post es_post (`k') (b_event[1, `c']) (sqrt(V_event[`c', `c']))
    }
}

postclose es_post

preserve
use `es_results', clear
sort rel

gen lb = beta - 1.96 * se
gen ub = beta + 1.96 * se

twoway ///
    (rcap lb ub rel, lcolor(gs8)) ///
    (scatter beta rel, mcolor(black) msymbol(O)) ///
    (line beta rel, lcolor(black)), ///
    xline(-0.5, lpattern(dash) lcolor(gs8)) ///
    yline(0, lpattern(dash) lcolor(gs8)) ///
    xtitle("Survey waves relative to marriage entry") ///
    ytitle("XQ interaction effect on CESD-8") ///
    title("Event Study: XiangQin x Marriage Entry") name(event, replace) ///
    legend(off) ///
    graphregion(color(white)) ///
    plotregion(color(white))

graph export "$out/Figure2.png", name(event) width(1882) replace
export delimited using "$out/Figure2.csv", replace
restore
