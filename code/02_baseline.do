* Table 2, Panel A. Add controls and year and province fixed effects in turn.
label variable mm12 "XQ"
reg cesd8 mm12,r
est store b1
reg cesd8 mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus,r
est store b2
reghdfe cesd8 mm12, absorb(year provcd) cluster(couple_id)
est store b3
reghdfe cesd8 mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus , absorb(year provcd) cluster(couple_id)
est store b4

* Table 2, Panel B. Use the XQ share of the next older age group in the same province, gender and wave.
drop if p_age < 16
drop if missing(cesd8)
keep if mm12 != .
gen cohort = .
replace cohort = 1 if p_age <=25 & p_age >=18
replace cohort = 2 if p_age <=30 & p_age >=26
replace cohort = 3 if p_age <=35 & p_age >=31
replace cohort = 4 if p_age <=40 & p_age >=36
replace cohort = 5 if p_age <=45 & p_age >=41
replace cohort = 6 if p_age <=50 & p_age >=46
replace cohort = 7 if p_age <=55 & p_age >=51
replace cohort = 8 if p_age <=60 & p_age >=56
replace cohort = 9 if p_age <=65 & p_age >=61
replace cohort = 10 if p_age <=70 & p_age >=66
replace cohort = 11 if p_age <=75 & p_age >=71
replace cohort = 12 if p_age >=76
gen ref_cohort = cohort + 1 
bysort provcd female cohort year: egen mm_ratio = mean(mm12)
preserve
keep provcd female cohort mm_ratio year
rename cohort ref_cohort
rename mm_ratio iv_mm
bysort provcd female ref_cohort year: keep if _n==1
save "$work/iv.dta", replace
restore
merge m:1 provcd female ref_cohort year using "$work/iv.dta"
label variable iv_mm "Parental involvement"

* Export the four baseline models after the IV merge to preserve the original observation order.
outreg2 [b1] using "$work/Table2A.txt", replace label nonotes ///
    keep(mm12) ctitle("CESD-8") dec(3) rdec(3) ///
    title("Table 2: Baseline Regression Results", "Panel A: Baseline regressions") ///
    addtext(Controls,No, Year FE,No, Province FE,No, Cluster by couple,No)

outreg2 [b2] using "$work/Table2A.txt", append label nonotes ///
    keep(mm12) ctitle("CESD-8") dec(3) rdec(3) ///
    addtext(Controls,Yes, Year FE,No, Province FE,No, Cluster by couple,No)

outreg2 [b3] using "$work/Table2A.txt", append label nonotes ///
    keep(mm12) ctitle("CESD-8") dec(3) rdec(3) ///
    addtext(Controls,No, Year FE,Yes, Province FE,Yes, Cluster by couple,Yes)

outreg2 [b4] using "$work/Table2A.txt", append label nonotes ///
    keep(mm12) ctitle("CESD-8") dec(3) rdec(3) ///
    addtext(Controls,Yes, Year FE,Yes, Province FE,Yes, Cluster by couple,Yes)

* Columns (5)-(6). Report both stages and the first-stage SW statistics.
ivreghdfe cesd8 ( mm12 = iv_mm ), absorb(year provcd) cluster(couple_id) first savefirst
est store iv1
matrix F = e(first)
local chi2 = F[rownumb(F,"SWchi2"),1]
local swf = F[rownumb(F,"SWF"),1]
est restore _ivreg2_mm12
outreg2 using "$work/Table2B.txt", replace label nonotes ///
    keep(iv_mm) ctitle("XQ (first stage)") dec(3) nocons nor2 ///
    title("Panel B: 2SLS") ///
    addtext(Controls,No, Year FE,Yes, Province FE,Yes, Cluster by couple,Yes) ///
    addstat(SW Chi-sq,`chi2', SW F,`swf') adec(2)
est drop _ivreg2_mm12
est restore iv1
outreg2 using "$work/Table2B.txt", append label nonotes ///
    keep(mm12) sortvar(mm12 iv_mm) ctitle("CESD-8") dec(3) nocons nor2 ///
    addtext(Controls,No, Year FE,Yes, Province FE,Yes, Cluster by couple,Yes)

* Columns (7)-(8). Add individual controls to both stages.
ivreghdfe cesd8 ( mm12 = iv_mm ) p_age urban hs work p_incomelevel p_socialstatus, absorb(year provcd) cluster(couple_id) first savefirst
est store iv2
matrix F = e(first)
local chi2 = F[rownumb(F,"SWchi2"),1]
local swf = F[rownumb(F,"SWF"),1]
est restore _ivreg2_mm12
outreg2 using "$work/Table2B.txt", append label nonotes ///
    keep(iv_mm) ctitle("XQ (first stage)") dec(3) nocons nor2 ///
    addtext(Controls,Yes, Year FE,Yes, Province FE,Yes, Cluster by couple,Yes) ///
    addstat(SW Chi-sq,`chi2', SW F,`swf') adec(2)
est drop _ivreg2_mm12
est restore iv2
outreg2 using "$work/Table2B.txt", append label nonotes ///
    keep(mm12) sortvar(mm12 iv_mm) ctitle("CESD-8") dec(3) nocons nor2 ///
    addtext(Controls,Yes, Year FE,Yes, Province FE,Yes, Cluster by couple,Yes)
