* Table 5. Mismatch formation and mediation analysis
label variable mm12 "XQ"
label variable unob_mismatch "Unobservable mismatch"

* Columns (1)-(2). Estimate the XQ difference in each mismatch index.
reghdfe ob_mismatch mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus , absorb(year provcd) cluster(couple_id)
outreg2 using "$work/Table5.txt", replace label dec(3) nonotes ///
    keep(mm12) ctitle("Mismatch formation", "Observable mismatch") title("Table 5: Mismatch Formation and Mediation Analysis", "Panel A: Regression-based mediation analysis") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

reghdfe unob_mismatch mm12 female p_age urban health_condi hs work p_incomelevel p_socialstatus , absorb(year provcd)cluster(couple_id)
outreg2 using "$work/Table5.txt", append label dec(3) nonotes ///
    keep(mm12) ctitle(" ", "Unobservable mismatch") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

* Columns (3)-(4). Use the same sample before and after adding the mediator.
cap program drop sgmediation3
program define sgmediation3, rclass
/* sobel-goodman mediation tests */
version 9.0
syntax varlist(max=1) [if] [in], iv(varlist numeric max=1) ///
   mv(varlist numeric max=1) [ cv(varlist numeric) quietly ///
   level(integer 95) prefix(string)]
marksample touse
markout `touse' `varlist' `mv' `iv' `cv'
tempname coef emat

