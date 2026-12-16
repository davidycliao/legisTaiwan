# Guard the package's network boundaries, leaving local fixture parsing intact.
ly_live_tests_enabled <- function() {
  identical(Sys.getenv("NOT_CRAN"), "true") &&
    identical(Sys.getenv("LEGISTAIWAN_LIVE_TESTS"), "true")
}

ly_remote_input <- function(x) {
  is.character(x) && length(x) > 0L &&
    any(grepl("^[[:space:]]*(https?|ftp|sftp)://", x, ignore.case = TRUE), na.rm = TRUE)
}

ly_unmocked_network <- function(boundary) {
  stop(structure(
    list(message = paste0("Unexpected network access in offline tests: ", boundary,
                          ". Mock this boundary or explicitly enable live tests."), call = NULL),
    class = c("legisTaiwan_unmocked_network", "error", "condition")
  ))
}

local_ly_network_guard <- function(.env = parent.frame()) {
  if (ly_live_tests_enabled()) return(invisible(FALSE))

  json <- jsonlite::fromJSON
  csv <- readr::read_csv
  html <- xml2::read_html
  rvest_html <- rvest::read_html
  fetch <- curl::curl_fetch_memory
  available <- getFromNamespace("website_availability", "legisTaiwan")
  available2 <- getFromNamespace("website_availability2", "legisTaiwan")

  testthat::local_mocked_bindings(
    GET = function(...) ly_unmocked_network("httr::GET"),
    .package = "httr", .env = .env
  )
  testthat::local_mocked_bindings(
    curl_fetch_memory = function(url, ...) {
      if (ly_remote_input(url)) ly_unmocked_network("curl::curl_fetch_memory")
      fetch(url, ...)
    },
    has_internet = function(...) ly_unmocked_network("curl::has_internet"),
    .package = "curl", .env = .env
  )
  testthat::local_mocked_bindings(
    fromJSON = function(txt, ...) {
      if (ly_remote_input(txt)) ly_unmocked_network("jsonlite::fromJSON")
      json(txt, ...)
    }, .package = "jsonlite", .env = .env
  )
  testthat::local_mocked_bindings(
    read_csv = function(file, ...) {
      if (!inherits(file, "AsIs") && ly_remote_input(file)) ly_unmocked_network("readr::read_csv")
      csv(file, ...)
    }, .package = "readr", .env = .env
  )
  testthat::local_mocked_bindings(
    read_html = function(x, ...) {
      if (ly_remote_input(x)) ly_unmocked_network("xml2::read_html")
      html(x, ...)
    }, .package = "xml2", .env = .env
  )
  testthat::local_mocked_bindings(
    read_html = function(x, ...) {
      if (ly_remote_input(x)) ly_unmocked_network("rvest::read_html")
      rvest_html(x, ...)
    }, .package = "rvest", .env = .env
  )
  testthat::local_mocked_bindings(
    website_availability = function(site = "https://data.ly.gov.tw/index.action") {
      if (ly_remote_input(site)) ly_unmocked_network("website_availability")
      available(site)
    },
    website_availability2 = function(site = "https://npl.ly.gov.tw/do/www/appDate?status=0&expire=02&startYear=0") {
      if (ly_remote_input(site)) ly_unmocked_network("website_availability2")
      available2(site)
    }, .package = "legisTaiwan", .env = .env
  )
  invisible(TRUE)
}
