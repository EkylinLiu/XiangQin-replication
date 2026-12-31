* Table C1. XiangQin and premarital cohabitation
* Start with the baseline regression sample and link each marriage to its survey report.
local controls female p_age urban health_condi hs work p_incomelevel p_socialstatus
local fe absorb(year provcd) vce(cluster pair) tolerance(1e-12)
tempfile history partners sample wave12 wave14 wave16 wave18 wave20 wave22

use pid year pid_couple provcd gender p_age urban health_condi hs work ///
    p_incomelevel p_socialstatus cesd8 marriage_condi_now marriageyear ///
    howmeet_nowcouple_qea howmeet_nowcouple_eeb using "$data/all1208.dta", clear
foreach var of varlist _all {
    replace `var' = . if `var' < 0
}
gen byte female = 1-gender if inlist(gender,0,1)
replace p_incomelevel = . if p_incomelevel == 79
replace p_socialstatus = . if p_socialstatus == 79
replace pid_couple = . if pid_couple < 100
drop if year == 2010

* Keep the interview in which the respondent reported the marriage channel.
egen how = rowmax(howmeet_nowcouple_qea howmeet_nowcouple_eeb)
sort pid year
replace how = . if marriage_condi_now != 2
gen interview = year if !missing(how)
foreach v in how interview {
    by pid: replace `v' = `v'[_n-1] if missing(`v') & _n > 1 ///
        & marriage_condi_now == 2 & marriage_condi_now[_n-1] == 2
}
gen byte xq = 1 if inlist(how,5,7,8)
replace xq = 0 if inlist(how,1,2,3,4,6,9)
save "`history'"

* Keep respondents with a linked spouse in the baseline estimation sample.
merge 1:1 pid year using "$data/unobservable12_22.dta", keep(3) nogen
preserve
    keep pid year
    rename pid pid_couple
    keep if year >= 2016
    save "`partners'"
restore

duplicates drop pid_couple year, force
drop if year < 2016 | missing(pid_couple)
merge 1:1 pid_couple year using "`partners'", keep(3) nogen
gen double partner1 = min(pid,pid_couple)
gen double partner2 = max(pid,pid_couple)
egen pair = group(partner1 partner2)
drop if p_age < 16 | missing(cesd8,xq)
reghdfe cesd8 xq `controls', `fe'
keep if e(sample)
save "`sample'"

* Current-spouse questions (A) and subsequent-marriage questions (B).
* Each wave uses the respondent's answers and that wave's family roster.
local person12 cfps2012adult_201906
local person14 cfps2014adult_201906
local person16 cfps2016adult_201906
local person18 cfps2018person_202012
local person20 cfps2020person_202306
local person22 cfps2022person_202410
local roster12 cfps2012famconf_092015
local roster14 cfps2014famconf_170630
local roster16 cfps2016famconf_201804
local roster18 cfps2018famconf_202008
local roster20 cfps2020famconf_202306
local roster22 cfps2022famconf_202410

