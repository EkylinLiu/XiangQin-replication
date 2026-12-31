* Table 4. Robustness checks
gen duration = year - marriageyear if !missing(year) & !missing(marriageyear)
replace duration = . if duration < 0
replace duration = 60 if duration >= 60

* Column (1). Control for the decade of marriage.
label variable mm12 "XQ"
gen marriage_cohort = floor(marriageyear/10)*10 if !missing(marriageyear)

reghdfe cesd8 ///
    mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus, ///
    absorb(year provcd marriage_cohort) ///
    vce(cluster couple_id)
outreg2 using "$work/Table4.txt", replace label dec(3) nonotes ///
    keep(mm12) ctitle("Cohort FE") title("Table 4: Robustness Checks") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, ///
            Marriage cohort FE, Yes, Duration FE, No, Cluster by couple, Yes)

* Column (2). Control for years since marriage.
reghdfe cesd8 ///
    mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus, ///
    absorb(year provcd duration) ///
    vce(cluster couple_id)
outreg2 using "$work/Table4.txt", append label dec(3) nonotes ///
    keep(mm12) ctitle("Duration FE") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, ///
            Marriage cohort FE, No, Duration FE, Yes, Cluster by couple, Yes)

* Column (3). Express CESD-8 in standard deviations.
sum cesd8 if !missing(cesd8)
gen z_cesd8 = (cesd8 - r(mean)) / r(sd)
reghdfe z_cesd8 ///
    mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus, ///
    absorb(year provcd) ///
    vce(cluster couple_id)
outreg2 using "$work/Table4.txt", append label dec(3) nonotes ///
    keep(mm12) ctitle("CESD-8 (z-score)") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, ///
            Marriage cohort FE, No, Duration FE, No, Cluster by couple, Yes)

* Column (4). Weight the matched observations by their CEM weights.
cem female p_age urban hs if !missing(mm12), treatment(mm12)
reghdfe cesd8 ///
    mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus ///
    [aw=cem_weights] if cem_matched == 1, ///
    absorb(year provcd) ///
    vce(cluster couple_id)
outreg2 using "$work/Table4.txt", append label dec(3) nonotes ///
    keep(mm12) ctitle("CEM") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, ///
            Marriage cohort FE, No, Duration FE, No, Cluster by couple, Yes)
