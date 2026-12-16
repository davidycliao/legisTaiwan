local({
  url <- "https://data.ly.gov.tw/odw/usageFile.action?id=46&type=CSV&fname=46_1004CSV-1.csv"
  index <- paste0("<html><body><a href='", gsub("&", "&amp;", url, fixed = TRUE),
                  "'>CSV</a></body></html>")
  csv <- paste0("term,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm,\n",
                "10,04,M1,B1,First bill,https://example.invalid/1,1004,\n",
                "10,04,M2,B2,Second bill,https://example.invalid/2,1004,\n")
  local_http <- function(html = index, body = csv, statuses = c(200L, 200L),
                         failure = NULL, .env = parent.frame()) {
    calls <- new.env(parent = emptyenv())
    calls$urls <- character()
    local_mocked_bindings(GET = function(url, ...) {
      calls$urls <- c(calls$urls, url)
      if (!is.null(failure)) stop(failure)
      i <- length(calls$urls)
      structure(list(status_code = statuses[min(i, length(statuses))], url = url,
                     headers = list(`content-type` = "text/plain;charset=UTF-8"),
                     content = charToRaw(if (i == 1L) html else body)), class = "response")
    }, .package = "httr", .env = .env)
    calls
  }
  read_archive <- function() .ly_official_archive(46, 10, 4,
    c("term", "sessionPeriod", "meetingNo", "billNo", "billName", "docUrl", "selectTerm"))

  test_that("official archive links preserve all named columns and character values", {
    calls <- local_http(html = sub("</body>", paste0("<a href='", url, "'>duplicate</a></body>"),
                                   index, fixed = TRUE))
    result <- read_archive()
    expect_equal(calls$urls, c("https://data.ly.gov.tw/usagelist.action?id=46", url))
    expect_identical(result$url, url)
    expect_s3_class(result$data, "tbl_df")
    expect_equal(names(result$data), c("term", "sessionPeriod", "meetingNo", "billNo",
                                      "billName", "docUrl", "selectTerm"))
    expect_equal(result$data$sessionPeriod, c("04", "04"))
    expect_equal(result$data$billNo, c("B1", "B2"))
    expect_true(all(vapply(result$data, is.character, logical(1))))
  })

  test_that("official archive selection requires the exact dataset term and session", {
    html <- paste0("<html><body>",
      "<a href='https://data.ly.gov.tw/odw/usageFile.action?id=46&amp;type=CSV&amp;fname=46_1003CSV-1.csv'>earlier</a>",
      "<a href='https://data.ly.gov.tw/odw/usageFile.action?id=148&amp;type=CSV&amp;fname=148_1004CSV-1.csv'>other</a>",
      "<a href='https://data.ly.gov.tw/odw/usageFile.action?id=46&amp;type=CSV&amp;fname=46_1104CSV-1.csv'>later</a>",
      "</body></html>")
    calls <- local_http(html = html)
    expect_null(read_archive())
    expect_length(calls$urls, 1L)
  })

  test_that("relative official archive links resolve against the official index", {
    calls <- local_http(html = "<html><a href='odw/usageFile.action?id=46&amp;type=CSV&amp;fname=46_1004CSV-1.csv'>CSV</a></html>")
    expect_equal(read_archive()$url, url)
    expect_equal(calls$urls[2L], url)
  })

  test_that("multipart archives cannot silently return only one part", {
    for (html in c(
      paste0("<html><a href='", url, "'>part1</a><a href='",
             sub("CSV-1", "CSV-2", url, fixed = TRUE), "'>part2</a></html>"),
      paste0("<html><a href='", sub("CSV-1", "CSV-2", url, fixed = TRUE), "'>part2</a></html>"))) {
      calls <- local_http(html = html)
      expect_error(read_archive(), "multipart or ambiguous", class = "legisTaiwan_archive_error")
      expect_length(calls$urls, 1L)
    }
  })

  test_that("matching archive links cannot redirect downloads to another origin or dataset", {
    for (invalid in c(sub("https:", "http:", url, fixed = TRUE),
                      sub("data.ly.gov.tw", "example.invalid", url, fixed = TRUE),
                      sub("id=46", "id=148", url, fixed = TRUE))) {
      calls <- local_http(html = paste0("<html><a href='", invalid, "'>CSV</a></html>"))
      expect_error(read_archive(), "not an official HTTPS CSV", class = "legisTaiwan_archive_error")
      expect_length(calls$urls, 1L)
    }
  })

  test_that("archive HTTP and transport failures are errors rather than empty data", {
    for (statuses in list(c(503L, 200L), c(200L, 404L))) {
      local_http(statuses = statuses)
      expect_error(read_archive(), "status code", class = "legisTaiwan_archive_error")
    }
    local_http(failure = "fixture connection failure")
    expect_error(read_archive(), "fixture connection failure", class = "legisTaiwan_archive_error")
  })

  test_that("header-only archives are empty but schema and malformed CSV failures surface", {
    local_http(body = "term,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm\n")
    expect_null(read_archive())
    for (body in c(
      "term,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm,billNo\n10,04,M1,B1,Name,url,1004,B2\n",
      "term,,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm\n10,,04,M1,B1,Name,url,1004\n",
      "term,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm,\n10,04,M1,B1,Name,url,1004,hidden\n",
      "term,sessionPeriod,billNo\n10,04,B1\n",
      "term,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm\n10,04,M1,B1,Name,url,1004,extra\n",
      "")) {
      local_http(body = body)
      expect_error(read_archive(), class = "legisTaiwan_archive_error")
    }
  })

  test_that("archive records must remain in the requested scope", {
    for (body in c(sub("10,04,M1", "11,04,M1", csv, fixed = TRUE),
                   sub("10,04,M1", "10,03,M1", csv, fixed = TRUE),
                   sub("10,04,M1", "10,,M1", csv, fixed = TRUE))) {
      local_http(body = body)
      expect_error(read_archive(), "outside the requested", class = "legisTaiwan_archive_error")
    }
  })

  test_that("named blank columns are preserved rather than treated as trailing separators", {
    body <- paste0("term,sessionPeriod,meetingNo,billNo,billName,docUrl,selectTerm,note,\n",
                   "10,04,M1,B1,Name,url,1004,,\n")
    local_http(body = body)
    result <- read_archive()
    expect_true("note" %in% names(result$data))
    expect_identical(result$data$note, NA_character_)
    expect_equal(ncol(result$data), 8L)
  })

  test_that("invalid archive scopes fail before network access", {
    calls <- local_http()
    for (scope in list(list(46, 10, NULL), list(46, c(10, 11), 4), list(46, "10", 4),
                       list(46, NA_real_, 4), list(46, 10, 9), list(46, 10, 1.5))) {
      expect_error(do.call(.ly_official_archive, c(scope, list(required = "billNo"))),
                   class = "legisTaiwan_archive_error")
    }
    expect_length(calls$urls, 0L)
  })
})
