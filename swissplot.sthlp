{smcl}
{* *! version 0.7.1  23dec2026}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col:{bf:swissplot} {hline 2}}Diverging stacked bars for Likert items, with the neutral category on its own baseline{p_end}

{title:Syntax}

{p 8 16 2}
{cmd:swissplot} {varlist} {ifin} {weight} [{cmd:,} {it:options}]

{pstd}
Each variable in {varlist} is an ordinal item coded as integers. Multiple variables must be on the same scale.
aweights, fweights, iweights, and pweights are allowed.

{pstd}
By default, {cmd:swissplot} treats the left-most categories as "negative", the middle category as neutral, and
the right-most as "positive". If the number of categories is even, the scale is split in half, leaving no
neutral column. By default, values that stand apart from the scale's range, such as a value of 9 standing for
"Don't know" in a 1-5 item, become a second category treated as neutral, stacked after the first one (in that
example, the score of "3" by default). Users can override these options.

{title:Quick reference}

{pstd}The following table shows how {cmd:swissplot}'s options and defaults plot the values in the data.

{col 5}{hline 75}
{col 5}Scale{col 37}Add{col 49}Default{col 67}With {cmd:intense}
{col 5}{hline 75}
{col 5}1 oppose to 5 support{col 37}nothing{col 49}3     1 2 {c |} 4 5{col 67}3     2 1 {c |} 5 4
{col 5}1 agree to 5 disagree{col 37}{cmd:lefthigh}{col 49}3     5 4 {c |} 2 1{col 67}3     4 5 {c |} 1 2
{col 5}1 to 4, no middle{col 37}nothing{col 49}      1 2 {c |} 3 4{col 67}      2 1 {c |} 4 3
{col 5}1 to 5, 9 don't know,{col 37}{cmd:omit(-9)}{col 49}3 9   1 2 {c |} 4 5{col 67}3 9   2 1 {c |} 5 4
{col 7}-9 refused
{col 5}1 to 5, 9 don't know{col 37}{cmd:nograph(9)}{col 49}3     1 2 {c |} 4 5{col 67}3     2 1 {c |} 5 4
{col 5}{hline 75}

{title:Description}

{pstd}
Presenting categorical data poses several challenges for the researcher and storyteller. One common
solution involves the use of bar plots showing the share of the total represented by each category.
More advanced versions align multiple bar plots to place similar categories together along the
x-axis so that viewers can easily compare categorical shares across different populations--what is
often called the "diverging stacked bar" (Cox 2021; Heiberger and Robbins 2014). One challenge that
emerges, however, concerns whether the categories are entirely comparable. In a standard 1-5 Likert
scale, for instance, 1 might represent "strongly oppose" and 2 "oppose" while 4 and 5 represent
similar categories for support. In such schemes, however, 3 might represent "neutral" or "neither
support nor oppose", a measurement that is, strictly, a refusal to support or oppose, or to
otherwise judge. Aligning such bar plots into "support" categories raises the question for the
analyst of where to place neutral respondents--and potentially misleads viewers if the neutral
category varies across populations.

{pstd}
For example, Heiberger and Robbins (2014, p. 5, Figure 4) present assessments of professionals'
views of the challenging nature of their job as a diverging stacked bar chart. The bar plots are
aligned by centering the diverging axis in the center of the neutral category. Yet the share of
respondents choosing neutral varies substantially across employment sectors, and the result is that
the effect of being able to visually compare those who agree or strongly agree across sectors is
lost because the agreement categories are no longer aligned as one might expect. Indeed, every
recommended example they give with a neutral or no opinion category suffers from this problem.
Simply shoving neutral respondents to one side of the divergent axis as part of the same bar,
however, is no solution, because visually this might imply that they are aligned with those who
disagree--which is an option those respondents explicitly rejected.

{pstd}
Others, such as Few (2016), Wexler (2019), and Zvinca (2018), argue for taking seriously how to
present neutrals and offer designs that plot them separately. Although some are critical of this
stance on the basis that neutrals are not newsworthy and that reading graphs on narrow phone screens
argues against wider plots (Muth and Aisch 2018), such arguments are not valid for scientific
communication or communicating with careful readers. As Kleinberg and Fordham (2018) argue, there
can be substantial scientific interest in neutral, don't know, and other non-raters--whether a
population expresses or refrains from expressing an opinion can be very important. Presenting such
neutrals while maintaining the advantages of the diverging stacked bar chart is thus important.

