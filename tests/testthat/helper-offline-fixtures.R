# Shared fixtures are loaded before shuffled test expressions.

# Fixtures for test_analysis_coverage.R
analysis_raw_stats <- function() {
  ms <- function(date) as.numeric(as.POSIXct(date, tz = "UTC")) * 1000
  meetings <- data.frame(
    term = c(9L, 10L), count = c(8L, 12L),
    max_meeting_date = ms(c("2024-01-11 12:00:00", "2024-03-02 12:00:00")),
    meetdata_count = c(6L, 10L)
  )
  meetings[["\u8b70\u4e8b\u9304_count"]] <- c(4L, 9L)
  list(
    bill = list(total = 40L, max_mtime = ms("2024-03-02 12:00:00"),
                terms = data.frame(term = c(9L, 10L), count = c(10L, 30L))),
    legislator = list(total = 5L,
                      terms = data.frame(term = c(9L, 10L), count = c(3L, 2L))),
    gazette = list(total = 6L, agenda_total = 14L,
                   max_meeting_date = ms("2024-03-02 12:00:00"),
                   comYears = data.frame(
                     year = c(112L, 113L), count = c(2L, 4L), agenda_count = c(4L, 10L),
                     max_meeting_date = ms(c("2023-12-01 12:00:00", "2024-03-02 12:00:00"))
                   )),
    meet = list(total = 20L, terms = meetings),
    ivod = list(total = 120L, min_meeting_date = ms("2024-01-01 12:00:00"),
                 max_meeting_date = ms("2024-03-02 12:00:00"),
                 terms = data.frame(
                   term = c(9L, 10L), count = c(30L, 90L),
                   min_meeting_date = ms(c("2024-01-01 12:00:00", "2024-02-01 12:00:00")),
                   max_meeting_date = ms(c("2024-01-11 12:00:00", "2024-03-02 12:00:00"))
                 ))
  )
}

local_analysis_stats <- function(.env = parent.frame()) {
  withr::local_timezone("UTC", .local_envir = .env)
  withr::local_options(list(lifecycle_verbosity = "warning"), .local_envir = .env)
  payload <- jsonlite::toJSON(analysis_raw_stats(), auto_unbox = TRUE)
  calls <- new.env(parent = emptyenv())
  testthat::local_mocked_bindings(
    GET = function(url, ...) {
      calls$url <- url
      structure(list(status_code = 200L), class = "response")
    },
    content = function(...) payload,
    .package = "httr", .env = .env
  )
  calls
}

# Fixtures for test_bill_to_network.R
sample_bills <- data.frame(
  billProposer = c("王小明", "王小明;李小華", "李小華;張小美", "張小美", "王小明;張小美"),
  billCosignatory = c("李小華", "張小美", "王小明", "", "李小華"),
  stringsAsFactors = FALSE
)

# Fixtures for test_meeting_offline.R
# Small, deterministic responses exercise the legacy meeting APIs offline.
local_meeting_api <- function(data = data.frame(), error = NULL,
                              .env = parent.frame()) {
  calls <- new.env(parent = emptyenv())
  calls$json <- character()
  calls$csv <- character()
  testthat::local_mocked_bindings(
    check_internet = function(...) invisible(TRUE),
    .package = "legisTaiwan", .env = .env
  )
  testthat::local_mocked_bindings(
    fromJSON = function(txt, ...) {
      calls$json <- c(calls$json, txt)
      if (!is.null(error)) stop(error)
      data
    },
    .package = "jsonlite", .env = .env
  )
  testthat::local_mocked_bindings(
    read_csv = function(file, ...) {
      calls$csv <- c(calls$csv, file)
      if (!is.null(error)) stop(error)
      tibble::as_tibble(data)
    },
    .package = "readr", .env = .env
  )
  calls
}

# Fixtures for test_v2_coverage.R
local_remaining_v2_response <- function(payload, status = 200L, .env = parent.frame()) {
  calls <- new.env(parent = emptyenv())
  calls$queries <- list()
  local_mocked_bindings(
    GET = function(url, query = list(), ...) {
      calls$queries[[length(calls$queries) + 1L]] <- query
      structure(list(status_code = status, url = url, headers = list(`Content-Type` = "application/json"),
                     content = charToRaw(jsonlite::toJSON(payload, auto_unbox = TRUE, null = "null"))),
                class = "response")
    }, .package = "httr", .env = .env
  )
  calls
}

# Fixtures for test_legacy_data_offline.R
# Mock only the network boundaries; date conversion and response parsing stay real.
local_legacy_data <- function(data, error = NULL, .env = parent.frame()) {
  requests <- new.env(parent = emptyenv())
  requests$urls <- character()
  testthat::local_mocked_bindings(
    check_internet = function(...) invisible(TRUE),
    .package = "legisTaiwan", .env = .env
  )
  testthat::local_mocked_bindings(
    fromJSON = function(txt, ...) {
      requests$urls <- c(requests$urls, txt)
      if (!is.null(error)) stop(error)
      data
    },
    .package = "jsonlite", .env = .env
  )
  requests
}
