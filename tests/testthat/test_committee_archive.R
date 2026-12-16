local({
  archive_url <- "https://data.ly.gov.tw/odw/usageFile.action?id=46&type=CSV&fname=46_1004CSV-1.csv"
  local_committee <- function(primary = list(dataList = list()),
                              index = paste0("<html><a href='", archive_url, "'>CSV</a></html>"),
                              csv = paste0("term,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm,\n",
                                           "10,04,M1,B1,First bill,https://example.invalid/1,1004,\n"),
                              failure = NULL, .env = parent.frame()) {
    calls <- new.env(parent = emptyenv()); calls$json <- character(); calls$http <- character()
    local_mocked_bindings(check_internet = function(...) invisible(TRUE),
                           .package = "legisTaiwan", .env = .env)
    local_mocked_bindings(fromJSON = function(txt, ...) {
      calls$json <- c(calls$json, txt)
      if (!is.null(failure)) stop(failure)
      primary
    }, .package = "jsonlite", .env = .env)
    local_mocked_bindings(GET = function(url, ...) {
      calls$http <- c(calls$http, url)
      structure(list(status_code = 200L, url = url, headers = list(),
                     content = charToRaw(if (length(calls$http) == 1L) index else csv)),
                class = "response")
    }, .package = "httr", .env = .env)
    calls
  }

  test_that("empty committee queries use the exact official archive and preserve provenance", {
    calls <- local_committee()
    result <- get_committee_record(10, 4, verbose = FALSE)
    expect_equal(result$retrieved_number, 1L)
    expect_equal(result$data$term, "10")
    expect_equal(result$data$sessionPeriod, "04")
    expect_equal(result$data$billNo, "B1")
    expect_equal(result$data$billName, "First bill")
    expect_identical(result$url, archive_url)
    expect_identical(result$api_url, calls$json[[1L]])
    expect_equal(result$variable_names, names(result$data))
    expect_equal(calls$http, c("https://data.ly.gov.tw/usagelist.action?id=46", archive_url))
  })

  test_that("nonempty committee JSON does not request an archive", {
    payload <- data.frame(term = "10", sessionPeriod = "04", billNo = "B1")
    calls <- local_committee(primary = list(dataList = payload))
    result <- get_committee_record(10, 4, verbose = FALSE)
    expect_equal(result$data$billNo, "B1")
    expect_identical(result$url, calls$json[[1L]])
    expect_false("api_url" %in% names(result))
    expect_length(calls$http, 0L)
  })

  test_that("unspecified committee sessions do not guess a partial archive", {
    calls <- local_committee()
    expect_error(get_committee_record(10, verbose = FALSE), "The query is unavailable")
    expect_length(calls$http, 0L)
  })

  test_that("missing committee archive links retain the unavailable result", {
    calls <- local_committee(index = "<html><body>No matching archive</body></html>")
    expect_error(get_committee_record(10, 4, verbose = FALSE), "The query is unavailable")
    expect_length(calls$http, 1L)
  })

  test_that("committee transport and malformed JSON errors cannot trigger archive fallback", {
    calls <- local_committee(failure = "fixture primary connection failure")
    expect_error(get_committee_record(10, 4, verbose = FALSE), "fixture primary connection failure")
    expect_length(calls$http, 0L)
    for (primary in list(list(), list(dataList = NULL), list(dataList = "invalid"),
                         list(dataList = list(unexpected = "record")))) {
      calls <- local_committee(primary = primary)
      expect_error(get_committee_record(10, 4, verbose = FALSE), "expected dataList array")
      expect_length(calls$http, 0L)
    }
  })

  test_that("committee archive schema errors propagate instead of becoming unavailable data", {
    calls <- local_committee(csv = "term,sessionPeriod,billNo\n10,04,B1\n")
    expect_error(get_committee_record(10, 4, verbose = FALSE), "missing required columns",
                 class = "legisTaiwan_archive_error")
    expect_length(calls$http, 2L)
  })

  test_that("committee API error envelopes do not become archive data", {
    calls <- local_committee(primary = list(error = TRUE, message = "fixture upstream failure",
                                            dataList = list()))
    expect_error(get_committee_record(10, 4, verbose = FALSE), "fixture upstream failure")
    expect_length(calls$http, 0L)
    for (flag in list(NULL, 1L, "maintenance")) {
      calls <- local_committee(primary = list(error = flag, dataList = list()))
      expect_error(get_committee_record(10, 4, verbose = FALSE),
                   "error must be a single logical value", fixed = TRUE)
      expect_length(calls$http, 0L)
    }
  })
})
