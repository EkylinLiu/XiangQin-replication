* Main sample. Match spouses and construct the mismatch measures.
clear
use "$data/all1208.dta"

* Recode negative survey responses as missing.
foreach var of varlist pid - traditional_village {
    capture confirm numeric variable `var'
    if !_rc {
        replace `var' = . if `var' < 0
    }
}

gen female = .
replace female = 1 if gender == 0
replace female = 0 if gender ==1
replace edu = . if edu ==0
replace p_incomelevel = . if p_incomelevel==79
replace p_socialstatus = . if p_socialstatus ==79

* Province codes from allcode.do.
gen _ID = .
replace _ID = 1  if provcd == 11
replace _ID = 2  if provcd == 12
replace _ID = 3  if provcd == 13
replace _ID = 4  if provcd == 14
replace _ID = 5  if provcd == 15
replace _ID = 7  if provcd == 21
replace _ID = 8  if provcd == 22
replace _ID = 9  if provcd == 23
replace _ID = 10 if provcd == 31
replace _ID = 11 if provcd == 32
replace _ID = 12 if provcd == 33
replace _ID = 13 if provcd == 34
replace _ID = 14 if provcd == 35
replace _ID = 15 if provcd == 36
replace _ID = 16 if provcd == 37
replace _ID = 17 if provcd == 41
replace _ID = 18 if provcd == 42
replace _ID = 19 if provcd == 43
replace _ID = 20 if provcd == 44
replace _ID = 21 if provcd == 45
replace _ID = 22 if provcd == 46
replace _ID = 23 if provcd == 50
replace _ID = 24 if provcd == 51
replace _ID = 25 if provcd == 52
replace _ID = 26 if provcd == 53
replace _ID = 27 if provcd == 54
replace _ID = 28 if provcd == 61
replace _ID = 29 if provcd == 62
replace _ID = 30 if provcd == 63
replace _ID = 31 if provcd == 64
replace _ID = 32 if provcd == 65
replace _ID = 33 if provcd == 71
replace _ID = 34 if provcd == 81
replace _ID = 35 if provcd == 82

* Identify the marriage channel and carry it forward across consecutive married waves.
drop if year == 2010
foreach v in howmeet_nowcouple_qea howmeet_nowcouple_eeb {
    replace `v' = . if inlist(`v', -8, -9)
}

egen how = rowmax(howmeet_nowcouple_qea howmeet_nowcouple_eeb)

sort pid year
replace how = . if marriage_condi_now != 2
by pid: replace how = how[_n-1] if missing(how) & _n>1 & marriage_condi_now==2 & marriage_condi_now[_n-1]==2

replace how = . if how<0

gen byte mm12 = .
replace mm12 = 1 if inlist(how, 5,7,8) 
replace mm12 = 0 if inlist(how, 1,2,3,4,9,6)

drop how

* Link the survey responses used to measure unobservable mismatch.
merge 1:1 pid year using "$data/unobservable12_22.dta"
keep if _merge == 3
drop _merge

foreach var of varlist intelligence exercise_freq confidence_in_future trust_vs_suspicion {
    capture confirm numeric variable `var'
    if !_rc {
        replace `var' = . if `var' < 0
    }
}
gen h_inc = .
replace h_inc = 1 if p_incomelevel >2 & !missing(p_incomelevel)
replace h_inc = 0 if p_incomelevel <=2 & !missing(p_incomelevel)

* Link each respondent to the spouse interviewed in the same year.
replace pid_couple = . if pid_couple< 100
preserve
keep pid year p_age edu hukou_condi_now p_incomelevel p_socialstatus intelligence exercise_freq confidence_in_future trust_vs_suspicion hs h_inc
rename pid pid_couple
rename p_age c_p_age
rename edu c_edu
rename p_socialstatus c_p_socialstatus
rename p_incomelevel c_p_incomelevel
rename hukou_condi_now c_hukou_condi_now
rename hs c_hs
rename h_inc c_h_inc
rename intelligence c_intelligence
rename exercise_freq c_exercise_freq
rename confidence_in_future c_confidence_in_future
rename trust_vs_suspicion c_trust_vs_suspicion
duplicates drop pid_couple year, force
drop if missing( pid_couple )
drop if year < 2016
save "$work/couple1208.dta", replace
restore

duplicates drop pid_couple year, force
drop if missing( pid_couple )
drop if year < 2016
merge 1:1 pid_couple year using "$work/couple1208.dta"
keep if _merge==3
drop _merge

* Table 7. Add rice cultivation intensity after the spouse merge.
merge m:1 provcd using "$root/inputs/rice.dta", keep(1 3) nogen

* Give both spouses the same couple ID for clustering.
gen str20 sid1 = string(pid, "%20.0g")
gen str20 sid2 = string( pid_couple , "%20.0g")
gen str20 min_id = cond(sid1 < sid2, sid1, sid2)
gen str20 max_id = cond(sid1 < sid2, sid2, sid1)
gen str40 couple_key = min_id + "_" + max_id
egen couple_id = group(couple_key)

* Standardize the absolute differences between spouses for the two mismatch indices.
gen age_diff = abs(p_age-c_p_age)
gen inc_diff = abs(p_incomelevel-c_p_incomelevel)
gen sos_diff = abs(p_socialstatus-c_p_socialstatus)
gen hukou_diff = abs(hukou_condi_now-c_hukou_condi_now)
gen edu_diff = abs(edu-c_edu)
gen intel_diff = abs(intelligence-c_intelligence)
gen exercise_diff = abs(exercise_freq-c_exercise_freq)
gen trust_diff = abs(trust_vs_suspicion-c_trust_vs_suspicion)
gen confidence_diff = abs(confidence_in_future-c_confidence_in_future)
local vars age_diff inc_diff sos_diff hukou_diff edu_diff intel_diff exercise_diff trust_diff confidence_diff
foreach x of local vars{
	egen `x'_cv = std(`x'), mean(0) std(1)
}

* Figure 1 uses indicators for different education and income groups.
gen hsdiff = .
replace hsdiff = 0 if hs == c_hs
replace hsdiff = 1 if hs != c_hs
replace hsdiff = . if missing( hs )

gen incdiff = .
replace incdiff = 1 if h_inc != c_h_inc
replace incdiff = 0 if h_inc == c_h_inc
replace incdiff = . if missing(h_inc)

* Table 5. Average the standardized gaps within each set of characteristics.
egen ob_mismatch=rowmean(age_diff_cv inc_diff_cv hukou_diff_cv edu_diff_cv exercise_diff_cv)
egen unob_mismatch=rowmean(sos_diff_cv intel_diff_cv trust_diff_cv confidence_diff_cv)

egen hsdiff_cv = std( hsdiff ), mean(0) std(1)
egen incdiff_cv = std( incdiff ), mean(0) std(1)

save "$work/main.dta", replace
