* XiangQin and mental health
clear all
set more off

* Set the data and output folders.
global root = subinstr(c(pwd),char(92),"/",.)
global data "$root/../.."
global raw "$data/相亲2010-2022/原始数据库"
global work "$root/work"
global out "$root/results"
capture mkdir "$work"
capture mkdir "$out"

* Keep the regression and permutation order in allcode.do.
do code/00_sample.do
do code/02_baseline.do
do code/05_mismatch.do
do code/06_07_groups.do
do code/04_robustness.do
do code/figure3.do

* Summary statistics, marriage entry, duration and premarital cohabitation
do code/01_descriptives.do
do code/figure1.do
do code/03_entry.do
do code/08_duration.do
do code/C1_cohabitation.do

* Convert the outreg2 files to CSV and use the headings in the paper.
foreach t in 2B 2A 3 4 5 6 7 8 C1 {
    import delimited "$work/Table`t'.txt", delimiters(tab) varnames(nonames) stringcols(_all) encoding(utf8) clear
    egen filled = rownonmiss(v*), strok
    drop if filled == 0
    replace v1 = v2 if v2 != "" & v2 != "LABELS"
    replace v1 = strtrim(v1)
    replace v1 = "Variables" if v1 == "VARIABLES"
    replace v1 = "R²" if v1 == "R-squared"
    drop filled v2

    * Tables 3 and 4 combine each column number with its heading.
    foreach x of varlist v* {
        replace `x' = subinstr(`x',"-","−",1) if substr(`x',1,1)=="-"
        if inlist("`t'","3","4") & "`x'"!="v1" {
            replace `x' = `x'[_n-1] + " " + `x' if v1=="Variables"
        }
    }
    if inlist("`t'","3","4") drop if v3=="(1)"
    if "`t'"=="5" replace v6 = "" if v6=="Mediation analysis"
    if "`t'"=="8" replace v1 = "Sample" if v3=="Full sample"
    if "`t'"=="8" replace v1 = "Marriage duration" if v3=="All years"
    if "`t'"=="C1" replace v1 = "Outcome" if v1=="Variables"

    * Keep group headings above the column numbers and N and R-squared last in each panel.
    gen panel = sum(substr(v1,1,7)=="Panel B")
    gen row = 0
    replace row = -3 if substr(v1,1,5)=="Table"
    replace row = -2 if inlist(v3,"Gender","Urban–rural","Mismatch formation")
    replace row = -1 if inlist("`t'","2A","5") & (v3=="(1)" | v1=="Variables")
    replace row = 1 if "`t'"=="C1" & inlist(v1,"Controls","Year FE","Province FE")
    replace row = 2 if inlist(v1,"Observations","R²")
    sort panel row, stable
    drop panel row

    * Combine the two panels of Table 2.
    if "`t'" == "2B" {
        forvalues j = 6(-1)3 {
            replace v`j' = "(" + string(`j'+2) + ")" if v3 == "(1)"
        }
        replace v1 = "" if v1=="Variables"
        save "$work/Table2B.dta", replace
        continue
    }
    if "`t'" == "2A" {
        append using "$work/Table2B.dta"
        local t 2
    }
    export delimited using "$out/Table`t'.csv", novarnames replace
}
display "Results saved in $out"