foreach y in 12 14 16 18 20 22 {
    local spouse pid_s
    if inlist(`y',18,20) local spouse pid_a_s
    use pid `spouse' using "$raw/`roster`y''.dta", clear
    keep if !missing(pid,`spouse') & pid >= 100 & `spouse' >= 100
    rename `spouse' roster
    bysort pid (roster): gen byte conflict = roster[1] != roster[_N]
    by pid: keep if _n == 1
    replace roster = . if conflict
    save "`wave`y''"

    if `y' == 12 {
        use pid qe212 qe210 qe211 qe208y using "$raw/`person12'.dta", clear
        rename (qe212 qe210 qe211 qe208y) (meet_a coh_a mo_a wy_a)
        gen byte carry = 1
        gen byte ongoing_a = 1
        gen byte ongoing_b = 0
    }
    else {
        local carry eeb202_1
        local current eeb406_1_a_1
        local months eeb405_1_a_1
        if `y' == 14 local carry eeb202c
        if `y' == 18 local carry eb202_1
        if inlist(`y',14,18) local current eeb406c_a_1
        if `y' == 14 local months
        if `y' == 18 local months qeb405_1_a_1

        use pid qea2 qea204 qea206 qea207 qea205y eeb403_a_1 eeb404_a_1 ///
            eeb401y_a_1 `carry' `current' `months' using "$raw/`person`y''.dta", clear
        rename (qea204 qea206 qea207 qea205y) (meet_a coh_a mo_a wy_a)
        rename (eeb403_a_1 eeb404_a_1 eeb401y_a_1) (meet_b coh_b wy_b)
        rename `carry' carry
        gen byte ongoing_a = qea2 == 2 & carry == 1
        gen byte ongoing_b = `current' == 1
        drop qea2 `current'
        if `y' == 14 {
            replace coh_a = 0 if coh_a == 5
            replace coh_b = 0 if coh_b == 5
        }
        else rename `months' mo_b
    }
    drop if missing(pid)
    merge 1:1 pid using "`wave`y''", keep(1 3) nogen
    gen year = 20`y'
    save "`wave`y''", replace
}

use "`wave12'", clear
append using "`wave14'" "`wave16'" "`wave18'" "`wave20'" "`wave22'"
merge 1:1 pid year using "`history'", keep(2 3) nogen
keep if !missing(interview)

* Use an answer only if exactly one current marriage block reports this channel.
gen byte same = year == interview
gen byte a = same & ongoing_a == 1 & inrange(how,1,9) ///
    & how == howmeet_nowcouple_qea & how == meet_a
gen byte b = same & ongoing_b == 1 & inrange(how,1,9) ///
    & how == howmeet_nowcouple_eeb & how == meet_b
gen byte source_block = cond(b,2,cond(a,1,0))
foreach v in coh mo wy {
    gen double `v' = cond(a,`v'_a,`v'_b) if a != b
}
replace coh = . if !inlist(coh,0,1)
replace mo = . if mo <= 0
replace wy = . if wy < 1900

* Follow each marriage forward. A spouse change, conflicting roster or
* intervening break invalidates the earlier report from that wave onward.
gen double sid = cond(missing(pid_couple),roster,pid_couple)
replace conflict = 1 if !missing(roster,pid_couple) & roster != pid_couple
gen byte broken = !same & (inlist(carry,0,5) | ongoing_b == 1)
sort pid interview year
by pid interview: gen double first_sid = sid[1]
gen double last_sid = sid
by pid interview: replace last_sid = last_sid[_n-1] if missing(last_sid)
by pid interview: gen byte changed = _n > 1 & !missing(last_sid[_n-1]) ///
    & last_sid != last_sid[_n-1]
by pid interview: gen byte continuous = sum(changed | broken | conflict == 1) == 0
foreach v in source_block coh mo wy {
    by pid interview: replace `v' = `v'[1]
}
gen byte same_id = !missing(first_sid) & first_sid == pid_couple
gen byte dates = !missing(wy,marriageyear) & marriageyear >= 1900
gen byte date_conflict = (dates & wy != marriageyear) | (!missing(wy) & wy > interview)
gen byte same_year = dates & wy == marriageyear & wy <= interview
gen byte valid = continuous & !date_conflict & (same_id | same_year) & inlist(coh,0,1)

keep pid year interview source_block valid coh mo
merge 1:1 pid year using "`sample'", keep(3) nogen

* Code zero months only for respondents who explicitly reported no cohabitation.
* The second 2014 block asked for a start date rather than months.
gen byte resolved_yes = coh if valid == 1 & inlist(coh,0,1)
gen double known_mon = cond(resolved_yes==0,0,mo) if !missing(resolved_yes)
gen double mon0 = known_mon if !(interview==2014 & source_block==2)
gen double mon = mon0 if resolved_yes == 1

* Columns (1)-(3). Estimate incidence, months for all valid reports and months among cohabiters.
label variable xq "XQ"
label variable resolved_yes "Any premarital cohabitation"
label variable mon0 "Months of cohabitation"
label variable mon "Months among cohabiters"
local mode replace
foreach y in resolved_yes mon0 mon {
    local heading : variable label `y'
    local digits = cond("`y'"=="resolved_yes",3,2)
    reghdfe `y' xq `controls', `fe'
    summarize `y' if e(sample) & xq == 1, meanonly
    local xqmean = r(mean)
    summarize `y' if e(sample) & xq == 0, meanonly
    local nonxqmean = r(mean)
    outreg2 using "$work/TableC1.txt", `mode' nonotes label nocons ///
        title("Table C1: XiangQin and Premarital Cohabitation") ///
        ctitle("`heading'") keep(xq) dec(`digits') rdec(3) ///
        addstat(Mean of dependent variable (XQ), `xqmean', ///
                Mean of dependent variable (Non-XQ), `nonxqmean') adec(`digits') ///
        addtext(Controls, Yes, Year FE, Yes, Province FE, Yes)
    local mode append
}
