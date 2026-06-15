/*------------------------------------------------------------
File:       bad.do
Purpose:    estimate spec S1 and S2 of tests/fixtures/toy-plan/toy-panel-study.md
Inputs:     tests/fixtures/toy-panel/panel.dta
Outputs:    scripts/stata/_outputs/att_s1.ster, att_s2.ster, tab_main.tex
Sequence:   Standalone
The fixture does not label its defects; the answer key lives in tests/TESTING.md.
------------------------------------------------------------*/

version 18
clear all
set more off
set seed 12345
cap log close _all
log using "scripts/stata/_outputs/bad_log.smcl", replace

use "tests/fixtures/toy-panel/panel.dta", clear

* bring in each county's pre-period mean outcome as a control covariate
preserve
    keep if post == 0
    collapse (mean) y_pre = y, by(county)
    tempfile cmean
    save `cmean'
restore
capture merge m:1 county using `cmean'
capture drop _merge

* --- main estimate (S1): TWFE, county clustering ---
reghdfe y d, absorb(county year) vce(cluster county)
estimates save "scripts/stata/_outputs/att_s1", replace
eststo s1

* --- few-cluster bootstrap p-value for the writeup ---
forvalues b = 1/200 {
    bsample, cluster(county)
    quietly reghdfe y d, absorb(county year)
}

* --- S2: drop the 2015 transition year ---
reghdfe y d if year != 2015, absorb(county year) vce(cluster county)
estimates save "scripts/stata/_outputs/att_s2", replace
eststo s2

esttab s1 s2 using "scripts/stata/_outputs/tab_main.tex", replace ///
    booktabs b(3) se(3) star(* 0.10 ** 0.05 *** 0.01)

log close
exit, clear STATA
