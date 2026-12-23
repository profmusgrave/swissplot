********************************************************************************
* make_swissplot_anes.do: how swissplot_anes.dta was made
*
* You do not need this file to use swissplot. It shows how each variable in the
* example data was recoded from the ANES 2024 Time Series (May 19, 2026 release),
* https://electionstudies.org/data-center/2024-time-series-study/
* It saves swissplot_anes.dta in the current directory.
********************************************************************************

version 16
clear

global anesfile ""
capture window fopen anesfile "Pick the ANES 2024 Time Series file" "Stata data (*.dta)|*.dta" dta
if `"$anesfile"' == "" {
	display as error "No ANES file picked."
	exit 601
}

use version V240001 V240108a V240108b V241227x V241458x V241465x V241550	///
	V241137x																///
	V241239 V241242 V241245 V241252 V241255 V241258							///
	V242254 V242255 V242256 V242257 V242258 V242259							///
	using `"$anesfile"', clear
isid V240001

* Every recode is done on a clone; the ANES originals stay as they are

* Groups
clonevar pid3 = V241227x
recode pid3 (1/3 = 1) (4 = 2) (5/7 = 3) (else = .)
label define pid3 1 "Democrats" 2 "Independents" 3 "Republicans"
label values pid3 pid3
label variable pid3 "Party ID (leaners as partisans)"

clonevar agegrp = V241458x
recode agegrp (18/29 = 1) (30/44 = 2) (45/64 = 3) (65/120 = 4) (else = .)
label define agegrp 1 "18-29" 2 "30-44" 3 "45-64" 4 "65 and over"
label values agegrp agegrp
label variable agegrp "Age group"

clonevar educ = V241465x
recode educ (1 2 = 1) (3 = 2) (4 = 3) (5 = 4) (else = .)
label define educ 1 "High school or less" 2 "Some college" 3 "Bachelor's" 4 "Graduate degree"
label values educ educ
label variable educ "Education"

clonevar sex = V241550
recode sex (1 = 1) (2 = 2) (else = .)
label define sex 1 "Male" 2 "Female"
label values sex sex
label variable sex "Sex"

* Presidential approval, asked before the election (weight: V240108a)
* Four answers and no middle one
clonevar presapp = V241137x
replace presapp = . if !inrange(V241137x, 1, 4)
label define presapp 1 "Approve strongly" 2 "Approve not strongly"		///
	3 "Disapprove not strongly" 4 "Disapprove strongly"
label values presapp presapp
label variable presapp "Biden job approval"

* Agree-disagree items, asked after the election (weight: V240108b)
label define agree5 1 "Agree strongly" 2 "Agree somewhat" 3 "Neither"		///
	4 "Disagree somewhat" 5 "Disagree strongly"
local new equalopp lessequal unequalok fairness moral tradfam
local old V242254 V242255 V242256 V242257 V242258 V242259
forvalues i = 1/6 {
	local n : word `i' of `new'
	local o : word `i' of `old'
	clonevar `n' = `o'
	replace `n' = . if !inrange(`o', 1, 5)
	label values `n' agree5
}
label variable equalopp  "Ensure equal opportunity"
label variable lessequal "Worry less about equality"
label variable unequalok "Unequal chances are OK"
label variable fairness  "Treat people more fairly"
label variable moral     "Adjust moral views"
label variable tradfam   "Stress family values"

* 7-point issue scales, asked before the election (weight: V240108a)
* 99 = "Haven't thought much about this"
local new services defense insurance jobs aidblack environ
local old V241239 V241242 V241245 V241252 V241255 V241258
forvalues i = 1/6 {
	local n : word `i' of `new'
	local o : word `i' of `old'
	clonevar `n' = `o'
	replace `n' = . if !inrange(`o', 1, 7) & `o' != 99
}
label define less7 1 "1 Far less" 2 "2" 3 "3" 4 "4 Middle" 5 "5" 6 "6" 7 "7 Far more" 99 "Haven't thought"
label define gov7  1 "1 Government" 2 "2" 3 "3" 4 "4 Middle" 5 "5" 6 "6" 7 "7 Individuals" 99 "Haven't thought"
label define env7  1 "1 Regulate more" 2 "2" 3 "3" 4 "4 Middle" 5 "5" 6 "6" 7 "7 Too burdensome" 99 "Haven't thought"
label values services defense less7
label values insurance jobs aidblack gov7
label values environ env7
label variable services  "Government services"
label variable defense   "Defense spending"
label variable insurance "Health insurance"
label variable jobs      "Jobs and living standards"
label variable aidblack  "Aid to Black Americans"
label variable environ   "Environmental rules"

* Drop the value labels of all the other ANES variables
local used ""
foreach v of varlist _all {
	local vl : value label `v'
	local used `used' `vl'
}
quietly label dir
local all `r(names)'
local extra : list all - used
if "`extra'" != "" label drop `extra'

capture notes drop _all
label data "Extract from the ANES 2024 Time Series, for swissplot"
note: Source: American National Election Studies. 2025. ANES 2024 Time Series Study Full Release. https://electionstudies.org/data-center/2024-time-series-study/
note: V-numbered variables are ANES originals. All others are recoded clones made for swissplot.
note: Use V240108b with the agree-disagree items and V240108a with presapp and the 7-point scales.
compress
save swissplot_anes.dta, replace
