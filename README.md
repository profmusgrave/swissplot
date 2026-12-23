# swissplot

A Stata command for diverging stacked bars in which neutral answers stand to the side, on their own baseline. Agreement, disagreement, and neutrality can each be compared across rows.

Requires Stata 16 or later.

## Install

```stata
net install swissplot, from("https://raw.githubusercontent.com/profmusgrave/swissplot/main") replace
```

Then type `help swissplot`.

## Try it

The package comes with an extract from the ANES 2024 Time Series.

```stata
sysuse swissplot_anes, clear

* One item by party. Low codes mean agreement, so lefthigh puts the high codes on the left
swissplot moral [aw=V240108b], over(pid3) lefthigh intense ///
    metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree")

* Four answers, no middle one
swissplot presapp [aw=V240108a], over(pid3) lefthigh intense ///
    metacat(1 2 "Approve" 3 4 "Disapprove")

* Six items, sorted from most to least agreement
swissplot equalopp lessequal unequalok fairness moral tradfam [aw=V240108b], ///
    metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree") lefthigh intense sort(right)

* "Haven't thought" as a second neutral category
swissplot services defense [aw=V240108a], over(pid3) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense

* One panel per age group, with totals and a shorter neutral heading
swissplot services [aw=V240108a], over(pid3) by(agegrp) neutralhead("Neutral") ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense totals
```

## Data

`swissplot_anes.dta` is derived from the public release of the [ANES 2024 Time Series Study](https://electionstudies.org/data-center/2024-time-series-study/) (May 19, 2026 version). It keeps the original variables under their ANES names, plus recoded clones with plain names. `make_swissplot_anes.do` shows every recode. For research, use the original file.

> American National Election Studies. 2025. ANES 2024 Time Series Study Full Release [dataset and documentation]. www.electionstudies.org

## Author and license

Paul Musgrave, Georgetown University in Qatar. The code is under the MIT License (see `LICENSE.txt`). See `help swissplot` for references and an acknowledgment of AI use.
