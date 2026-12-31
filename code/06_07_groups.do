* Table 6. Within-household heterogeneity
label variable mm12 "XQ"

* Columns (1)-(2). Estimate the effect separately for women and men.
reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if female == 1, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table6.txt", replace label dec(3) nocons nonotes ///
    keep(mm12) ctitle("Gender", "Female") title("Table 6: Within-Household Heterogeneity in the Effects of XiangQin") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if female == 0, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table6.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle(" ", "Male") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

* Columns (3)-(4). Split by responsibility for household finances.
gen incharge = .
replace incharge = 1 if whoknowbest_familyfinance == pid & whoknowbest_familyfinance!= .
replace incharge = 0 if whoknowbest_familyfinance != pid & whoknowbest_familyfinance!= .
reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if incharge == 1, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table6.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle("Finance", "Responsible") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if incharge == 0, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table6.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle(" ", "Irresponsible") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

* Columns (5)-(6). Compare households of more than four members with smaller households.
gen bigfamily = .
replace bigfamily = 1 if familysize > 4 & familysize != .
replace bigfamily = 0 if familysize <=4 & familysize != .
reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if bigfamily == 1, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table6.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle("Family size", "Large family") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if bigfamily == 0, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table6.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle(" ", "Small family") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

* Table 7. Social-environment heterogeneity

* Columns (1)-(2). Split by urban and rural residence.
reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if urban == 1, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table7.txt", replace label dec(3) nocons nonotes ///
    keep(mm12) ctitle("Urban–rural", "Urban") title("Table 7: Social-Environment Heterogeneity in the Effects of XiangQin") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if urban == 0, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table7.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle(" ", "Rural") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

* Columns (3)-(4). Split provinces by rice cultivation intensity.
reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if RiceCat == 1, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table7.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle("Rice cultivation intensity", "Individualistic areas") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

reghdfe cesd8 mm12 female p_age urban work p_incomelevel p_socialstatus if RiceCat == 2, absorb(year provcd) vce(cluster couple_id)
outreg2 using "$work/Table7.txt", append label dec(3) nocons nonotes ///
    keep(mm12) ctitle(" ", "Interdependent areas") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)
