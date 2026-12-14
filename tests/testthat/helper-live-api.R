# Live integration tests are opt-in; fixture tests run on every check.
skip_ly_live <- function() {
  testthat::skip_on_cran()
  testthat::skip_if_not(
    identical(Sys.getenv("LEGISTAIWAN_LIVE_TESTS"), "true"),
    "Set LEGISTAIWAN_LIVE_TESTS=true to run live API integration tests"
  )
}
