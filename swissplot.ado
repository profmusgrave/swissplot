*! swissplot 0.7.1  23dec2026
*! Diverging stacked bars for Likert items, with the neutral category on its own baseline

program define swissplot, rclass
	version 16

	syntax varlist(numeric) [if] [in] [aweight fweight iweight pweight]		///
		[, OVER(varlist) OVER2(varname) BY(varname)							///
		NEUtral(numlist sort) DKNA(numlist sort) OMIT(numlist integer sort) NOGRAPH(numlist integer sort) METAcat(string asis) LEFTHigh NEUTRALHead(string asis) INTense					///
		LEGENDOrder(numlist) CATLabels(string asis) ITEMLabels(string asis)	///
		ROWLabels(string asis) GROUPLabels(string asis)						///
		PANELTitles(string asis) noLETters									///
		TOTals noNUMbers MINLabel(real 6) FORmat(string) noGUIdes noLEGend	///
		FCOLors(string asis) GRAYscale NUMColors(string asis)				///
		NUMSize(real 0) ROWSize(real 0) ITEMSize(real 10.5)					///
		HEADSize(real 9) PANELSize(real 13) LEGENDSize(real 8.5)			///
		BARWidth(real .88) COLs(integer 0) XSIZe(real 0) YSIZe(real 0)		///
		SCHeme(string) SORT(string) VERTical LEGENDPos(string)			///
		TItle(string asis) SUBtitle(string asis) NOTE(string asis)			///
		CAPtion(string asis) * ]

	if !inlist("`legendpos'", "", "right", "bottom") {
		display as error "legendpos() must be right or bottom"
		exit 198
	}
	if "`legendpos'" == "right" & "`vertical'" == "" {
		display as error "legendpos(right) works only with vertical"
		exit 198
	}
	* Titles and notes: twoway options, sized in points by swissplot_titles
	local ttltext ""
	foreach t in title subtitle note caption {
		if `"``t''"' != "" local ttltext `ttltext' `t'(``t'')
	}
	local ttlin   = 0
	local ttlopts ""
	local autoy   = (`ysize' == 0)
	marksample touse, novarlist

	* String variables in over(), over2(), and by() are encoded on the fly
	local enclabs ""
	foreach opt in over over2 by {
		local newlist ""
		foreach v of local `opt' {
			capture confirm string variable `v'
			if _rc == 0 {
				tempvar enc
				encode `v', generate(`enc') label(`enc')
				local enclabs `enclabs' `enc'
				local vl : variable label `v'
				if `"`vl'"' == "" local vl `v'
				label variable `enc' `"`vl'"'
				local newlist `newlist' `enc'
			}
			else local newlist `newlist' `v'
		}
		local `opt' `newlist'
	}
	markout `touse' `over2' `by'
	quietly count if `touse'
	if r(N) == 0 error 2000

	local nitem : word count `varlist'
	local nover : word count `over'
	local itemrows = (`nover' == 0)		// no over(): one row per variable
	if "`by'" != "" & `nover' > 1 {
		display as error "by() cannot be combined with more than one variable in over()"
		exit 198
	}
	foreach v of varlist `varlist' `over' `over2' `by' {
		capture assert `v' == int(`v') if `touse' & !missing(`v')
		if _rc != 0 {
			display as error "`v' must hold integer codes"
			exit 459
		}
	}
	if "`format'" == "" local format "%2.0f"
	if "`totals'" == "" {
		if `numsize' == 0 local numsize = 7.5
		if `rowsize' == 0 local rowsize = 8.5
	}
	else {
		if `numsize' == 0 local numsize = 6.5
		if `rowsize' == 0 local rowsize = 7.5
	}

	* ---------------------------------------------------------------------
	* 1. Which answers go left, right, and to the side?
	* ---------------------------------------------------------------------
	local cats ""
	foreach v of local varlist {
		quietly levelsof `v' if `touse', local(lv)
		local cats : list cats | lv
	}
	* omit() and nograph() go first, so that their values play no part in working out
	* the scale. omit() also drops them from the percentages; nograph() does not.
	local clash : list omit & nograph
	if "`clash'" != "" {
		display as error "value(s) `clash' are in both omit() and nograph()"
		exit 198
	}
	local hidden : list cats & nograph
	local aside `omit' `nograph'
	local cats : list cats - aside
	if "`cats'" == "" error 2000
	foreach away in omit nograph {
		foreach opt in neutral dkna {
			local clash : list `away' & `opt'
			if "`clash'" != "" {
				display as error "value(s) `clash' are in both `away'() and `opt'()"
				exit 198
			}
		}
	}
	numlist "`cats'", sort
	local cats `r(numlist)'
	local observed `cats'

	* Values that are observed or labeled; a labeled answer nobody chose still counts
	local labeled ""
	foreach v of local varlist {
		local vlab : value label `v'
		if "`vlab'" != "" {
			capture label list `vlab'
			if _rc == 0 {
				local lo = r(min)
				local hi = r(max)
				if r(k) > 0 & `hi' - `lo' <= 1000 {
					forvalues c = `lo'/`hi' {
						local lbl : label (`v') `c', strict
						if `"`lbl'"' != "" local labeled `labeled' `c'
					}
				}
			}
		}
	}
	local labeled : list labeled - aside
	local known : list cats | labeled
	local known : list known - dkna
	if "`known'" == "" {
		display as error "dkna() leaves no categories"
		exit 198
	}
	numlist "`known'", sort
	local known `r(numlist)'

	* Split the values into runs of consecutive codes
	local nrun = 0
	local prev ""
	foreach c of local known {
		local new = 1
		if "`prev'" != "" {
			if `c' == `prev' + 1 local new = 0
		}
		if `new' {
			local nrun = `nrun' + 1
			local run`nrun' ""
		}
		local run`nrun' `run`nrun'' `c'
		local prev `c'
	}

	* A one-code hole usually belongs to the scale: an answer nobody chose (filled
	* in), or a scale coded 1 2 4 5 (left as is). The exception is a single labeled
	* value beyond the hole, such as 7 "Don't know" after a 1-5 scale.
	local njoin = 1
	local join1 `run1'
	forvalues r = 2/`nrun' {
		local a : word count `join`njoin''
		local p : word `a' of `join`njoin''
		local b : word count `run`r''
		local q : word 1 of `run`r''
		local merge = 0
		if `q' == `p' + 2 {
			local hole = `p' + 1
			local gone : list hole in aside
			local plab : list posof "`p'" in labeled
			local qlab : list posof "`q'" in labeled
			if `plab' == 0 | `qlab' == 0 {
				local merge = 1
				if !`gone' local join`njoin' `join`njoin'' `hole'
			}
			else if min(`a', `b') > 1 local merge = 1
			else if `gone' & `b' > 1 & `p' >= 0 local merge = 1
		}
		if !`merge' {
			local njoin = `njoin' + 1
			local join`njoin' ""
		}
		local join`njoin' `join`njoin'' `run`r''
	}

	* The scale is the run with the most answers; observed values outside it are
	* apart from the scale and become the second neutral category
	local best = -1
	forvalues r = 1/`njoin' {
		local a : word count `join`r''
		local lo : word 1 of `join`r''
		local hi : word `a' of `join`r''
		local tally = 0
		foreach v of local varlist {
			quietly count if `touse' & `v' >= `lo' & `v' <= `hi'
			local tally = `tally' + r(N)
			foreach c of local aside {
				if `c' >= `lo' & `c' <= `hi' {
					quietly count if `touse' & `v' == `c'
					local tally = `tally' - r(N)
				}
			}
		}
		if `tally' > `best' {
			local best = `tally'
			local scale `join`r''
		}
	}
	local apart : list observed - scale
	local apart : list apart - neutral
	local apart : list apart - dkna

	local left  ""
	local right ""
	local headL ""
	local headR ""
	local headN ""

	if `"`metacat'"' != "" {
		local nword : word count `metacat'
		local nsub = 0
		local cur ""
		forvalues w = 1/`nword' {
			local tok : word `w' of `metacat'
			capture numlist `"`tok'"'
			if _rc == 0 {
				local cur `cur' `r(numlist)'
			}
			else {
				if "`cur'" == "" {
					display as error `"metacat(): no values before "`tok'""'
					exit 198
				}
				local nsub = `nsub' + 1
				numlist "`cur'", sort
				local sub`nsub' `r(numlist)'
				local sublab`nsub' `"`tok'"'
				local cur ""
			}
		}
		if "`cur'" != "" {
			display as error "metacat(): values `cur' have no label after them"
			exit 198
		}
		if `nsub' < 2 | `nsub' > 3 {
			display as error "metacat() needs two sides, plus at most one neutral group"
			exit 198
		}
		local gneut = 0
		if "`neutral'" != "" {
			forvalues g = 1/`nsub' {
				local same : list sub`g' === neutral
				if `same' local gneut = `g'
			}
			if `gneut' == 0 {
				display as error "neutral() must match one whole group in metacat()"
				exit 198
			}
			if `nsub' == 2 {
				display as error "metacat() needs a group on each side of neutral()"
				exit 198
			}
		}
		* Groups are placed by their codes, not by the order they are typed in
		forvalues g = 1/`nsub' {
			local n : word count `sub`g''
			local min`g' : word 1 of `sub`g''
			local max`g' : word `n' of `sub`g''
		}
		forvalues g = 1/`nsub' {
			forvalues h = 1/`nsub' {
				if `g' < `h' & `g' != `gneut' & `h' != `gneut' {
					if `max`g'' >= `min`h'' & `max`h'' >= `min`g'' {
						display as error `"metacat(): the values of "`sublab`g''" and "`sublab`h''" overlap (`sub`g'' and `sub`h'')"'
						if `nsub' == 3 & `gneut' == 0 {
							display as error "if one of these groups is neutral, name its values in neutral()"
						}
						exit 198
					}
				}
			}
		}
		if `nsub' == 3 & `gneut' == 0 {
			* The neutral group is the one with a group on either side of it
			forvalues g = 1/3 {
				local below = (`min1' < `min`g'') + (`min2' < `min`g'') + (`min3' < `min`g'')
				if `below' == 1 local gneut = `g'
			}
			local neutral `sub`gneut''
		}
		* Low codes go left; lefthigh switches the sides further down
		local glow = 0
		local ghigh = 0
		forvalues g = 1/`nsub' {
			if `g' == `gneut' local headN `"`sublab`g''"'
			else if `glow' == 0 local glow = `g'
			else local ghigh = `g'
		}
		if `min`glow'' > `min`ghigh'' {
			local g = `glow'
			local glow = `ghigh'
			local ghigh = `g'
		}
		local left  `sub`glow''
		local right `sub`ghigh''
		local headL `"`sublab`glow''"'
		local headR `"`sublab`ghigh''"'
	}
	else {
		local core : list neutral & scale
		local nc : word count `scale'
		if `nc' < 2 {
			display as error "the scale needs at least two categories"
			exit 198
		}
		local half = int(`nc'/2)
		if "`core'" == "" & mod(`nc', 2) == 0 {
			* Even number of categories: no middle, so split in half
			forvalues i = 1/`nc' {
				local c : word `i' of `scale'
				if `i' <= `half' local left `left' `c'
				else local right `right' `c'
			}
			display as text "(even number of categories, so no middle one; split into `left' and `right')"
		}
		else {
			if "`core'" == "" {
				if "`neutral'" != "" {
					display as error "neutral() is outside the scale, and the scale has a middle category"
					display as error "add it to neutral(), or use metacat()"
					exit 198
				}
				local mid = `half' + 1
				local neutral : word `mid' of `scale'
				local core `neutral'
				local midlab `neutral'
				foreach v of local varlist {
					if `"`midlab'"' == "`neutral'" local midlab : label (`v') `neutral'
				}
				if `"`midlab'"' == "`neutral'" display as text "(neutral category assumed to be `neutral')"
				else display as text `"(neutral category assumed to be `neutral', "`midlab'")"'
			}
			local ncore : word count `core'
			local lo : word 1 of `core'
			local hi : word `ncore' of `core'
			foreach c of local scale {
				if `c' < `lo' local left `left' `c'
				if `c' > `hi' local right `right' `c'
			}
			if "`left'" == "" | "`right'" == "" {
				display as error "neutral() leaves nothing on one side; use metacat() instead"
				exit 198
			}
		}
		local cats `scale'
	}

	* lefthigh: the high codes go on the left
	if "`lefthigh'" != "" {
		local hold  `left'
		local left  `right'
		local right `hold'
		local hold  `"`headL'"'
		local headL `"`headR'"'
		local headR `"`hold'"'
	}

	* The second neutral category: dkna(), plus any value apart from the scale
	local placed `left' `neutral' `right'
	local apart : list apart - placed
	foreach c of local apart {
		local aplab `c'
		foreach v of local varlist {
			if `"`aplab'"' == "`c'" local aplab : label (`v') `c'
		}
		if `"`aplab'"' == "`c'" display as text "(`c' is apart from the scale, so it is shown as a second neutral category)"
		else display as text `"(`c', "`aplab'", is apart from the scale, so it is shown as a second neutral category)"'
	}
	local second `dkna' `apart'
	local nfirst : word count `neutral'
	local neutral `neutral' `second'

	local placed `left' `neutral' `right'
	foreach away in omit nograph {
		local clash : list `away' & placed
		if "`clash'" != "" {
			display as error "value(s) `clash' are in both `away'() and metacat()"
			exit 198
		}
	}
	if "`hidden'" != "" {
		display as text "(not drawn but counted in the percentages: `hidden'; the bars in a row add to less than 100)"
	}
	local dups : list dups placed
	if "`dups'" != "" {
		display as error "value(s) `dups' placed more than once"
		exit 198
	}
	local stray : list observed - placed
	if "`stray'" != "" {
		display as error "value(s) `stray' appear in the data but are not assigned to a side"
		exit 198
	}
	numlist "`placed'", sort
	local cats `r(numlist)'
	local ncat : word count `cats'

	* sort(): which answers decide the order of the rows
	local sortby ""
	if `"`sort'"' != "" {
		swissplot_sort `sort'
		local sortby      `s(by)'
		local sortreverse `s(reverse)'
		local sortwithin  `s(within)'
		local sortlast    `s(last)'
		if !inlist("`sortby'", "left", "right", "neutral", "net") {
			capture numlist "`sortby'", integer
			if _rc != 0 {
				display as error "sort() takes left, right, neutral, net, or answer values such as 4 5"
				exit 198
			}
			local sortby `r(numlist)'
			local bad : list sortby - cats
			if "`bad'" != "" {
				display as error "sort(): `bad' is not a category"
				exit 198
			}
		}
		if "`sortby'" == "neutral" & "`neutral'" == "" {
			display as error "sort(neutral): there is no neutral category"
			exit 198
		}
		if "`sortlast'" != "" & `itemrows' {
			display as error "sort(, last()) needs over()"
			exit 198
		}
	}

	* Strongest to mildest on each side (strongest = farthest from the other side)
	local l1 : word 1 of `left'
	local r1 : word 1 of `right'
	local leftrev ""
	foreach c of local left {
		local leftrev `c' `leftrev'
	}
	local rightrev ""
	foreach c of local right {
		local rightrev `c' `rightrev'
	}
	if `l1' < `r1' {
		local Lstrong `left'
		local Lmild   `leftrev'
		local Rstrong `rightrev'
		local Rmild   `right'
	}
	else {
		local Lstrong `leftrev'
		local Lmild   `left'
		local Rstrong `right'
		local Rmild   `rightrev'
	}
	* Order from the zero line outward
	if "`intense'" != "" {
		local Lin  `Lstrong'
		local Lout `Lmild'
		local Rin  `Rstrong'
	}
	else {
		local Lin  `Lmild'
		local Lout `Lstrong'
		local Rin  `Rmild'
	}
	local visual `neutral' `Lout' `Rin'

	local autoorder = ("`legendorder'" == "")
	if `autoorder' local legendorder `visual'
	local bad : list legendorder - cats
	if "`bad'" != "" {
		display as error "legendorder(): `bad' is not a category"
		exit 198
	}

	* ---------------------------------------------------------------------
	* 2. Labels and colors, indexed 1 to ncat in ascending order of value
	* ---------------------------------------------------------------------
	* Answer labels: from the first variable in varlist that labels the value
	forvalues i = 1/`ncat' {
		local c : word `i' of `cats'
		local cl`i' `c'
		foreach v of local varlist {
			if `"`cl`i''"' == "`c'" local cl`i' : label (`v') `c'
		}
	}
	if `"`catlabels'"' != "" {
		local nword : word count `catlabels'
		if mod(`nword', 2) != 0 {
			display as error `"catlabels() takes pairs, such as 1 "Strongly oppose""'
			exit 198
		}
		forvalues w = 1(2)`nword' {
			local c : word `w' of `catlabels'
			local i : list posof "`c'" in cats
			if `i' == 0 {
				display as error "catlabels(): `c' is not a category"
				exit 198
			}
			local w2 = `w' + 1
			local cl`i' : word `w2' of `catlabels'
		}
	}
	if `"`headN'"' == "" & `nfirst' > 0 {
		local c : word 1 of `neutral'
		local i : list posof "`c'" in cats
		local headN `"`cl`i''"'
	}
	local nsecond : word count `second'
	if `nsecond' > 0 {
		local c : word 1 of `second'
		local i : list posof "`c'" in cats
		local head2 `"`cl`i''"'
		if `nsecond' > 1 local head2 "Other"
		if `"`headN'"' == "" local headN `"`head2'"'
		else {
			* Kept in two parts as well, in case the heading has to wrap
			local headN1 `"`headN' /"'
			local headN2 `"`head2'"'
			local headN  `"`headN' / `head2'"'
		}
	}
	* neutralhead() replaces the whole heading; "" leaves it out
	if `"`neutralhead'"' != "" {
		local headN `neutralhead'
		local headN1 ""
		local headN2 ""
	}

	* Colors. Each side has one base color, and answers on the same side differ only
	* in opacity: strongest at 100%, mildest at 40%. The first neutral category is gs10
	* and the second gs6; with fcolors(), the second is the neutral color at 50%. Grayscale has one hue, so there the sides differ in darkness instead.
	local nL : word count `left'
	local nR : word count `right'
	local nN : word count `neutral'
	local nside = 2 + (`nN' > 0)
	local nword : word count `fcolors'
	local baseL orange_red
	local baseN gs10
	local baseR emerald
	if `nword' > 0 & `nword' != `ncat' & `nword' != `nside' {
		display as error "fcolors() needs `nside' colors, one per column from left side to right side (neutral second),"
		display as error "or `ncat' colors, one per category from lowest to highest"
		exit 198
	}
	if `nword' == `nside' {
		local baseL : word 1 of `fcolors'
		local baseR : word `nside' of `fcolors'
		if `nside' == 3 local baseN : word 2 of `fcolors'
	}
	foreach side in L N R {
		local members `neutral'
		if "`side'" != "N" local members ``side'strong'
		local k = 0
		foreach c of local members {
			local i : list posof "`c'" in cats
			local op = round(100 - 60*`k'/max(`n`side'' - 1, 1))
			if "`side'" == "N" local op = max(round(100/2^`k'), 10)
			local hue `base`side''
			if "`side'" == "N" & `nword' != `nside' & `k' >= `nfirst' {
				local hue gs6
				local op = max(round(100/2^(`k' - `nfirst')), 10)
			}
			local fc`i' `hue'
			if `op' < 100 local fc`i' `hue'%`op'
			if "`grayscale'" != "" & `nword' == 0 {
				if "`side'" == "L" local g = round(1 + 5*`k'/max(`nL' - 1, 1))
				if "`side'" == "N" local g = max(12 - 3*`k', 6)
				if "`side'" == "R" local g = round(16 - 2*`k'/max(`nR' - 1, 1))
				local fc`i' gs`g'
			}
			local k = `k' + 1
		}
	}
	if `nword' == `ncat' & `nword' != `nside' {
		forvalues i = 1/`ncat' {
			local fc`i' : word `i' of `fcolors'
		}
	}
	* Numbers inside the bars: white on dark, mostly opaque fills; black otherwise
	forvalues i = 1/`ncat' {
		local nc`i' black
		local hue `"`fc`i''"'
		local op = 100
		local pc = strpos(`"`fc`i''"', "%")
		if `pc' > 0 {
			local hue = substr(`"`fc`i''"', 1, `pc' - 1)
			local op  = real(substr(`"`fc`i''"', `pc' + 1, 3))
		}
		local dark = 0
		forvalues g = 0/8 {
			if "`hue'" == "gs`g'" local dark = 1
		}
		if inlist("`hue'", "black", "navy", "maroon", "cranberry", "blue", "red") local dark = 1
		if inlist("`hue'", "dkgreen", "emerald", "forest_green", "purple", "teal", "dknavy") local dark = 1
		if `dark' & `op' >= 65 local nc`i' white
	}
	if `"`numcolors'"' != "" {
		local nword : word count `numcolors'
		if `nword' != `ncat' {
			display as error "numcolors() needs `ncat' colors, one per category from lowest to highest"
			exit 198
		}
		forvalues i = 1/`ncat' {
			local nc`i' : word `i' of `numcolors'
		}
	}

	* Items: one block per variable in varlist
	forvalues i = 1/`nitem' {
		local v : word `i' of `varlist'
		local il`i' : variable label `v'
		if `"`il`i''"' == "" local il`i' `v'
	}
	if `"`itemlabels'"' != "" {
		local nword : word count `itemlabels'
		if `nword' != `nitem' {
			display as error "itemlabels() needs `nitem' labels"
			exit 198
		}
		forvalues i = 1/`nitem' {
			local il`i' : word `i' of `itemlabels'
		}
	}
	local showitem = (`nitem' > 1 | `"`itemlabels'"' != "")

	* Rows: the levels of each variable in over(), or the items themselves
	local nrowtot = 0
	local maxrow  = 0
	if `itemrows' {
		local showitem = 0
		local nrow1 = `nitem'
		forvalues k = 1/`nitem' {
			local rl1_`k' `"`il`k''"'
		}
		local nrowtot = `nitem'
		local maxrow  = `nitem'
	}
	forvalues j = 1/`nover' {
		local v : word `j' of `over'
		quietly levelsof `v' if `touse', local(xlev`j')
		local nrow`j' : word count `xlev`j''
		forvalues k = 1/`nrow`j'' {
			local c : word `k' of `xlev`j''
			local rl`j'_`k' : label (`v') `c'
		}
		local nrowtot = `nrowtot' + `nrow`j''
		local maxrow  = max(`maxrow', `nrow`j'')
	}
	local nrowvar = max(`nover', 1)
	if `"`rowlabels'"' != "" {
		local nword : word count `rowlabels'
		if `nword' != `nrowtot' {
			display as error "rowlabels() needs `nrowtot' labels, in the order of over()"
			exit 198
		}
		local w = 0
		forvalues j = 1/`nrowvar' {
			forvalues k = 1/`nrow`j'' {
				local w = `w' + 1
				local rl`j'_`k' : word `w' of `rowlabels'
			}
		}
	}
	local maxlen = 1
	forvalues j = 1/`nrowvar' {
		forvalues k = 1/`nrow`j'' {
			local maxlen = max(`maxlen', ustrlen(`"`rl`j'_`k''"'))
		}
	}

	* Row groups: the levels of over2()
	local ngroup = 1
	if "`over2'" != "" {
		quietly levelsof `over2' if `touse', local(glev)
		local ngroup : word count `glev'
		forvalues k = 1/`ngroup' {
			local c : word `k' of `glev'
			local gl`k' : label (`over2') `c'
		}
		if `"`grouplabels'"' != "" {
			local nword : word count `grouplabels'
			if `nword' != `ngroup' {
				display as error "grouplabels() needs `ngroup' labels"
				exit 198
			}
			forvalues k = 1/`ngroup' {
				local gl`k' : word `k' of `grouplabels'
			}
		}
	}

	* Distance between groups of rows: wide enough for the rotated group name
	local gpitch = `maxrow' + .6
	if "`over2'" != "" {
		forvalues k = 1/`ngroup' {
			local need = .4 + .52*`rowsize'*ustrlen(`"`gl`k''"')/(1.43*max(`rowsize', 8.5))
			local gpitch = max(`gpitch', `need')
		}
	}
	local gpad = (`gpitch' - .6 - `maxrow')/2

	* Panels: the levels of by(), or the variables in over()
	if "`by'" != "" {
		quietly levelsof `by' if `touse', local(blev)
		local npanel : word count `blev'
		forvalues p = 1/`npanel' {
			local c : word `p' of `blev'
			local pl`p' : label (`by') `c'
		}
	}
	else {
		local npanel = `nrowvar'
		if !`itemrows' {
			forvalues p = 1/`npanel' {
				local v : word `p' of `over'
				local pl`p' : variable label `v'
				if `"`pl`p''"' == "" local pl`p' `v'
			}
		}
	}
	if `"`paneltitles'"' != "" {
		local nword : word count `paneltitles'
		if `nword' != `npanel' {
			display as error "paneltitles() needs `npanel' titles"
			exit 198
		}
		forvalues p = 1/`npanel' {
			local pl`p' : word `p' of `paneltitles'
		}
	}
	local showpanel = (`npanel' > 1 | `"`paneltitles'"' != "")
	local autocols = (`cols' < 1)
	if `autocols' local cols = 2
	local cols   = min(`cols', `npanel')
	local prows  = ceil(`npanel'/`cols')

	* ---------------------------------------------------------------------
	* 3. Shares: one observation per bar
	* ---------------------------------------------------------------------
	foreach l of local enclabs {
		capture label drop `l'
	}
	preserve
	quietly {
		keep if `touse'
		local i = 0
		foreach v of local varlist {
			local i = `i' + 1
			gen double _ls_y`i' = `v'
		}
		local j = 0
		foreach v of local over {
			local j = `j' + 1
			gen double _ls_x`j' = `v'
		}
		gen double _ls_g = 1
		if "`over2'" != "" replace _ls_g = `over2'
		gen double _ls_b = 1
		if "`by'" != "" replace _ls_b = `by'
		gen double _ls_w = 1
		if "`weight'" != "" replace _ls_w `exp'
		keep _ls_*

		gen long id = _n
		expand `nitem'
		bysort id: gen long item = _n
		gen double resp = .
		forvalues i = 1/`nitem' {
			replace resp = _ls_y`i' if item == `i'
		}
		gen long panel = 1
		if `nover' > 1 {
			expand `nover'
			bysort id item: replace panel = _n
		}
		if "`by'" != "" {
			forvalues p = 1/`npanel' {
				local c : word `p' of `blev'
				replace panel = `p' if _ls_b == `c'
			}
		}
		gen long ov = panel
		if "`by'" != "" replace ov = 1
		gen long row = .
		if `itemrows' {
			replace row  = item
			replace item = 1
			local nitem  = 1
		}
		else {
			forvalues j = 1/`nover' {
				forvalues k = 1/`nrow`j'' {
					local c : word `k' of `xlev`j''
					replace row = `k' if ov == `j' & _ls_x`j' == `c'
				}
			}
		}
		gen long grp = 1
		if "`over2'" != "" {
			forvalues k = 1/`ngroup' {
				local c : word `k' of `glev'
				replace grp = `k' if _ls_g == `c'
			}
		}
		foreach c of local omit {
			replace resp = . if resp == `c'
		}
		drop if missing(resp) | missing(row)

		local shares ""
		forvalues i = 1/`ncat' {
			local c : word `i' of `cats'
			gen double p`i' = 100*(resp == `c')
			local shares `shares' p`i'
		}
		gen long n = 1
		local wt ""
		if "`weight'" != "" local wt [`weight' = _ls_w]
		collapse (mean) `shares' (rawsum) n `wt', by(panel ov item grp row)

		gen double sumL = 0
		foreach c of local left {
			local i : list posof "`c'" in cats
			replace sumL = sumL + p`i'
		}
		gen double sumN = 0
		foreach c of local neutral {
			local i : list posof "`c'" in cats
			replace sumN = sumN + p`i'
		}
		gen double sumR = 0
		foreach c of local right {
			local i : list posof "`c'" in cats
			replace sumR = sumR + p`i'
		}
		gen rowlab = ""
		forvalues j = 1/`nrowvar' {
			forvalues k = 1/`nrow`j'' {
				replace rowlab = `"`rl`j'_`k''"' if ov == `j' & row == `k'
			}
		}
		gen itemlab = ""
		forvalues i = 1/`nitem' {
			replace itemlab = `"`il`i''"' if item == `i'
		}
		gen grplab = ""
		if "`over2'" != "" {
			forvalues k = 1/`ngroup' {
				replace grplab = `"`gl`k''"' if grp == `k'
			}
		}

		* sort(): renumber the rows, largest share first. Row labels are already set.
		if "`sortby'" != "" {
			gen double skey = 0
			if "`sortby'" == "left"         replace skey = sumL
			else if "`sortby'" == "right"   replace skey = sumR
			else if "`sortby'" == "neutral" replace skey = sumN
			else if "`sortby'" == "net"     replace skey = sumR - sumL
			else {
				foreach c of local sortby {
					local i : list posof "`c'" in cats
					replace skey = skey + p`i'
				}
			}
			* One order for every block and panel, from the average across them,
			* unless each block is sorted within itself
			if "`sortwithin'" == "" {
				bysort ov row: egen double sval = mean(skey)
			}
			else gen double sval = skey
			replace sval = round(sval, .00001)
			if "`sortreverse'" == "" replace sval = -sval
			gen byte slast = 0
			if "`sortlast'" != "" {
				forvalues j = 1/`nover' {
					forvalues k = 1/`nrow`j'' {
						local c : word `k' of `xlev`j''
						local islast : list c in sortlast
						if `islast' replace slast = 1 if ov == `j' & row == `k'
					}
				}
			}
			if "`sortwithin'" == "" {
				bysort ov slast sval row: gen byte sfirst = (_n == 1)
				by ov: gen long newrow = sum(sfirst)
			}
			else bysort panel item grp (slast sval row): gen long newrow = _n
			replace row = newrow
		}

		if "`vertical'" != "" {
			* -------------------------------------------------------------
			* 4a. Vertical layout. The right side goes up and the left side down, and
			*     neutral answers stand on their own line at the bottom.
			*     Across, columns are 1 apart and cp = points per column.
			*     Up, bars are in percentage points and vp = points per percentage point.
			* -------------------------------------------------------------
			foreach side in L N R {
				summarize sum`side', meanonly
				local max`side' = r(max)
			}
			local hasneut = ("`neutral'" != "")
			local ncell = _N
			local dototal = ("`totals'" != "")

			* Headings go in the left margin, wrapped at 15 characters
			local headpt = 0
			foreach side in L N R {
				local hl`side' = 0
				local k = 1
				local t : piece 1 15 of `"`head`side''"', nobreak
				while `"`t'"' != "" {
					local hl`side' = `k'
					local hd`side'_`k' `"`t'"'
					local headpt = max(`headpt', .52*`headsize'*ustrlen(`"`t'"'))
					local k = `k' + 1
					local t : piece `k' 15 of `"`head`side''"', nobreak
				}
			}
			local headpt = `headpt' + 8

			* Longest row label, and the longest word in any of them
			local wordpt = 0
			local fullpt = 0
			forvalues o = 1/`ncell' {
				local t = rowlab[`o']
				local fullpt = max(`fullpt', .52*`rowsize'*ustrlen(`"`t'"'))
				local k : word count `t'
				forvalues w = 1/`k' {
					local tw : word `w' of `t'
					local wordpt = max(`wordpt', .52*`rowsize'*ustrlen(`"`tw'"') + 1)
				}
			}

			* Widest legend key, for a legend at the right
			local nkey : word count `legendorder'
			local keypt = 0
			forvalues k = 1/`nkey' {
				local c : word `k' of `legendorder'
				local i : list posof "`c'" in cats
				local keypt = max(`keypt', 21 + .52*`legendsize'*ustrlen(`"`cl`i''"'))
			}

			* Column width: as many panels per line as the row labels allow. The figure is
			* at most 7 inches wide, or 7.5 with the legend at the right.
			local gp = `maxrow' + .6
			local across = `nitem'*`ngroup'*`gp'
			local colsgiven = `cols'
			foreach where in bottom right {
				local side_`where' = 0
				local xmax = 7
				if "`where'" == "right" {
					local side_`where' = `keypt'
					local xmax = 7.5
				}
				if `xsize' != 0 local xmax = `xsize'
				local room = 72*.962*`xmax' - `headpt' - 2 - `side_`where''
				local cols_`where' = `colsgiven'
				if `autocols' local cols_`where' = `npanel'
				local cp_`where' = `room'/(`cols_`where''*`across' + .3*(`cols_`where'' - 1))
				if `autocols' {
					while `cols_`where'' > 1 & `cp_`where'' < `wordpt' {
						local cols_`where' = `cols_`where'' - 1
						local cp_`where' = `room'/(`cols_`where''*`across' + .3*(`cols_`where'' - 1))
					}
				}
			}
			* The legend goes at the right, unless that would squeeze the columns
			local where `legendpos'
			if "`legend'" == "nolegend" local where bottom
			if "`where'" == "" {
				local where right
				if `cols_right' < `cols_bottom' local where bottom
				if `cp_right' < `wordpt' & `cp_bottom' >= `wordpt' local where bottom
				if `cp_right' < 14 local where bottom
			}
			local cols   = `cols_`where''
			local cp     = `cp_`where''
			local sidept = `side_`where''
			local prows  = ceil(`npanel'/`cols')
			local ncol   = `cols'*`across' + .3*(`cols' - 1)
			if `xsize' == 0 {
				local cpfit = `cp'
				local cp = min(`cpfit', max(44, min(`fullpt' + 6, 80)))
				if "`where'" == "bottom" local cp = max(`cp', min(`cpfit', (300 - `headpt' - 2)/`ncol'))
			}
			local wpt = `headpt' + 2 + `cp'*`ncol' + `sidept'
			if `xsize' == 0 local xsize = round(`wpt'/(72*.962), .01)
			* At the right, the legend runs from top to bottom like the segments
			if "`where'" == "right" & `autoorder' {
				local flip ""
				foreach c of local legendorder {
					local flip `c' `flip'
				}
				local legendorder `flip'
			}
			if `cp' < 10 {
				noisily display as error "not enough width for the columns; raise xsize(), lower cols(), or drop vertical"
				exit 198
			}

			* Row labels wrap under their columns, or turn sideways if a word is too wide
			local turn = (`cp' < `wordpt')
			local width = max(int((`cp' - 1)/(.52*`rowsize')), 1)
			local nrl = 1
			gen rlab1 = rowlab
			if !`turn' {
				replace rlab1 = ""
				forvalues o = 1/`ncell' {
					local t = rowlab[`o']
					local k = 1
					local tw : piece 1 `width' of `"`t'"', nobreak
					while `"`tw'"' != "" {
						if `k' > `nrl' {
							gen rlab`k' = ""
							local nrl = `k'
						}
						replace rlab`k' = `"`tw'"' in `o'
						local k = `k' + 1
						local tw : piece `k' `width' of `"`t'"', nobreak
					}
				}
			}
			local rlabpt = 4 + 1.15*`rowsize'*`nrl'
			if `turn' local rlabpt = 4 + `fullpt'

			* Names of row groups go under the row labels, and item titles above the bars
			local ngl = 0
			local nil = 0
			local gwidth = max(int(`gp'*`cp'/(.56*`rowsize')), 1)
			local iwidth = max(int(`ngroup'*`gp'*`cp'/(.56*`itemsize')), 1)
			foreach what in g i {
				if "`what'" == "g" & "`over2'" == "" continue
				if "`what'" == "i" & !`showitem' continue
				local source grplab
				if "`what'" == "i" local source itemlab
				forvalues o = 1/`ncell' {
					local t = `source'[`o']
					local k = 1
					local tw : piece 1 ``what'width' of `"`t'"', nobreak
					while `"`tw'"' != "" {
						if `k' > `n`what'l' {
							gen `what'lab`k' = ""
							local n`what'l = `k'
						}
						replace `what'lab`k' = "{bf:" + `"`tw'"' + "}" in `o'
						local k = `k' + 1
						local tw : piece `k' ``what'width' of `"`t'"', nobreak
					}
				}
			}
			local labpt = `rlabpt' + 1.15*`rowsize'*`ngl' + 3*(`ngl' > 0)

			* Legend keys under the graph, wrapped if too long
			local ksum = 0
			local kmax = 0
			forvalues k = 1/`nkey' {
				local c : word `k' of `legendorder'
				local i : list posof "`c'" in cats
				local kw`k' = 11 + .52*`legendsize'*ustrlen(`"`cl`i''"') + 16
				local ksum = `ksum' + `kw`k''
				local kmax = max(`kmax', `kw`k'')
			}
			local klim = `wpt'
			if `ksum' - 16 > `wpt' local klim = min(`wpt', `ksum'/ceil(`ksum'/`wpt') + `kmax'/2)
			local krow = 1
			local kpt  = 0
			forvalues k = 1/`nkey' {
				if `kpt' + `kw`k'' - 16 > `klim' & `kpt' > 0 {
					local kwid`krow' = `kpt' - 16
					local krow = `krow' + 1
					local kpt  = 0
				}
				local krow`k' = `krow'
				local kbeg`k' = `kpt'
				local kpt = `kpt' + `kw`k''
			}
			local kwid`krow' = `kpt' - 16
			local legpt = 0
			if "`legend'" != "nolegend" & "`where'" == "bottom" local legpt = 14 + 12.5*`krow'

			* Bar height: 1.6 points per percentage point, or less if the figure would be
			* taller than 9 inches; ysize() overrides this
			local totpt  = 1.35*`rowsize'*`dototal'
			local headup = 4 + 1.2*`itemsize'*`nil' + 1.7*`panelsize'*`showpanel'
			local line   = 1.15*`headsize'
			local vp     = 1.6
			if !`autoy' & `"`ttltext'"' != "" swissplot_titles, xsize(`xsize') ysize(`ysize') `ttltext'
			forvalues pass = 1/3 {
				local gappt = 6*`hasneut'
				if `hasneut' local gappt = max(`gappt', `line'*(`hlN' + `hlL') + 6 - (`maxL' + `maxN')*`vp' - `totpt')
				local padpt = max(0, `line'*`hlR' + 3 - `maxR'*`vp' - `totpt')
				local fixed = `prows'*(2*`totpt' + `gappt' + `padpt' + `labpt' + `headup') + 14*(`prows' - 1) + `legpt'
				local ymax  = 9
				if `ysize' != 0 local ymax = `ysize' - `ttlin'
				local vfit = (72*`ymax' - 20 - `fixed')/(`prows'*(`maxL' + `maxN' + `maxR'))
				local vp   = `vfit'
				if `ysize' == 0 local vp = min(1.6, `vfit')
				if `vp' < .4 {
					noisily display as error "not enough height for the bars; raise ysize() or cols()"
					exit 198
				}
			}
			local above = `maxR'*`vp' + `totpt' + `padpt' + `headup'
			local base  = `maxL'*`vp' + `totpt' + `gappt' + `maxN'*`vp'
			local pitch = `above' + `base' + `labpt' + 14
			local ytop  = `above'/`vp'
			local ybars = -(`prows'*`pitch' - 14 - `above')/`vp'
			local ylo   = `ybars' - `legpt'/`vp'
			* A legend at the right is centered on the height of the graph
			local ymid  = (`above' - `headup' - `padpt' - (`prows' - 1)*`pitch' - `base')/2
			if "`where'" == "right" {
				local ytop = max(`ytop', (`ymid' + 6.25*`nkey')/`vp')
				local ylo  = min(`ylo', (`ymid' - 6.25*`nkey')/`vp')
			}
			local xleft = -`headpt'/`cp'
			local xend  = `xleft' + `wpt'/`cp'
			if `ysize' == 0 local ysize = round(.28 + (`ytop' - `ylo')*`vp'/72, .01)

			gen double xo = mod(panel - 1, `cols')*(`across' + .3)
			gen double y0 = -floor((panel - 1)/`cols')*`pitch'/`vp'
			gen double yb = y0 - `base'/`vp'
			gen double nrow = .
			forvalues j = 1/`nrowvar' {
				replace nrow = `nrow`j'' if ov == `j'
			}
			gen double xbk = xo + (item - 1)*`ngroup'*`gp'
			gen double xc  = xbk + (grp - 1)*`gp' + (`maxrow' - nrow)/2 + row - .2
			gen double xax0 = xbk + .05
			gen double xax1 = xbk + `ngroup'*`gp' - .05
			gen double xgrp = xbk + (grp - .5)*`gp'
			bysort panel item grp (row): gen byte onegrp = (_n == 1)
			bysort panel item (grp row): gen byte oneitem = (_n == 1)

			* Segment ends, working outward from each line
			gen double cum = 0
			foreach c of local Lin {
				local i : list posof "`c'" in cats
				gen double hi`i' = y0 - cum
				replace cum = cum + p`i'
				gen double lo`i' = y0 - cum
			}
			replace cum = 0
			foreach c of local Rin {
				local i : list posof "`c'" in cats
				gen double lo`i' = y0 + cum
				replace cum = cum + p`i'
				gen double hi`i' = y0 + cum
			}
			replace cum = 0
			foreach c of local neutral {
				local i : list posof "`c'" in cats
				gen double lo`i' = yb + cum
				replace cum = cum + p`i'
				gen double hi`i' = yb + cum
			}
			forvalues i = 1/`ncat' {
				gen double mid`i' = (lo`i' + hi`i')/2
				gen t`i' = ""
				replace t`i' = string(p`i', "`format'") if p`i' >= `minlabel'
				* Drop numbers that do not fit their segment
				replace t`i' = "" if .75*`numsize' + 1.5 > p`i'*`vp'
				replace t`i' = "" if .556*`numsize'*ustrlen(t`i') + 1 > `barwidth'*`cp'
			}
			gen double yg0 = yb + sumN
			gen double yg1 = y0 - sumL - `totpt'/`vp'
			gen double yL  = y0 - sumL - .65*`rowsize'/`vp'
			gen double yR  = y0 + sumR + .65*`rowsize'/`vp'
			gen tL = "{bf:" + string(sumL, "`format'") + "%}"
			gen tR = "{bf:" + string(sumR, "`format'") + "%}"
			forvalues k = 1/`nrl' {
				gen double yrl`k' = yb - (4 + 1.15*`rowsize'*(`k' - .5))/`vp'
			}
			if `turn' replace yrl1 = yb - (4 + .26*`rowsize'*ustrlen(rlab1))/`vp'
			forvalues k = 1/`ngl' {
				gen double ygl`k' = yb - (`rlabpt' + 3 + 1.15*`rowsize'*(`k' - .5))/`vp'
			}
			forvalues k = 1/`nil' {
				gen double yil`k' = y0 + (`above' - `headup' + 4 + 1.2*`itemsize'*(`nil' - `k' + .5))/`vp'
			}

			if "`legend'" != "nolegend" {
				local nnew = `ncell' + `nkey'
				set obs `nnew'
				gen long key = _n - `ncell' if _n > `ncell'
				gen double xk0 = .
				gen double yk  = .
				gen tk = ""
				forvalues k = 1/`nkey' {
					local c : word `k' of `legendorder'
					local i : list posof "`c'" in cats
					local r = `krow`k''
					replace xk0 = `xleft' + ((`wpt' - `kwid`r'')/2 + `kbeg`k'')/`cp' if key == `k'
					replace yk  = `ybars' - (14 + 12.5*(`r' - 1))/`vp' if key == `k'
					if "`where'" == "right" {
						replace xk0 = `xleft' + (`wpt' - `keypt' + 12)/`cp' if key == `k'
						replace yk  = (`ymid' + 12.5*((`nkey' + 1)/2 - `k'))/`vp' if key == `k'
					}
					replace tk  = `"`cl`i''"' if key == `k'
				}
				gen double xk1 = xk0 + 7/`cp'
				gen double xk2 = xk1 + 2/`cp'
			}

			* -------------------------------------------------------------
			* 5a. Draw the vertical graph
			* -------------------------------------------------------------
			local box  fintensity(100) lcolor(gs6) lwidth(vthin)
			local axis lcolor(gs2) lwidth(thin)
			local none msymbol(i) mlabgap(0) mlabcolor(black)

			local plots ""
			if `hasneut' & "`guides'" != "noguides" {
				local plots (pcspike yg0 xc yg1 xc, lcolor(gs13) lwidth(vthin))
			}
			forvalues i = 1/`ncat' {
				local plots `plots' (rbar lo`i' hi`i' xc, `box' barwidth(`barwidth') fcolor("`fc`i''"))
			}
			local plots `plots' (pcspike y0 xax0 y0 xax1 if oneitem == 1, `axis')
			if `hasneut' {
				local plots `plots' (pcspike yb xax0 yb xax1 if oneitem == 1, `axis')
			}
			if "`numbers'" != "nonumbers" {
				forvalues i = 1/`ncat' {
					local plots `plots' (scatter mid`i' xc, msymbol(i) mlabel(t`i') mlabposition(0) mlabsize(`numsize'pt) mlabcolor("`nc`i''"))
				}
			}
			local angle ""
			if `turn' local angle mlabangle(90)
			forvalues k = 1/`nrl' {
				local plots `plots' (scatter yrl`k' xc, `none' mlabel(rlab`k') mlabposition(0) mlabsize(`rowsize'pt) `angle')
			}
			forvalues k = 1/`ngl' {
				local plots `plots' (scatter ygl`k' xgrp if onegrp == 1, `none' mlabel(glab`k') mlabposition(0) mlabsize(`rowsize'pt))
			}
			forvalues k = 1/`nil' {
				local plots `plots' (scatter yil`k' xax0 if oneitem == 1, `none' mlabel(ilab`k') mlabposition(3) mlabsize(`itemsize'pt))
			}
			if `dototal' {
				local plots `plots' (scatter yL xc, `none' mlabel(tL) mlabposition(0) mlabsize(`rowsize'pt))
				local plots `plots' (scatter yR xc, `none' mlabel(tR) mlabposition(0) mlabsize(`rowsize'pt))
			}
			if "`legend'" != "nolegend" {
				local keyh = 7.2/`vp'
				forvalues k = 1/`nkey' {
					local c : word `k' of `legendorder'
					local i : list posof "`c'" in cats
					local plots `plots' (rbar xk0 xk1 yk if key == `k', horizontal `box' barwidth(`keyh') fcolor("`fc`i''"))
				}
				local plots `plots' (scatter yk xk2, `none' mlabel(tk) mlabposition(3) mlabsize(`legendsize'pt))
			}

			local heads ""
			local xh = -4/`cp'
			forvalues p = 1/`npanel' {
				local oy = -floor((`p' - 1)/`cols')*`pitch'/`vp'
				if `showpanel' {
					local let ""
					if "`letters'" != "noletters" & `npanel' > 1 {
						local L : word `p' of `c(ALPHA)'
						local let "{bf:`L'} "
					}
					local xt = mod(`p' - 1, `cols')*(`across' + .3)
					local yt = `oy' + (`above' - .8*`panelsize')/`vp'
					local heads `heads' text(`yt' `xt' `"`let'{it:`pl`p''}"', placement(e) size(`panelsize'pt) color(black))
				}
				* The headings are the same for every panel on a line, so they appear once
				if mod(`p' - 1, `cols') == 0 {
					foreach side in L N R {
						forvalues k = 1/`hl`side'' {
							local yh = `oy' + (3 + `line'*(`hlR' - `k' + .5))/`vp'
							if "`side'" == "L" local yh = `oy' - (3 + `line'*(`k' - .5))/`vp'
							if "`side'" == "N" local yh = `oy' + (`line'*(`hlN' - `k' + .5) - `base')/`vp'
							if "`side'" != "N" | `hasneut' {
								local heads `heads' text(`yh' `xh' `"{it:`hd`side'_`k''}"', placement(w) size(`headsize'pt) color(black))
							}
						}
					}
				}
			}
		}
		else {
			* -----------------------------------------------------------------
			* 4. Layout. Text is sized in points, bars in percentage points;
			*    u = points of page width per percentage point of bar.
			* -----------------------------------------------------------------
			summarize sumL, meanonly
			local maxL = r(max)
			summarize sumN, meanonly
			local maxN = r(max)
			summarize sumR, meanonly
			local maxR = r(max)

			local hasneut = ("`neutral'" != "")
			local gutpt = .52*`rowsize'*`maxlen' + 4
			if "`over2'" != "" local gutpt = `gutpt' + 1.65*`rowsize'
			local totpt = 0
			if "`totals'" != "" local totpt = 2.6*`rowsize'
			if `xsize' == 0 local xsize = 7
			local wpt   = 72*.962*`xsize'
			local hL = .52*`headsize'*ustrlen(`"`headL'"') + 4
			local hR = .52*`headsize'*ustrlen(`"`headR'"') + 4
			* Up to three tries: as is; with a two-line neutral heading, if panels are side
			* by side and the heading takes room from the bars; and with one panel per
			* line, if the bars are still too narrow and cols() was not given
			local wrap = 0
			forvalues try = 1/3 {
				local hN = .52*`headsize'*ustrlen(`"`headN'"')
				if `wrap' local hN = .52*`headsize'*max(ustrlen(`"`headN1'"'), ustrlen(`"`headN2'"'))
				local gappt = 6*`hasneut'
				local padpt = 0
				forvalues pass = 1/4 {
					local u = (`wpt' - `cols'*(`gutpt' + 2*`totpt' + `gappt' + `padpt') - 8*(`cols' - 1))/(`cols'*(`maxL' + `maxN' + `maxR'))
					* Widen if the column headings would collide
					local gappt = `gappt' + max(0, `hasneut'*(`hN' + `hL' + 6 - ((`maxL' + `maxN')*`u' + `totpt' + `gappt')))
					local padpt = `padpt' + max(0, `hR' - (`maxR'*`u' + `totpt' + `padpt'))
				}
				local u = (`wpt' - `cols'*(`gutpt' + 2*`totpt' + `gappt' + `padpt') - 8*(`cols' - 1) - 1.5)/(`cols'*(`maxL' + `maxN' + `maxR'))
				if `cols' > 1 & !`wrap' & `gappt' > 6 & `"`headN2'"' != "" local wrap = 1
				else if `cols' > 1 & `autocols' & `u' < .7 {
					local cols  = 1
					local prows = `npanel'
					local wrap  = 0
					noisily display as text "(panels are stacked, because side by side the bars would be too narrow; cols(2) overrides this)"
				}
				else continue, break
			}
			if `u' < .25 {
				noisily display as error "not enough width for the bars; raise xsize(), lower cols(), or shorten the labels"
				exit 198
			}
			local tot   = `totpt'/`u'
			local xbase = -(`maxL' + `tot')
			if `hasneut' local xbase = -(`maxL' + `tot' + `gappt'/`u' + `maxN')
			local xleft  = `xbase' - `gutpt'/`u'
			local xright = `maxR' + `tot' + `padpt'/`u'
			local shift  = `xright' - `xleft' + 8/`u'
			local xend   = `xright' + (`cols' - 1)*`shift' + 1.5/`u'

			* Rows are 1 apart; a title row sits above each item's block
			local trim = 0
			if !`showitem' local trim = .9
			local block = 1.4 + `ngroup'*`gpitch' - `trim'
			local ytop = .9 - `trim' + .1
			if `"`headL'`headR'`headN'"' != "" local ytop = 2.2
			if `showpanel' local ytop = 4 + .5*`wrap'
			local pheight = `ytop' + `nitem'*`block' + .8

			gen double off = mod(panel - 1, `cols')*`shift'
			gen double yof = -floor((panel - 1)/`cols')*`pheight'
			gen double nrow = .
			forvalues j = 1/`nrowvar' {
				replace nrow = `nrow`j'' if ov == `j'
			}
			gen double ytitle = yof - (item - 1)*`block'
			gen double y = ytitle - (.5 + `gpad' + (`maxrow' - nrow)/2 + row + (grp - 1)*`gpitch' - `trim')
			gen double ybt = ytitle - (.9 - `trim')
			gen double ybb = ytitle - (`block' - .8)
			gen double ygrp = ytitle - (.5 + `gpad' + (`maxrow' + 1)/2 + (grp - 1)*`gpitch' - `trim')

			bysort panel item grp (row): gen byte onegrp = (_n == 1)
			bysort panel item (grp row): gen byte oneitem = (_n == 1)

			* Segment ends, working outward from each baseline
			gen double x0 = off
			gen double cum = 0
			foreach c of local Lin {
				local i : list posof "`c'" in cats
				gen double hi`i' = off - cum
				replace cum = cum + p`i'
				gen double lo`i' = off - cum
			}
			replace cum = 0
			foreach c of local Rin {
				local i : list posof "`c'" in cats
				gen double lo`i' = off + cum
				replace cum = cum + p`i'
				gen double hi`i' = off + cum
			}
			gen double xb = off + (`xbase')
			replace cum = 0
			foreach c of local neutral {
				local i : list posof "`c'" in cats
				gen double lo`i' = xb + cum
				replace cum = cum + p`i'
				gen double hi`i' = xb + cum
			}
			gen double xg0 = xb + sumN
			gen double xg1 = off - sumL - `tot'
			gen double xL  = off - sumL
			gen double xR  = off + sumR
			gen double xgrp = off + (`xleft') + .5*`rowsize'/`u'
			gen double xttl = off + (`xleft')
			forvalues i = 1/`ncat' {
				gen double mid`i' = (lo`i' + hi`i')/2
				gen t`i' = ""
				replace t`i' = string(p`i', "`format'") if p`i' >= `minlabel'
				* Drop numbers wider than their segment
				replace t`i' = "" if .556*`numsize'*ustrlen(t`i') + 1 > p`i'*`u'
			}
			gen tL = "{bf:" + string(sumL, "`format'") + "%}"
			gen tR = "{bf:" + string(sumR, "`format'") + "%}"
			gen titem = "{bf:" + itemlab + "}"

			* Legend keys: widths estimated from the text, wrapped if too long
			local ybars = -(`prows' - 1)*`pheight' - `nitem'*`block'
			local nkey : word count `legendorder'
			local ksum = 0
			local kmax = 0
			forvalues k = 1/`nkey' {
				local c : word `k' of `legendorder'
				local i : list posof "`c'" in cats
				local kw = 11 + .52*`legendsize'*ustrlen(`"`cl`i''"') + 16
				local ksum = `ksum' + `kw'
				local kmax = max(`kmax', `kw')
			}
			local klim = `wpt'
			if `ksum' - 16 > `wpt' {
				local klim = min(`wpt', `ksum'/ceil(`ksum'/`wpt') + `kmax'/2)
			}
			local krow = 1
			local kpt  = 0
			forvalues k = 1/`nkey' {
				local c : word `k' of `legendorder'
				local i : list posof "`c'" in cats
				local kw = 11 + .52*`legendsize'*ustrlen(`"`cl`i''"') + 16
				if `kpt' + `kw' - 16 > `klim' & `kpt' > 0 {
					local kwid`krow' = `kpt' - 16
					local krow = `krow' + 1
					local kpt  = 0
				}
				local krow`k' = `krow'
				local kbeg`k' = `kpt'
				local kpt = `kpt' + `kw'
			}
			local kwid`krow' = `kpt' - 16

			local ylo = `ybars'
			if "`legend'" != "nolegend" {
				local ylo = `ybars' - 2 - 1.2*(`krow' - 1)
				local nold = _N
				local nnew = _N + `nkey'
				set obs `nnew'
				gen long key = _n - `nold' if _n > `nold'
				gen double xk0 = .
				gen double yk  = .
				gen tk = ""
				forvalues k = 1/`nkey' {
					local c : word `k' of `legendorder'
					local i : list posof "`c'" in cats
					local r = `krow`k''
					replace xk0 = `xleft' + ((`wpt' - `kwid`r'')/2 + `kbeg`k'')/`u' if key == `k'
					replace yk  = `ybars' - 1.3 - 1.2*(`r' - 1) if key == `k'
					replace tk  = `"`cl`i''"' if key == `k'
				}
				gen double xk1 = xk0 + 7/`u'
				gen double xk2 = xk1 + 2/`u'
			}
			if `ysize' == 0 local ysize = round(.28 + (`ytop' - (`ylo'))*1.43*max(`rowsize', 8.5)/72, .01)

			* -----------------------------------------------------------------
			* 5. Draw
			* -----------------------------------------------------------------
			local box  horizontal fintensity(100) lcolor(gs6) lwidth(vthin)
			local axis lcolor(gs2) lwidth(thin)
			local none msymbol(i) mlabgap(0) mlabcolor(black)

			local plots ""
			if `hasneut' & "`guides'" != "noguides" {
				local plots (pcspike y xg0 y xg1, lcolor(gs13) lwidth(vthin))
			}
			forvalues i = 1/`ncat' {
				local plots `plots' (rbar lo`i' hi`i' y, `box' barwidth(`barwidth') fcolor("`fc`i''"))
			}
			local plots `plots' (pcspike ybt x0 ybb x0 if oneitem == 1, `axis')
			if `hasneut' {
				local plots `plots' (pcspike ybt xb ybb xb if oneitem == 1, `axis')
			}
			if "`numbers'" != "nonumbers" {
				forvalues i = 1/`ncat' {
					local plots `plots' (scatter y mid`i', msymbol(i) mlabel(t`i') mlabposition(0) mlabsize(`numsize'pt) mlabcolor("`nc`i''"))
				}
			}
			local plots `plots' (scatter y xb, `none' mlabel(rowlab) mlabposition(9) mlabsize(`rowsize'pt))
			if "`over2'" != "" {
				local plots `plots' (scatter ygrp xgrp if onegrp == 1, msymbol(i) mlabel(grplab) mlabposition(0) mlabangle(90) mlabsize(`rowsize'pt) mlabcolor(black))
			}
			if `showitem' {
				local plots `plots' (scatter ytitle xttl if oneitem == 1, `none' mlabel(titem) mlabposition(3) mlabsize(`itemsize'pt))
			}
			if "`totals'" != "" {
				local plots `plots' (scatter y xL, `none' mlabel(tL) mlabposition(9) mlabsize(`rowsize'pt))
				local plots `plots' (scatter y xR, `none' mlabel(tR) mlabposition(3) mlabsize(`rowsize'pt))
			}
			if "`legend'" != "nolegend" {
				forvalues k = 1/`nkey' {
					local c : word `k' of `legendorder'
					local i : list posof "`c'" in cats
					local plots `plots' (rbar xk0 xk1 yk if key == `k', `box' barwidth(.6) fcolor("`fc`i''"))
				}
				local plots `plots' (scatter yk xk2, `none' mlabel(tk) mlabposition(3) mlabsize(`legendsize'pt))
			}

			local heads ""
			forvalues p = 1/`npanel' {
				local ox = mod(`p' - 1, `cols')*`shift'
				local oy = -floor((`p' - 1)/`cols')*`pheight'
				local yh = `oy' + 1.35
				local yt = `oy' + 3.2 + .5*`wrap'
				local xh = `ox' + `xleft'
				if `showpanel' {
					local let ""
					if "`letters'" != "noletters" & `npanel' > 1 {
						local L : word `p' of `c(ALPHA)'
						local let "{bf:`L'} "
					}
					local heads `heads' text(`yt' `xh' `"`let'{it:`pl`p''}"', placement(e) size(`panelsize'pt) color(black))
				}
				local xh = `ox' + `xbase'
				if `hasneut' & `wrap' {
					local yh2 = `yh' + .9
					local heads `heads' text(`yh2' `xh' `"{it:`headN1'}"', placement(e) size(`headsize'pt) color(black))
					local heads `heads' text(`yh' `xh' `"{it:`headN2'}"', placement(e) size(`headsize'pt) color(black))
				}
				else if `hasneut' & `"`headN'"' != "" {
					local heads `heads' text(`yh' `xh' `"{it:`headN'}"', placement(e) size(`headsize'pt) color(black))
				}
				if `"`headL'"' != "" {
					local xh = `ox' - max(2, 3.2/`u')
					local heads `heads' text(`yh' `xh' `"{it:`headL'}"', placement(w) size(`headsize'pt) color(black))
				}
				if `"`headR'"' != "" {
					local xh = `ox' + max(2, 3.2/`u')
					local heads `heads' text(`yh' `xh' `"{it:`headR'}"', placement(e) size(`headsize'pt) color(black))
				}
			}
		}
		if "`scheme'" != "" local scheme scheme(`scheme')
	}

	* Titles and notes add their own height, so the bars keep their size
	if `"`ttltext'"' != "" {
		if `autoy' {
			swissplot_titles, xsize(`xsize') body(`ysize') `ttltext'
			local ysize = round(`ysize' + `ttlin', .01)
		}
		else swissplot_titles, xsize(`xsize') ysize(`ysize') `ttltext'
	}

	twoway `plots', `heads' legend(off)									///
		yscale(off range(`ylo' `ytop')) xscale(off range(`xleft' `xend'))	///
		ylabel(none) xlabel(none) ytitle("") xtitle("")						///
		plotregion(margin(zero) lstyle(none) color(white))								///
		graphregion(color(white) margin(small))								///
		xsize(`xsize') ysize(`ysize') `scheme' `ttlopts' `options'

	restore

	return scalar ysize = `ysize'
	return scalar xsize = `xsize'
	return local legendorder `legendorder'
end

* Reads sort(what [, reverse within last(values)])
program define swissplot_sort, sclass
	version 16
	sreturn clear
	syntax anything(name=by) [, Reverse Within Last(numlist integer)]
	sreturn local by      `by'
	sreturn local reverse `reverse'
	sreturn local within  `within'
	sreturn local last    `last'
end

* Titles and notes go to twoway as typed. This adds a text size in points where no
* size() was typed, and works out the height they need. Returns ttlopts (options for
* twoway) and ttlin (inches) to the caller. ysize() is a fixed figure height;
* otherwise body() is the height of the figure without titles.
program define swissplot_titles
	version 16
	syntax , XSIZe(real) [YSIZe(real 0) BODY(real 0) TItle(string asis)		///
		SUBtitle(string asis) NOTE(string asis) CAPtion(string asis)]

	* Relative sizes depend on the shorter side of the figure, and so on its height,
	* which depends on the sizes: settle them in a few passes
	local inches = 0
	forvalues pass = 1/6 {
		local high = cond(`ysize' > 0, `ysize', `body' + `inches')
		local short = 72*min(`xsize', `high')
		local points = 0
		local out ""
		foreach t in title subtitle note caption {
			if `"``t''"' == "" continue
			local default = cond("`t'" == "title", 14, cond("`t'" == "subtitle", 10.5, 8))
			_parse comma text rest : `t'
			swissplot_tsub `rest'
			if `"`s(size)'"' != ""   local out `out' `t'(``t'')
			else if `"`rest'"' != "" local out `out' `t'(``t'' size(`default'pt))
			else                     local out `out' `t'(``t'', size(`default'pt))

			* Beside the graph or inside it, the text adds no height
			if inlist("`s(clock)'", "2", "3", "4", "8", "9", "10") | "`s(ring)'" == "0" continue

			* Each quoted string is a line
			gettoken first : text, qed(quoted)
			local lines = 1
			if `quoted' local lines : word count `text'
			if `lines' == 1 & `"`first'"' == "" continue
			swissplot_tpts `t' `default' `short' `"`s(size)'"'
			local points = `points' + 1.2*r(points)*`lines' + 4 + .035*`short'
		}
		local inches = `points'/72
	}
	c_local ttlin   `inches'
	c_local ttlopts `out'
end

* Finds the suboptions of a title that affect its height
program define swissplot_tsub, sclass
	version 16
	sreturn clear
	syntax [, Size(string) POSition(string) RIng(string) *]
	sreturn local size  `"`size'"'
	sreturn local clock `"`position'"'
	sreturn local ring  `"`ring'"'
