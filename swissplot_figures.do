********************************************************************************
* swissplot_figures.do: draws every figure on the swissplot GitHub page
*
* The commands are the examples in the help file. To run it, first change to the
* folder where you want the figures:
*     cd "~/Downloads"
*     do swissplot_figures.do
* It makes a folder called swissplot_images with 11 PNG files, and a zip file,
* swissplot_images.zip, that holds the same files. It needs swissplot 0.7.0 or later.
********************************************************************************

version 16
clear
set more off
local oldscheme `c(scheme)'
set scheme s2color
capture mkdir swissplot_images

sysuse swissplot_anes, clear

* Do Democrats and Republicans want different things from government?
swissplot services [aw=V240108a], nograph(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense
graph export "swissplot_images/services.png", width(2100) replace

swissplot services [aw=V240108a], over(pid3) nograph(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense
graph export "swissplot_images/services_party.png", width(2100) replace

swissplot services [aw=V240108a], over(pid3) nograph(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense totals
graph export "swissplot_images/services_totals.png", width(2100) replace

swissplot services [aw=V240108a], over(pid3) dkna(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense
graph export "swissplot_images/services_dkna.png", width(2100) replace


* Should morality change with the times?
swissplot moral [aw=V240108b], over(pid3) metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree")
graph export "swissplot_images/moral.png", width(2100) replace

swissplot moral [aw=V240108b], over(pid3) metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree") lefthigh
graph export "swissplot_images/moral_lefthigh.png", width(2100) replace


* What if there is no middle category?
swissplot presapp [aw=V240108a], over(pid3) metacat(1 2 "Approve" 3 4 "Disapprove") lefthigh intense
graph export "swissplot_images/presapp.png", width(2100) replace


* How to plot multiple variables with one scale
swissplot equalopp lessequal unequalok fairness moral tradfam [aw=V240108b], metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree") lefthigh intense sort(right)
graph export "swissplot_images/items.png", width(2100) replace


* How to plot multiple panels
swissplot services [aw=V240108a], over(pid3) by(agegrp) metacat(1/3 "Less" 4 "Middle" 5/7 "More") neutralhead("Neutral") intense totals
graph export "swissplot_images/age_panels.png", width(2100) replace


* How to plot vertical bars
swissplot services [aw=V240108a], over(pid3) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense vertical
graph export "swissplot_images/services_vertical.png", width(2100) replace

swissplot services [aw=V240108a], over(pid3) by(agegrp) metacat(1/3 "Less" 4 "Middle" 5/7 "More") neutralhead("Neutral") intense totals vertical
graph export "swissplot_images/age_panels_vertical.png", width(2100) replace

* One zip file with all the figures
zipfile swissplot_images, saving(swissplot_images.zip, replace)
set scheme `oldscheme'
display as text "The figures are in `c(pwd)'"
