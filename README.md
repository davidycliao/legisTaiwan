
<!-- README.md is generated from README.Rmd. Please edit that file -->

## Real-time and Archives of Taiwan Legislative Data in R <img src="man/figures/logo.png" align="right" width="180" alt="legisTaiwan logo"/>

Development checks for `0.2.2`:

[![codecov](https://codecov.io/gh/davidycliao/legisTaiwan/branch/0.2.2/graph/badge.svg?token=HVVTCOE90D)](https://app.codecov.io/gh/davidycliao/legisTaiwan/tree/0.2.2)
[![R-CMD-check](https://github.com/davidycliao/legisTaiwan/actions/workflows/R-CMD-check.yaml/badge.svg?branch=0.2.2&event=push)](https://github.com/davidycliao/legisTaiwan/actions/workflows/R-CMD-check.yaml?query=branch%3A0.2.2+event%3Apush)
[![testthat](https://github.com/davidycliao/legisTaiwan/actions/workflows/testthat.yaml/badge.svg?branch=0.2.2&event=push)](https://github.com/davidycliao/legisTaiwan/actions/workflows/testthat.yaml?query=branch%3A0.2.2+event%3Apush)
[![Test coverage](https://github.com/davidycliao/legisTaiwan/actions/workflows/test-coverage.yaml/badge.svg?branch=0.2.2&event=push)](https://github.com/davidycliao/legisTaiwan/actions/workflows/test-coverage.yaml?query=branch%3A0.2.2+event%3Apush)

Website (`master`): [![pkgdown](https://github.com/davidycliao/legisTaiwan/actions/workflows/pkgdown.yaml/badge.svg?branch=master)](https://github.com/davidycliao/legisTaiwan/actions/workflows/pkgdown.yaml?query=branch%3Amaster)

[![CodeFactor](https://www.codefactor.io/repository/github/davidycliao/legistaiwan/badge)](https://www.codefactor.io/repository/github/davidycliao/legistaiwan)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.14788364.svg)](https://doi.org/10.5281/zenodo.14788364)

<div style="text-align: justify; font-size: 1.1rem; line-height: 1.6; color: #333; max-width: 800px; margin: 1rem auto; padding: 0 1rem; font-family: 'Helvetica Neue', Arial, sans-serif;">

`legisTaiwan` 🇹🇼 is designed to streamline access to real-time archives
of Taiwan’s legislative data, drawing inspiration from the UK’s
TheyWorkForYou API. As the package interfaces directly with Legislative
Yuan API endpoints, a stable internet connection is required. Users are
welcome to contact
<a href="https://davidycliao.github.io" style="color: #3498db; text-decoration: none; border-bottom: 1px solid #3498db;">the
author</a> for any API implementation assistance.

</div>

<div style="text-align: justify; font-size: 0.95rem; line-height: 1.6; color: #333; max-width: 800px; margin: 1rem auto; padding: 0 1rem; font-family: 'Helvetica Neue', Arial, sans-serif;">

`legisTaiwan` 套件旨在簡化台灣立法院資料的即時存取。透過在 R
環境中提供直接連接立法院開放資料 API
的便捷管道，本套件不僅致力於提升立法問責制和公共透明度，更為學術研究者提供了系統化分析立法數據的工具。研究人員可以輕鬆獲取並分析立法委員的表決紀錄、問政質詢、法案提案等資料，有助於國會研究與量化研究和實證分析。由於套件需要直接與由[歐噴公司](https://openfun.tw/#works)開發開源的立法院
API 介接，使用時請確保網路連線穩定。如有任何 legisTaiwan
R套件使用上的問題，歡迎open issue 在githut
上或<a href="https://davidycliao.github.io" style="color: #3498db; text-decoration: none; border-bottom: 1px solid #3498db;">我們</a>聯繫。

</div>

<br>

### Get Started with Using [`remotes`](https://github.com/r-lib/remotes):

``` r
install.packages("remotes")
remotes::install_github("davidycliao/legisTaiwan", force = TRUE)
```

    library(legisTaiwan)
    #> ## legisTaiwan                                            ##
    #> ## An R package connecting to the Taiwan Legislative API. ##

<br>

### Talks & Presentations:

- **28 Apr 2025:** <u>*R-Ladies Taipei*</u> 讓分析台灣國會數據更透明 —
  `legisTaiwan` R 套件 (Shaka Y.J. Li and Yen-Chieh Liao)
  [![GitHub](https://img.shields.io/badge/GitHub-181717?logo=github&logoColor=white)](https://github.com/davidycliao/r-ladies-tpe-legistaiwan?tab=readme-ov-file)

- **11-14 Sept 2025:** [<u>*Legislative Studies Session*
  </u>](https://apsa2025-apsa.ipostersessions.com/Default.aspx?s=79-0E-DC-EC-7E-79-06-7C-45-40-EE-55-33-CD-B9-0D),
  Annual Conference of American Political Science Association,
  Vancouver, CA. (Shaka Y.J. Li )

<br>

### Notice:

<div style="text-align: justify; font-size: 1.1rem; line-height: 1.6; color: #333; max-width: 800px; margin: 1rem auto; padding: 0 1rem; font-family: 'Helvetica Neue', Arial, sans-serif;">

- The `get_ly_*()` functions use the Legislative Yuan API v2 at
  `https://ly.govapi.tw/v2`, including the legislator, bill,
  interpellation, and IVOD functions. Functions accessing the
  Legislative Yuan’s own open data service at `data.ly.gov.tw` remain
  available separately. See the [API function
  reference](https://davidycliao.github.io/legisTaiwan/reference/index.html).

</div>

### Development checks:

Run the strict `testthat` suite from the repository root with:

``` sh
Rscript tools/test.R test-results 20261214
```

This saves JUnit XML and per-test results, fails on unexpected warnings
or uncollected test scripts, and checks that HTTP bindings and process
settings are restored. Supported `testthat` versions with built-in
shuffling also run the tests in a seeded random order. CI checks both
testthat 3.2.0 and the latest release.

The default tests use fixed API responses and run without network
access. Live integration tests are optional and require both
`LEGISTAIWAN_LIVE_TESTS=true` and `NOT_CRAN=true` in the R process
environment. The upstream service may rate-limit requests or be
unavailable. When enabled, integration test errors and warnings fail
instead of being silently skipped. Offline tests reject API requests
that have not been mocked.

Measure line coverage locally with:

``` sh
Rscript -e 'install.packages(c("covr", "DT"))'
Rscript tools/coverage.R coverage 90
```

This runs the offline test suite and requires at least 90% line coverage
across all package R code. It writes an HTML report with uncovered
source lines, per-file CSV summaries, and a Cobertura XML report to
`coverage/`. No runtime functions or lines are excluded from the
coverage calculation. Line coverage does not guarantee that every
combination of branches has been tested.

GitHub Actions saves these reports as the `coverage-reports` artifact
and uploads the XML report to Codecov using GitHub OIDC authentication.

### Support:

<div style="text-align: justify; font-size: 1.1rem; line-height: 1.6; color: #333; max-width: 800px; margin: 1rem auto; padding: 0 1rem; font-family: 'Helvetica Neue', Arial, sans-serif;">

如果您覺得這個套件對您的研究有幫助，歡迎考慮藉由開放文化基金會（OCF）小額或定額捐款給[g0v
揪松團](https://ocf.tw/p/g0vdathon/)、[台灣公民監督國會聯盟](https://ccw.org.tw/donation)或[報導者](https://support.twreporter.org)，支持台灣獨立媒體與數位公民組織的持續營運和國會監督工作。如果您對資料分析有任何問題，也歡迎與我們聯繫。

If you find `legisTaiwan` helpful for your research, you are welcome to
consider making a small donation to [Taiwan g0v
hackathons](https://ocf.tw/p/g0vdathon/), [the Taiwan Congress Watch
Foundation](https://ccw.org.tw/donation) , [the Taiwan Congress Watch
Foundation](https://ccw.org.tw/donation) or [The
Reporter](https://support.twreporter.org) support Taiwan’s independent
media operations, g0v civic community, and parliamentary oversight work.
If you have any questions about data analysis, feel free to contact us
for discussion.

</div>

<br>
