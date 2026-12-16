test_that("the offline guard rejects unmocked network boundaries", {
  withr::local_envvar(c(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "false"))
  local_ly_network_guard()
  remote <- "https://example.invalid/fixture"
  expect_error(httr::GET(remote), class = "legisTaiwan_unmocked_network")
  expect_error(curl::curl_fetch_memory(remote), class = "legisTaiwan_unmocked_network")
  expect_error(curl::has_internet(), class = "legisTaiwan_unmocked_network")
  expect_error(jsonlite::fromJSON(remote), class = "legisTaiwan_unmocked_network")
  expect_error(readr::read_csv(remote), class = "legisTaiwan_unmocked_network")
  expect_error(xml2::read_html(remote), class = "legisTaiwan_unmocked_network")
  expect_error(rvest::read_html(remote), class = "legisTaiwan_unmocked_network")
  expect_error(website_availability(remote), class = "legisTaiwan_unmocked_network")
  expect_error(website_availability2(remote), class = "legisTaiwan_unmocked_network")
})

test_that("the guard preserves local JSON, CSV and HTML fixtures", {
  withr::local_envvar(c(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "false"))
  local_ly_network_guard()
  json <- tempfile(fileext = ".json")
  csv <- tempfile(fileext = ".csv")
  html <- tempfile(fileext = ".html")
  withr::defer(unlink(c(json, csv, html)))
  writeLines('{"value":7}', json)
  writeLines("value\n7", csv)
  writeLines("<html><body><p>fixture</p></body></html>", html)
  expect_equal(jsonlite::fromJSON(json)$value, 7)
  expect_equal(jsonlite::fromJSON('{"value":8}')$value, 8)
  expect_equal(jsonlite::fromJSON('{"url":"https://example.invalid"}')$url, "https://example.invalid")
  expect_equal(readr::read_csv(csv, show_col_types = FALSE)$value, 7)
  inline <- readr::read_csv(I("https://example.invalid\n7"), show_col_types = FALSE)
  expect_equal(names(inline), "https://example.invalid")
  expect_equal(inline[[1]], 7)
  expect_equal(rvest::html_text2(xml2::read_html(html)), "fixture")
  expect_equal(rvest::html_text2(rvest::read_html(html)), "fixture")
  expect_true(website_availability(html))
  expect_true(website_availability2(html))
})

test_that("live network access requires both explicit environment flags", {
  before <- httr::GET
  for (flags in list(c(NOT_CRAN = "false", LEGISTAIWAN_LIVE_TESTS = "true"),
                     c(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "false"),
                     c(NOT_CRAN = "false", LEGISTAIWAN_LIVE_TESTS = "false"))) {
    withr::with_envvar(flags, expect_false(ly_live_tests_enabled()))
  }
  withr::with_envvar(c(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "true"), {
    expect_true(ly_live_tests_enabled())
    expect_false(local_ly_network_guard())
    expect_identical(httr::GET, before)
  })
})

test_that("nested network guards and fixtures restore bindings after unwinding", {
  withr::local_envvar(c(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "false"))
  before_get <- httr::GET
  before_json <- jsonlite::fromJSON
  inner <- function(fail = FALSE) {
    local_ly_network_guard()
    expect_false(identical(httr::GET, before_get))
    if (fail) stop("expected unwind")
  }
  inner()
  expect_identical(httr::GET, before_get)
  expect_identical(jsonlite::fromJSON, before_json)
  expect_error(inner(TRUE), "expected unwind", fixed = TRUE)
  expect_identical(httr::GET, before_get)
  expect_identical(jsonlite::fromJSON, before_json)

  fixture <- function(fail = FALSE) {
    local_ly_api_fixture("ivods")
    expect_equal(get_ly_ivod(show_progress = FALSE)$ivods$id, "17897")
    if (fail) stop("expected fixture unwind")
  }
  fixture()
  expect_identical(httr::GET, before_get)
  expect_error(fixture(TRUE), "expected fixture unwind", fixed = TRUE)
  expect_identical(httr::GET, before_get)
})

test_that("fixture scopes restore timezone, options and HTTP bindings", {
  withr::local_envvar(c(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "false"))
  before_get <- httr::GET
  before_tz <- Sys.getenv("TZ", unset = NA_character_)
  before_option <- getOption("lifecycle_verbosity")
  scope <- function(fail = FALSE) {
    withr::local_timezone("UTC")
    withr::local_options(list(lifecycle_verbosity = "warning"))
    local_ly_api_fixture("ivods")
    expect_equal(Sys.getenv("TZ"), "UTC")
    expect_equal(getOption("lifecycle_verbosity"), "warning")
    if (fail) stop("expected state unwind")
  }
  scope()
  expect_identical(httr::GET, before_get)
  expect_identical(Sys.getenv("TZ", unset = NA_character_), before_tz)
  expect_identical(getOption("lifecycle_verbosity"), before_option)
  expect_error(scope(TRUE), "expected state unwind", fixed = TRUE)
  expect_identical(httr::GET, before_get)
  expect_identical(Sys.getenv("TZ", unset = NA_character_), before_tz)
  expect_identical(getOption("lifecycle_verbosity"), before_option)
})

test_that("seeded stochastic network diagnostics restore RNG state", {
  withr::with_seed(51622, {
    before <- .Random.seed
    scope <- function() {
      withr::with_seed(94216, {
        invisible(capture.output(result <- bill_to_network(
          data.frame(billProposer = c("A;B", "B;C", "A;C")), use_all = TRUE
        )))
        result
      })
    }
    first <- scope()
    expect_identical(.Random.seed, before)
    second <- scope()
    expect_identical(.Random.seed, before)
    expect_equal(igraph::as_edgelist(first$igraph), igraph::as_edgelist(second$igraph))
    expect_equal(first$all_nodes$importance, second$all_nodes$importance)
  })
})