end

* Converts a Stata text size to points
program define swissplot_tpts, rclass
	version 16
	args title default short size
	local names  tiny   vsmall small  medsmall medium medlarge large  vlarge huge   vhuge
	local shares 1.3889 2.0833 2.7778 3.4722   3.8194 4.1667   4.8611 5.5556 6.9444 9.7222
	local pts = .
	if regexm(`"`size'"', "^([0-9.]+) *(pt|in|cm)$") {
		local pts = real(regexs(1))*cond(regexs(2) == "pt", 1, cond(regexs(2) == "in", 72, 72/2.54))
	}
	else if regexm(`"`size'"', "^([0-9.]+) *(rs)?$") local pts = real(regexs(1))/100*`short'
	else if `"`size'"' != "" {
		* A multiple such as *1.5 is relative to the usual size of a title or note
		local factor = 1
		if substr(`"`size'"', 1, 1) == "*" {
			local factor = real(substr(`"`size'"', 2, .))
			local size = cond("`title'" == "title", "large", cond("`title'" == "note", "small", "medium"))
		}
		local k : list posof `"`size'"' in names
		if `k' > 0 {
			local share : word `k' of `shares'
			local pts = `factor'*`share'/100*`short'
		}
	}
	if missing(`pts') local pts = `default'
	return scalar points = `pts'
end
