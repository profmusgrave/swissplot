# <img src="images/swissplot_hex.png" align="right" height="160" alt="swissplot logo: the Swiss flag as a hexagon, with the arms of the cross drawn as rows of bars and the gray left arm set apart"> swissplot 

[![installs](https://img.shields.io/github/downloads/profmusgrave/swissplot/swissplot.ado?label=installs)](https://github.com/profmusgrave/swissplot/releases)
![views](https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fprofmusgrave%2Fswissplot%2Ftraffic%2Fviews.json)

A Stata command for diverging stacked bars in which neutral answers stand to the side, on their own baseline. Agreement, disagreement, and neutrality can each be compared across rows.

Requires Stata 16 or later.

## Install

```stata
net install swissplot, from("https://github.com/profmusgrave/swissplot/releases/latest/download") replace
```

Then type `help swissplot`.

## Description

Presenting categorical data poses several challenges for the researcher and storyteller. One common solution involves the use of bar plots showing the share of the total represented by each category. More advanced versions align multiple bar plots to place similar categories together along the x-axis so that viewers can easily compare categorical shares across different populations--what is often called the "diverging stacked bar" (Cox 2021; Heiberger and Robbins 2014). One challenge that emerges, however, concerns whether the categories are entirely comparable. In a standard 1-5 Likert scale, for instance, 1 might represent "strongly oppose" and 2 "oppose" while 4 and 5 represent similar categories for support. In such schemes, however, 3 might represent "neutral" or "neither support nor oppose", a measurement that is, strictly, a refusal to support or oppose, or to otherwise judge. Aligning such bar plots into "support" categories raises the question for the analyst of where to place neutral respondents--and potentially misleads viewers if the neutral category varies across populations.

For example, Heiberger and Robbins (2014, p. 5, Figure 4) present assessments of professionals' views of the challenging nature of their job as a diverging stacked bar chart. The bar plots are aligned by centering the diverging axis in the center of the neutral category. Yet the share of respondents choosing neutral varies substantially across employment sectors, and the result is that the effect of being able to visually compare those who agree or strongly agree across sectors is lost because the agreement categories are no longer aligned as one might expect. Indeed, every recommended example they give with a neutral or no opinion category suffers from this problem. Simply shoving neutral respondents to one side of the divergent axis as part of the same bar, however, is no solution, because visually this might imply that they are aligned with those who disagree--which is an option those respondents explicitly rejected.

Others, such as Few (2016), Wexler (2019), and Zvinca (2018), argue for taking seriously how to present neutrals and offer designs that plot them separately. Although some are critical of this stance on the basis that neutrals are not newsworthy and that reading graphs on narrow phone screens argues against wider plots (Muth and Aisch 2018), such arguments are not valid for scientific communication or communicating with careful readers. As Kleinberg and Fordham (2018) argue, there can be substantial scientific interest in neutral, don't know, and other non-raters--whether a population expresses or refrains from expressing an opinion can be very important. Presenting such neutrals while maintaining the advantages of the diverging stacked bar chart is thus important.

`swissplot` simplifies the presentation of diverging stacked bar charts with separate neutral categories. It also implements several suggestions from Zvinca (2018), including making it easy to place the most intense options near the diverging axis for easier comparison. It allows for multiple neutral categories (such as don't know and neither support nor oppose) to be plotted together. It makes it easier to group different categories of categorical variables (for instance, Support and Oppose). It allows for the easy placement of number labels and, as an option, the total share of respondents in each meta-category. In R, the sjPlot package (Lüdecke 2026) also plots a neutral category separately.

Inspired by Nick Cox's whimsically named `floatplot` command, the name of this command recognizes the long tradition of neutrality of the Helvetic Confederation; in `swissplot`, neutrals stand to the side.

## Examples

The package includes a small extract, `swissplot_anes`, which presents data from the American National Election Studies (ANES) 2024 Time Series Study (American National Election Studies 2025). Run the examples from a do-file.

```stata
sysuse swissplot_anes, clear
```

### Do Democrats and Republicans want different things from government?

To demonstrate the basic operations of `swissplot`, we use this 7-point indicator of ANES respondents' views of government services versus spending. A value of 1 indicates respondents' views that government should provide many fewer services to reduce spending; a value of 7 indicates support for providing many more services even if spending rises. We count respondents who said they hadn't thought much about the issue (99) in the percentages, but do not draw them.

```stata
swissplot services [aw=V240108a], nograph(99) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense
```

![Views on government services, all respondents](images/services.png)

Using the `over()` option allows us to see how respondents' views on the issue differ by party identification (`pid3`).

```stata
swissplot services [aw=V240108a], over(pid3) nograph(99) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense
```

![Views on government services by party](images/services_party.png)

Adding `totals` prints the overall share on each side at the ends of the bars.

```stata
swissplot services [aw=V240108a], over(pid3) nograph(99) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") ///
    intense totals
```

![Views on government services by party, with totals](images/services_totals.png)

But who hasn't thought much about the issue? Replacing `nograph(99)` with `dkna(99)` brings those respondents back and plots them beside the middle category.

```stata
swissplot services [aw=V240108a], over(pid3) dkna(99) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") intense
```

![Views on government services by party, with "Haven't thought" beside the middle category](images/services_dkna.png)

### Should morality change with the times?

Respondents were asked whether they agree or disagree that "The world is always changing and we should adjust our view of moral behavior to those changes." Responses ran from 1 "Agree strongly" to 5 "Disagree strongly".

```stata
swissplot moral [aw=V240108b], over(pid3) ///
    metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree")
```

![Views on changing morality by party, with agreement on the left](images/moral.png)

Using the `lefthigh` option flips the sides for an intuitive presentation.

```stata
swissplot moral [aw=V240108b], over(pid3) ///
    metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree") ///
    lefthigh
```

![Views on changing morality by party, with disagreement on the left](images/moral_lefthigh.png)

### What if there is no middle category?

The ANES asked respondents whether they approve or disapprove of how then-President Joe Biden was handling his job, from 1 "Approve strongly" to 4 "Disapprove strongly". By default, `swissplot` splits the scale in half with no neutral column.

```stata
swissplot presapp [aw=V240108a], over(pid3) ///
    metacat(1 2 "Approve" 3 4 "Disapprove") ///
    lefthigh intense
```

![Approval of President Biden by party, with no neutral column](images/presapp.png)

### How to plot multiple variables with one scale

The ANES asked whether respondents agree or disagree with six statements about equality and moral values:

- Our society should do whatever is necessary to make sure that everyone has an equal opportunity to succeed (`equalopp`)
- This country would be better off if we worried less about how equal people are (`lessequal`)
- It is not really that big a problem if some people have more of a chance in life than others (`unequalok`)
- We would have fewer problems if people were treated more fairly (`fairness`)
- The world is always changing and we should adjust our view of moral behavior to those changes (`moral`)
- We would have fewer problems if there were more emphasis on traditional family values (`tradfam`)

Responses ranged from 1 "Agree strongly" to 5 "Disagree strongly", with 3 as the "Neither agree nor disagree" level. `swissplot` allows us to plot these on one chart quickly. Here, `sort(right)` puts the statement with the most agreement at the top.

```stata
swissplot equalopp lessequal unequalok fairness moral ///
    tradfam [aw=V240108b], ///
    metacat(1 2 "Agree" 3 "Neither" 4 5 "Disagree") ///
    lefthigh intense sort(right)
```

![Six statements about equality and moral values, sorted by agreement](images/items.png)

### How to plot multiple panels

`swissplot` also supports plotting multiple panels.

```stata
swissplot services [aw=V240108a], over(pid3) by(agegrp) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") ///
    neutralhead("Neutral") intense totals
```

![Views on government services by party, one panel per age group](images/age_panels.png)

### How to plot vertical bars

```stata
swissplot services [aw=V240108a], over(pid3) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") ///
    intense vertical
```

<img src="images/services_vertical.png" width="620" alt="Views on government services by party, as vertical bars">

```stata
swissplot services [aw=V240108a], over(pid3) by(agegrp) ///
    metacat(1/3 "Less" 4 "Middle" 5/7 "More") ///
    neutralhead("Neutral") intense totals vertical
```

<img src="images/age_panels_vertical.png" width="700" alt="Views on government services by party, as vertical bars, one panel per age group">

[`swissplot_figures.do`](swissplot_figures.do) draws every figure on this page.

## References

- American National Election Studies. 2025. ANES 2024 Time Series Study Full Release [dataset and documentation]. <https://electionstudies.org/data-center/2024-time-series-study/>
- Cox, N. J. 2021. floatplot: Stata module to draw floating or sliding stacked bar plots. *Statistical Software Components* S458952, Boston College Department of Economics.
- Few, S. 2016. When are 100% stacked bar graphs useful? *Visual Business Intelligence*, January 11. <https://www.perceptualedge.com/blog/?p=2239>
- Heiberger, R. M., and N. B. Robbins. 2014. Design of diverging stacked bar charts for Likert scales and other applications. *Journal of Statistical Software* 57(5): 1-32. <https://doi.org/10.18637/jss.v057.i05>
- Kleinberg, K. B., and B. O. Fordham. 2018. Don't know much about foreign policy: Assessing the impact of "don't know" and "no opinion" responses on inferences about foreign policy attitudes. *Foreign Policy Analysis* 14(3): 429-448. <https://doi.org/10.1093/fpa/orw060>
- Lüdecke, D. 2026. sjPlot: Data visualization for statistics in social science. R package. <https://CRAN.R-project.org/package=sjPlot>
- Muth, L. C., and G. Aisch. 2018. The case against diverging stacked bars. *Datawrapper Blog*, March 6. <https://www.datawrapper.de/blog/divergingbars>
- Wexler, S. 2019. Got Likert data? Put the neutrals off to one side. *Data Revelations*, November 3. <https://www.datarevelations.com/got-likert-data-neutrals/>
- Zvinca, D. 2018. Are diverging 100% stacked bars useless? *LinkedIn*, March 12. <https://www.linkedin.com/pulse/diverging-100-stacked-bars-useless-daniel-zvinca/>

## Data

`swissplot_anes.dta` is derived from the public release of the [ANES 2024 Time Series Study](https://electionstudies.org/data-center/2024-time-series-study/) (May 19, 2026 version). It keeps the original variables under their ANES names, plus recoded clones with plain names. `make_swissplot_anes.do` shows every recode. For research, use the original file.

> American National Election Studies. 2025. ANES 2024 Time Series Study Full Release [dataset and documentation]. www.electionstudies.org

## Author and license

Paul Musgrave, Georgetown University in Qatar. The code is under the MIT License (see `LICENSE.txt`). See `help swissplot` for all the options and an acknowledgment of AI use.
