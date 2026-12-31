* Table 1. Descriptive statistics by marriage channel
use "$work/main.dta", clear
keep if !missing(cesd8,mm12)

label variable cesd8 "CESD-8"
label variable mm12 "XQ"
label variable ob_mismatch "Observable mismatch"
label variable unob_mismatch "Unobservable mismatch"
label variable female "Female"
label variable p_age "Age"
label variable urban "Urban"
label variable health_condi "Health condition"
label variable hs "High school or above"
label variable work "Currently working"
label variable p_incomelevel "Income level"
label variable p_socialstatus "Social status"

file open summary using "$out/Table1.csv", write replace
file write summary "Table 1: Descriptive Statistics by Marriage Channel,,,,,,," _n
file write summary ",Full sample,,,XQ,,Non-XQ," _n
file write summary "Variables,Obs.,Mean,S.D.,Mean,S.D.,Mean,S.D." _n

* Report N, mean and SD for the full sample, then means and SDs by channel.
foreach x in cesd8 mm12 ob_mismatch unob_mismatch female p_age urban ///
             health_condi hs work p_incomelevel p_socialstatus {
    if "`x'"=="cesd8" file write summary "Panel A: Outcome and treatment,,,,,,," _n
    if "`x'"=="ob_mismatch" file write summary "Panel B: Mechanism variables,,,,,,," _n
    if "`x'"=="female" file write summary "Panel C: Individual characteristics,,,,,,," _n

    local name : variable label `x'
    summarize `x'
    file write summary "`name'," _char(34) (string(r(N),"%9.0fc")) _char(34) ///
        "," (subinstr(string(r(mean),"%9.3f"),"-","−",.)) "," (string(r(sd),"%9.3f"))

    if "`x'"=="mm12" file write summary ",–,–,–,–"
    else {
        foreach group in 1 0 {
            summarize `x' if mm12==`group'
            file write summary "," (subinstr(string(r(mean),"%9.3f"),"-","−",.)) "," (string(r(sd),"%9.3f"))
        }
    }
    file write summary _n
}
file close summary