display
`quietly' {
 display as text "Model with dv regressed on iv (path c)"
 `prefix' reghdfe `varlist' `iv' `cv' if `touse', absorb(provcd year) cluster(couple_id)
 *`prefix' xtreg `varlist' `iv' `cv' i.time if `touse', fe
 local ccoef=_b[`iv']
 local cse =_se[`iv']
 est store step1
 display
 display "Model with mediator regressed on iv (path a)"
 `prefix' reghdfe `mv' `iv' `cv' if `touse', absorb(provcd year) cluster(couple_id)
 *`prefix' xtreg `mv' `iv' `cv' i.time if `touse', fe
 est store step2
 local acoef=_b[`iv']
 local ase  =_se[`iv']
 local avar =_se[`iv']^2

 display
 display "Model with dv regressed on mediator and iv (paths b and c')"
 `prefix' reghdfe `varlist' `mv' `iv' `cv' if `touse', absorb(provcd year) cluster(couple_id)
 *`prefix' xtreg `varlist' `mv' `iv' `cv' i.time if `touse', fe
 est store step3
}

local bcoef=_b[`mv']
local bse  =_se[`mv']
local bvar =_se[`mv']^2

local sobel =(`acoef'*`bcoef')
local serr=sqrt((`bcoef')^2*`avar' + (`acoef')^2*`bvar')
local stest=`sobel'/`serr'
local g1err=sqrt((`bcoef')^2*`avar' + (`acoef')^2*`bvar' + `avar'*`bvar')
local good1=`sobel'/`g1err'
local g2err=sqrt((`bcoef')^2*`avar' + (`acoef')^2*`bvar' - `avar'*`bvar')
local good2=`sobel'/`g2err'
local direff = (`ccoef'-(`acoef'*`bcoef'))
local dse    = _se[`iv']
local toteff = `sobel'/`ccoef'
local ratio = `sobel'/`direff'
local t2d = ((`acoef'*`bcoef')+(`ccoef'-(`acoef'*`bcoef')))/`direff'

display
display as txt "Sobel-Goodman Mediation Tests"
display
display as txt "                     Coef         Std Err     Z           P>|Z|"
display as txt "Sobel               " as res `sobel' _skip(4) `serr'  %8.4g ///
`stest', _skip(5) 2*(1-norm(abs(`stest')))
display as txt "Goodman-1 (Aroian)  " as res `sobel' _skip(4) `g1err' %8.4g ///
`good1', _skip(5) 2*(1-norm(abs(`good1')))
display as txt "Goodman-2           " as res `sobel' _skip(4) `g2err' %8.4g ///
`good2', _skip(5) 2*(1-norm(abs(`good2')))
display
display as txt _col(21) "Coef" _col(31) "Std Err" _col(42) "Z" _col(53) "P>|Z|"
display as txt "a coefficient   = " as res %8.0g `acoef'  "  " %8.0g `ase' "  " %8.0g `acoef'/`ase'  _col(50) %8.0g 2*(1-norm(abs(`acoef'/`ase')))
display as txt "b coefficient   = " as res %8.0g `bcoef'  "  " %8.0g `bse' "  " %8.0g `bcoef'/`bse'  _col(50) %8.0g 2*(1-norm(abs(`bcoef'/`bse')))
display as txt "Indirect effect = " as res %8.0g `sobel'  "  " %8.0g `serr' "  " %8.0g `stest'       _col(50) %8.0g 2*(1-norm(abs(`stest')))
display as txt "  Direct effect = " as res %8.0g `direff' "  " %8.0g `dse' "  " %8.0g `direff'/`dse' _col(50) %8.0g 2*(1-norm(abs(`direff'/`dse')))
display as txt "   Total effect = " as res %8.0g `ccoef'  "  " %8.0g `cse' "  " %8.0g `ccoef'/`cse'  _col(50) %8.0g 2*(1-norm(abs(`ccoef'/`cse')))
display
display as txt "Proportion of total effect that is mediated: ", as res `toteff'
display as txt "Ratio of indirect to direct effect:          ", as res `ratio'
display as txt "Ratio of total to direct effect:             ", as res `t2d'

return scalar ind_eff = `sobel'
return scalar dir_eff = `direff'
return scalar tot_eff = `ccoef'
return scalar a_coef  = `acoef'
return scalar b_coef  = `bcoef'
return scalar ind2tot = `toteff'
return scalar ind2dir = `ratio'
return scalar tot2dir = `t2d'
return scalar p_sobel = 2*(1-norm(abs(`stest')))

end

* Decompose the total effect into direct and indirect effects for Panel B.
sgmediation3 cesd8,mv( unob_mismatch ) iv(mm12) cv(female p_age urban health_condi hs work p_incomelevel p_socialstatus)
local total = string(r(tot_eff), "%9.3f")
local direct = string(r(dir_eff), "%9.3f")
local indirect = string(r(ind_eff), "%9.3f")
local share = string(100*r(ind2tot), "%9.2f")
local p = r(p_sobel)
local sobel = string(`p', "%9.3f") + cond(`p'<.01,"***",cond(`p'<.05,"**",cond(`p'<.10,"*","")))

outreg2 [step1 step3] using "$work/Table5.txt", append label dec(3) nonotes ///
    keep(mm12 unob_mismatch) sortvar(mm12 unob_mismatch) ctitle("Mediation analysis", "CESD-8") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

* Column (5). Use the first principal component of the four unobservable gaps.
pca sos_diff_cv intel_diff_cv trust_diff_cv confidence_diff_cv
predict unob_mismatch_pca1 if e(sample), score

reghdfe cesd8 ///
    mm12 unob_mismatch_pca1 female p_age urban health_condi hs work p_incomelevel p_socialstatus, ///
    absorb(year provcd) ///
    vce(cluster couple_id)
label variable unob_mismatch_pca1 "Unobservable mismatch (PCA)"
outreg2 using "$work/Table5.txt", append label dec(3) nonotes ///
    keep(mm12 unob_mismatch_pca1) sortvar(mm12 unob_mismatch unob_mismatch_pca1) ctitle("Robustness", "CESD-8") ///
    addtext(Controls, Yes, Year FE, Yes, Province FE, Yes, Cluster by couple, Yes)

* Panel B. Append the mediation results to the regression table.
file open panel using "$work/Table5.txt", write append
file write panel "Panel B: Effect decomposition" _n
file write panel "Mediator" _tab _tab "Total effect" _tab "Direct effect" _tab "Indirect effect" ///
    _tab "Proportion mediated" _tab "Sobel test (p-value)" _n
file write panel "Unobservable mismatch" _tab _tab "`total'" _tab "`direct'" _tab "`indirect'" ///
    _tab "`share'%" _tab "`sobel'" _n
file close panel