{pstd}
{cmd:swissplot} simplifies the presentation of diverging stacked bar charts with separate neutral
categories. It also implements several suggestions from Zvinca (2018), including making it easy to
place the most intense options near the diverging axis for easier comparison. It allows for multiple
neutral categories (such as don't know and neither support nor oppose) to be plotted together. It
makes it easier to group different categories of categorical variables (for instance, Support and
Oppose). It allows for the easy placement of number labels and, as an option, the total share of
respondents in each meta-category. In R, the sjPlot package (Lüdecke 2026) also plots a neutral
category separately.

{pstd}
Inspired by Nick Cox's whimsically named {cmd:floatplot} command, the name of this command recognizes
the long tradition of neutrality of the Helvetic Confederation; in {cmd:swissplot}, neutrals stand to
the side.

{title:Options}

{dlgtab:What goes where}

{phang}{opt meta:cat(values "label" ...)} groups answers into meta-categories and labels them. Thus, in a 1-5 item
Likert scale (1 "Strongly oppose", 2 "Oppose", etc.), users could specify three meta-categories:
{cmd:metacat(1 2 "Oppose" 3 "Neither" 4 5 "Support")}. With three meta-categories, the one with the middle values is
neutral unless {cmd:neutral()} says otherwise. The order in which they are listed does not matter; to change which side
of the plot they appear on, use {cmd:lefthigh}.

{phang}{opt lefth:igh} puts the high values on the left. By default, low values go on the left and high values on the
right, which suits items that run from negative to positive. Use {cmd:lefthigh} when an item runs from positive to
negative, such as 1 "Strongly agree" to 5 "Strongly disagree", so that the negative answers stay on the left. By
default, the left side is orange and the right side is green; use {cmd:fcolors()} to change the colors.

{phang}{opt neu:tral(numlist)} names the neutral value or values. By default, {cmd:swissplot} assumes the middle
category in an odd number of categories is the neutral category, counting any category that is labeled but that
nobody chose. Without {cmd:metacat()}, lower values go left and
higher values go right, or the reverse with {cmd:lefthigh}.

{phang}{opt dkna(numlist)} names a second value or values to be plotted with the neutral responses. These could be, for
instance, "Don't know" responses that are not on the scale but should be reported anyway. The default is any value
apart from the scale. These answers count in the percentages.

{phang}{opt omit(numlist)} names values to leave out, such as {cmd:omit(-9/-1)}. They are dropped from both the graph
and the percentages in the chart. An omitted value cannot also appear in {cmd:metacat()}, {cmd:neutral()}, or
{cmd:dkna()}.

{phang}{opt nograph(numlist)} names values that are not drawn but still count in the percentages, such as
{cmd:nograph(99)}. The other percentages are the same as if these values were drawn, so the bars in a row add to less
than 100. To take values out of the percentages too, use {cmd:omit()}, which makes the remaining bars add to 100. A
value cannot appear in both, or in {cmd:nograph()} and {cmd:metacat()}, {cmd:neutral()}, or {cmd:dkna()}.

{phang}{opt int:ense} places the most extreme values next to the dividing line. By default, answers follow the order of
the variable, or the reverse with {cmd:lefthigh}, so the extreme values are at the outer ends. In a four-category
variable 1 2 3 4, {cmd:intense} would change the order to 2 1 4 3; in a six-category variable 1 2 3 4 5 6, it would be
3 2 1 6 5 4. This implements Zvinca's (2018) recommendation to place the strongest or most intense categories together
for easy comparisons of intensity of feelings. Values must run in order of intensity; if they do not, recode a copy of
the variable first.

{dlgtab:Rows, blocks, and panels}

{phang}{opt over(varlist)} specifies the rows by another categorical variable. If omitted, each variable in the main
{varlist} is plotted on one row. If {cmd:over()} lists several variables, each gets its own panel.

{phang}{opt over2(varname)} groups the rows. The group name is rotated at the left.

{phang}{opt by(varname)} draws a separate panel for each value of the variable specified, such as one panel for
each age group. Use it with no more than one variable in {cmd:over()}, because several variables there already produce
one panel each.

{phang}{opt col:s(#)} sets the number of panels per row of the figure. The default is 2, or 1 if two
would leave the bars too narrow.

{phang}{cmd:sort(}{it:what} [{cmd:,} {cmd:reverse within last(}{it:numlist}{cmd:)}]{cmd:)} sorts the rows by one of the
plotted values, with the largest at the top. {it:what} is {cmd:left}, {cmd:right}, {cmd:neutral}, {cmd:net} (right minus
left), or answer values, such as {cmd:sort(4 5)}. (By default, you might think of these as opposition, support, neutral,
or net support.) {cmd:reverse} places the smallest value at the top. {cmd:last()} keeps the listed values of the
{cmd:over()} variable at the bottom of the plot. {cmd:within} sorts each group or panel separately; otherwise, they all
share one order.

{phang}{opt vert:ical} plots the bars as vertical bar charts rather than horizontal bars. What would be on the right goes
above the line, what would be on the left goes below it, and neutral answers stand on their own line at the bottom. The
other options keep their names: {cmd:sort(right)} sorts by what is above the line, {cmd:sort(left)} by what is below it,
with the largest at the left, and {cmd:lefthigh} puts the high values below the line. Names of {cmd:over2()} groups
appear under the bars. Unless {cmd:cols()} is given, as many panels share a line as the labels allow.

{pstd}{cmd:over()}, {cmd:over2()}, and {cmd:by()} accept numeric or string variables. Rows run from top to bottom in
ascending order unless {cmd:sort()} is given.

{dlgtab:Labels}

{phang}{opt catl:abels(# "label" ...)} relabels answers in the legend. The default is the value label.

{phang}{opt iteml:abels("..." ...)}, {opt rowl:abels("..." ...)}, {opt groupl:abels("..." ...)}, and
{opt panelt:itles("..." ...)} replace the labels of {varlist}, {cmd:over()}, {cmd:over2()}, and the panels, in
order. The defaults are the variable and value labels. With several variables in {cmd:over()}, list all of
their row labels one after another.

{phang}{opt neutralh:ead("text")} replaces the heading over the neutral column, such as {cmd:neutralhead("Neutral")}. By
default, the heading joins the labels of the neutral category and the {cmd:dkna()} category. {cmd:neutralhead("")} removes it. The legend does not change.

{phang}{opt nolet:ters} drops the panel letters A, B, and so on.

{dlgtab:Legend and numbers}

{phang}{opt legendo:rder(numlist)} sets the legend order by answer value. The default matches the
bars from left to right. {opt noleg:end} drops the legend.

{phang}{opt legendp:os(right|bottom)} places the legend of a {cmd:vertical} graph. The default is {cmd:right}, in the order
of the bars from top to bottom, or {cmd:bottom} if there is not enough width. Horizontal graphs always have the legend
at the bottom.

{phang}{opt tot:als} adds the total for each side at the bar ends.

{phang}{opt minl:abel(#)} leaves segments below # percent unnumbered; the default is 6. Numbers too wide for their segment are
also left out.
{opt nonum:bers} drops all numbers inside the bars. {opt for:mat(%fmt)} sets the format of the
numbers and totals, such as {cmd:format(%3.1f)} for one decimal place; the default is %2.0f.

{dlgtab:Appearance}

{phang}{opt fcol:ors(colorlist)} sets the fills. Give one base color per column, as in
{cmd:fcolors(orange_red gs10 emerald)} for left, neutral, and right, which is the default. Answers on the same side then
differ only in opacity, from 100% for the strongest to 40% for the mildest. The second neutral category is gs6 by default, or your neutral color at 50% if you set {cmd:fcolors()}. Or give
one color per answer, from the lowest value to the highest, to set each one yourself.

{phang}{opt gray:scale} uses grays, dark on the left and light on the right. {opt numc:olors(colorlist)} sets the color of
the numbers inside the bars, one per answer.

{phang}{opt nums:ize(#)}, {opt rows:ize(#)}, {opt items:ize(#)}, {opt heads:ize(#)}, {opt panels:ize(#)}, and
{opt legends:ize(#)} set text sizes in points. {opt barw:idth(#)} sets bar thickness, where 1 leaves no gap.
{opt nogui:des} drops the thin guide lines.

{phang}{opt xsiz:e(#)} and {opt ysiz:e(#)} set the figure size in inches. The default width is 7, and the
height follows from the number of rows. With {cmd:vertical}, both follow from the number of bars, up to 7.5 inches wide
and 9 inches tall, plus any titles.

{phang}{it:twoway_options}, such as {cmd:name()}, {cmd:scheme()}, {cmd:title()}, and {cmd:note()}, are passed through. The graph gets
taller to make room for titles and notes, unless you set {cmd:ysize()}.

{title:Examples}

{pstd}The package includes a small extract, {cmd:swissplot_anes}, which presents data from the American National
Election Studies (ANES) 2024 Time Series Study (American National Election Studies 2025).

{phang2}{cmd:. sysuse swissplot_anes, clear}{p_end}

{pstd}{bf:1. Do Democrats and Republicans want different things from government?}

{pstd}To demonstrate the basic operations of {cmd:swissplot}, we use this 7-point indicator of ANES respondents' views of
government services versus spending. A value of 1 indicates respondents' views that government should provide many fewer
services to reduce spending; a value of 7 indicates support for providing many more services even if spending rises. We
count respondents who said they hadn't thought much about the issue (99) in the percentages, but do not draw them.

{phang2}{cmd:. swissplot services [aw=V240108a], nograph(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense}{p_end}

{pstd}Using the {cmd:over()} option allows us to see how respondents' views on the issue differ by party identification
({cmd:pid3}).

{phang2}{cmd:. swissplot services [aw=V240108a], over(pid3) nograph(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense}{p_end}

{pstd}Adding {cmd:totals} prints the overall share on each side at the ends of the bars.

{phang2}{cmd:. swissplot services [aw=V240108a], over(pid3) nograph(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense totals}{p_end}

{pstd}But who hasn't thought much about the issue? Replacing {cmd:nograph(99)} with {cmd:dkna(99)} brings those respondents
back and plots them beside the middle category.

{phang2}{cmd:. swissplot services [aw=V240108a], over(pid3) dkna(99) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense}{p_end}

{pstd}{bf:2. Should morality change with the times?}

{pstd}Respondents were asked whether they agree or disagree that "The world is always changing and we should adjust our
view of moral behavior to those changes." Responses ran from 1 "Agree strongly" to 5 "Disagree strongly".

{phang2}{cmd:. swissplot moral [aw=V240108b], over(pid3) metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree")}{p_end}

{pstd}Using the {cmd:lefthigh} option flips the sides for an intuitive presentation.

{phang2}{cmd:. swissplot moral [aw=V240108b], over(pid3) metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree") lefthigh}{p_end}

{pstd}{bf:3. What if there is no middle category?}

{pstd}The ANES asked respondents whether they approve or disapprove of how then-President Joe Biden was handling his job,
from 1 "Approve strongly" to 4 "Disapprove strongly". By default, {cmd:swissplot} splits the scale in half with no
neutral column.

{phang2}{cmd:. swissplot presapp [aw=V240108a], over(pid3) metacat(1 2 "Approve" 3 4 "Disapprove") lefthigh intense}{p_end}

{pstd}{bf:4. How to plot multiple variables with one scale}

{pstd}The ANES asked whether respondents agree or disagree with six statements about equality and moral values:

{p 8 10 2}- Our society should do whatever is necessary to make sure that everyone has an equal opportunity to succeed ({cmd:equalopp}){p_end}
{p 8 10 2}- This country would be better off if we worried less about how equal people are ({cmd:lessequal}){p_end}
{p 8 10 2}- It is not really that big a problem if some people have more of a chance in life than others ({cmd:unequalok}){p_end}
{p 8 10 2}- We would have fewer problems if people were treated more fairly ({cmd:fairness}){p_end}
{p 8 10 2}- The world is always changing and we should adjust our view of moral behavior to those changes ({cmd:moral}){p_end}
{p 8 10 2}- We would have fewer problems if there were more emphasis on traditional family values ({cmd:tradfam}){p_end}

{pstd}Responses ranged from 1 "Agree strongly" to 5 "Disagree strongly", with 3 as the "Neither agree nor disagree" level.
{cmd:swissplot} allows us to plot these on one chart quickly. Here, {cmd:sort(right)} puts the statement with the most
agreement at the top.

{phang2}{cmd:. swissplot equalopp lessequal unequalok fairness moral tradfam [aw=V240108b], metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree") lefthigh intense sort(right)}{p_end}

{pstd}{bf:5. How to plot multiple panels}

{pstd}{cmd:swissplot} also supports plotting multiple panels.

{phang2}{cmd:. swissplot services [aw=V240108a], over(pid3) by(agegrp) metacat(1/3 "Less" 4 "Middle" 5/7 "More") neutralhead("Neutral") intense totals}{p_end}

{pstd}{bf:6. How to plot vertical bars}

{phang2}{cmd:. swissplot services [aw=V240108a], over(pid3) metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense vertical}{p_end}

{phang2}{cmd:. swissplot services [aw=V240108a], over(pid3) by(agegrp) metacat(1/3 "Less" 4 "Middle" 5/7 "More") neutralhead("Neutral") intense totals vertical}{p_end}

{title:Stored results}

{pstd}{cmd:r(xsize)}, {cmd:r(ysize)}, and {cmd:r(legendorder)}.

{title:Author}

{pstd}Paul Musgrave, Georgetown University in Qatar{break}
{browse "mailto:paul.musgrave@gmail.com":paul.musgrave@gmail.com}

{title:Acknowledgment of AI use}

{pstd}This Stata package was specified and controlled by Paul Musgrave, who also wrote the help file.
The actual Stata programming was created over several weeks by Claude, particularly using Opus 5.5
and 5.6. Claude also created the final formatting.

{title:License}

{pstd}MIT License. Copyright (c) 2026 Paul Musgrave.

{title:References}

{phang}American National Election Studies. 2025. ANES 2024 Time Series Study Full Release [dataset and documentation].
{browse "https://electionstudies.org/data-center/2024-time-series-study/"}

{phang}Cox, N. J. 2021. floatplot: Stata module to draw floating or sliding stacked bar plots.
{it:Statistical Software Components} S458952, Boston College Department of Economics.

{phang}Few, S. 2016. When are 100% stacked bar graphs useful? {it:Visual Business Intelligence}, January
11. {browse "https://www.perceptualedge.com/blog/?p=2239"}

{phang}Heiberger, R. M., and N. B. Robbins. 2014. Design of diverging stacked bar charts for Likert scales
and other applications. {it:Journal of Statistical Software} 57(5): 1-32.
{browse "https://doi.org/10.18637/jss.v057.i05"}

{phang}Kleinberg, K. B., and B. O. Fordham. 2018. Don't know much about foreign policy: Assessing the
impact of "don't know" and "no opinion" responses on inferences about foreign policy attitudes.
{it:Foreign Policy Analysis} 14(3): 429-448. {browse "https://doi.org/10.1093/fpa/orw060"}

{phang}Lüdecke, D. 2026. sjPlot: Data visualization for statistics in social science. R package.
{browse "https://CRAN.R-project.org/package=sjPlot"}

{phang}Muth, L. C., and G. Aisch. 2018. The case against diverging stacked bars. {it:Datawrapper Blog},
March 6. {browse "https://www.datawrapper.de/blog/divergingbars"}

{phang}Wexler, S. 2019. Got Likert data? Put the neutrals off to one side. {it:Data Revelations}, November
3. {browse "https://www.datarevelations.com/got-likert-data-neutrals/"}

{phang}Zvinca, D. 2018. Are diverging 100% stacked bars useless? {it:LinkedIn}, March 12.
{browse "https://www.linkedin.com/pulse/diverging-100-stacked-bars-useless-daniel-zvinca/"}

{title:Also see}

{phang}{help floatplot} (if installed; {stata "ssc install floatplot":ssc install floatplot})
