test_that("statistics retrieval converts milliseconds and sorts terms", {
  calls <- local_analysis_stats()
  expect_no_warning(result <- get_tly_stat())
  raw <- analysis_raw_stats()
  expect_identical(calls$url, "https://v2.ly.govapi.tw/stat")
  expect_named(result, c("bill", "legislator", "gazette", "meet", "ivod"))
  expect_equal(result$bill$total, 40)
  expect_identical(result$bill$terms$term, c(10L, 9L))
  expect_identical(result$bill$terms$count, c(30L, 10L))
  expect_s3_class(result$bill$max_update_time, "POSIXct")
  expect_equal(as.numeric(result$bill$max_update_time), raw$bill$max_mtime / 1000)
  expect_identical(result$legislator$terms$count, c(2L, 3L))
  expect_equal(result$gazette$agenda_total, 14)
  expect_equal(as.numeric(result$gazette$last_meeting), raw$gazette$max_meeting_date / 1000)
  expect_named(result$gazette$yearly_stats, c("year", "count", "agenda_count", "meeting_date"))
  expect_equal(as.numeric(result$gazette$yearly_stats$meeting_date), raw$gazette$comYears$max_meeting_date / 1000)
  expect_identical(result$meet$terms$term, c(10L, 9L))
  expect_equal(result$meet$terms[["\u8b70\u4e8b\u9304_count"]], c(9L, 4L))
  expect_equal(as.numeric(result$ivod$date_range$start), raw$ivod$min_meeting_date / 1000)
  expect_equal(as.numeric(result$ivod$date_range$end), raw$ivod$max_meeting_date / 1000)
  expect_equal(as.numeric(result$ivod$terms$start_date), rev(raw$ivod$terms$min_meeting_date) / 1000)
  expect_equal(as.numeric(result$ivod$terms$end_date), rev(raw$ivod$terms$max_meeting_date) / 1000)
})

test_that("statistics retrieval rejects an unsuccessful HTTP response", {
  local_mocked_bindings(GET = function(...) structure(list(status_code = 503L), class = "response"),
                         .package = "httr")
  expect_error(get_tly_stat(), "status code: 503", fixed = TRUE)
})

test_that("bill analysis calculates percentages, cumulative counts and plot data", {
  local_analysis_stats()
  stats <- get_tly_stat()
  output <- capture.output(result <- analyze_bills(stats))
  expect_equal(result$summary$percentage, c(75, 25))
  expect_equal(result$summary$cumulative, c(30, 40))
  expect_equal(sum(result$summary$percentage), 100)
  expect_match(paste(output, collapse = "\n"), "Total Bills: 40", fixed = TRUE)
  plot <- ggplot2::ggplot_build(result$plot)
  expect_length(plot$data, 2L)
  expect_equal(plot$data[[1]]$x, c(9, 10))
  expect_equal(plot$data[[1]]$y, c(10, 30))
  expect_equal(plot$data[[2]]$y, c(30, 10))
})

test_that("meeting analysis calculates minutes completeness and both bar series", {
  local_analysis_stats()
  stats <- get_tly_stat()
  output <- capture.output(result <- analyze_meetings(stats))
  expect_equal(result$summary$minutes_ratio, c(75, 50))
  expect_equal(result$summary$last_meeting_date, c("2024-03-02", "2024-01-11"))
  expect_match(paste(output, collapse = "\n"), "Total Meetings: 20", fixed = TRUE)
  plot <- ggplot2::ggplot_build(result$plot)
  expect_length(plot$data, 2L)
  expect_equal(plot$data[[1]]$y, c(12, 8))
  expect_equal(plot$data[[2]]$y, c(9, 4))
})

test_that("meeting completeness is unavailable when no meeting denominator exists", {
  local_analysis_stats()
  stats <- get_tly_stat()
  stats$meet$terms$count <- c(0L, NA_integer_)
  invisible(capture.output(result <- analyze_meetings(stats)))
  expect_true(all(is.na(result$summary$minutes_ratio)))
  expect_false(any(is.nan(result$summary$minutes_ratio)))
})

test_that("video analysis uses inclusive archive periods and plots counts", {
  local_analysis_stats()
  stats <- get_tly_stat()
  stats$ivod$terms$period_days <- 9999
  output <- capture.output(result <- analyze_ivod(stats))
  expect_equal(result$summary$period_days, c(31, 11))
  expect_equal(result$summary$avg_daily_videos, c(2.9, 2.73))
  expect_equal(result$summary$start_date_fmt, c("2024-02-01", "2024-01-01"))
  expect_equal(result$summary$end_date_fmt, c("2024-03-02", "2024-01-11"))
  expect_match(paste(output, collapse = "\n"), "Total Videos: 120", fixed = TRUE)
  plot <- ggplot2::ggplot_build(result$plot)
  expect_length(plot$data, 1L)
  expect_equal(plot$data[[1]]$y, c(90, 30))
})

test_that("video analysis handles single-day, missing and reversed archive periods", {
  stats <- list(ivod = list(
    total = 20L,
    date_range = list(start = as.Date("2024-01-01"), end = as.Date("2024-02-01")),
    terms = data.frame(
      term = 8:11, count = c(5L, 5L, 5L, 5L),
      start_date = as.Date(c("2024-01-01", "2024-01-02", NA, "2024-01-01")),
      end_date = as.Date(c("2024-01-01", "2024-01-01", "2024-02-01", NA))
    )
  ))
  invisible(capture.output(result <- analyze_ivod(stats)))
  expect_equal(result$summary$period_days, c(1, NA, NA, NA))
  expect_equal(result$summary$avg_daily_videos, c(5, NA, NA, NA))
  expect_false(any(is.infinite(result$summary$avg_daily_videos)))
  stats$ivod$terms <- data.frame(
    term = 11L, count = 5L,
    start_date = as.POSIXct("2024-01-01 12:00:00", tz = "UTC"),
    end_date = as.POSIXct("2024-01-01 11:00:00", tz = "UTC")
  )
  invisible(capture.output(reversed <- analyze_ivod(stats)))
  expect_identical(reversed$summary$period_days, NA_real_)
  expect_identical(reversed$summary$avg_daily_videos, NA_real_)
})

test_that("text report includes values from every statistics component", {
  local_analysis_stats()
  stats <- get_tly_stat()
  output <- capture.output(result <- generate_report(stats))
  report <- paste(output, collapse = "\n")
  expect_null(result)
  for (value in c("Total Bills: 40", "Last Bill Update: 2024-03-02",
                  "Historical Total Legislators: 5", "Total Gazettes: 6", "Total Agendas: 14",
                  "Last Meeting Date: 2024-03-02", "Total Videos: 120",
                  "Video Recording Period: 2024-01-01 to 2024-03-02")) {
    expect_match(report, value, fixed = TRUE)
  }
})

test_that("legacy variable metadata maps function names and parses field descriptions", {
  html <- xml2::read_html(paste0(
    "<html><body><div id='content'><h2>Description</h2><h2>Field</h2>",
    "<span> billNo </span><span> Bill number </span>",
    "<span> term </span><span> Legislative term </span></div></body></html>"
  ))
  urls <- character()
  local_mocked_bindings(check_internet = function(...) invisible(NULL),
                         website_availability = function(...) TRUE, .package = "legisTaiwan")
  local_mocked_bindings(read_html = function(x, ...) { urls <<- c(urls, x); html }, .package = "rvest")
  functions <- c("get_parlquestions", "get_legislators", "get_committee_record",
                 "get_executive_response", "get_caucus_meetings", "get_speech_video",
                 "get_bills_2", "get_public_debates")
  ids <- c(6, 16, 46, 2, 8, 421, 20, 7)
  for (i in seq_along(functions)) {
    result <- get_variable_info(functions[i])
    expect_equal(result$reference_url, paste0("https://data.ly.gov.tw/getds.action?id=", ids[i]))
    expect_named(result$page_info, c("Field", "Description"))
    expect_equal(result$page_info$Field, c("billNo", "term"))
    expect_equal(result$page_info$Description, c("Billnumber", "Legislativeterm"))
  }
  expect_equal(length(urls), length(functions))
})

test_that("legacy bill and meeting manual pages extract query form fields", {
  divisions <- c(rep("<div>Unused</div>", 13), "<div>Field one<br>Field two</div>")
  html <- xml2::read_html(paste0("<html><body><form id='form_Query'>",
                                paste(divisions, collapse = ""), "</form></body></html>"))
  local_mocked_bindings(check_internet = function(...) invisible(NULL),
                         website_availability = function(...) TRUE, .package = "legisTaiwan")
  local_mocked_bindings(read_html = function(...) html, .package = "rvest")
  bills <- get_variable_info("get_bills")
  meetings <- get_variable_info("get_meetings")
  expect_equal(bills$reference_url, "https://www.ly.gov.tw/Pages/List.aspx?nodeid=153")
  expect_equal(meetings$reference_url, "https://www.ly.gov.tw/Pages/List.aspx?nodeid=154")
  expect_equal(bills$page_info, c("Field one", "Field two"))
  expect_identical(meetings$page_info, bills$page_info)
})

test_that("variable metadata rejects invalid input and inaccessible websites", {
  local_mocked_bindings(check_internet = function(...) invisible(NULL),
                         website_availability = function(...) TRUE, .package = "legisTaiwan")
  expect_error(get_variable_info(123), "use string format only", fixed = TRUE)
  expect_error(get_variable_info(NULL), "use correct function names", fixed = TRUE)
  expect_error(get_variable_info(c("get_bills", "get_meetings")), "only allowed to query one function", fixed = TRUE)
  expect_error(get_variable_info("unknown"), "Use correct function names", fixed = TRUE)
  local_mocked_bindings(website_availability = function(...) FALSE, .package = "legisTaiwan")
  expect_error(get_variable_info("get_bills"), "the error from the API", fixed = TRUE)
})

test_that("session parsing rejects malformed tables and preserves empty tables", {
  html <- "<html><body>No session table</body></html>"
  local_mocked_bindings(
    curl_fetch_memory = function(...) list(status_code = 200L, content = charToRaw(enc2utf8(html))),
    .package = "curl"
  )
  expect_error(suppressMessages(review_session_info(7)), "Session table headers were not found", fixed = TRUE)
  header <- paste0("<tr class='tt_titlebar2'><th>\u5c46\u671f\u6703\u671f</th>",
                    "<th>\u6703\u8b70\u8d77\u8fc4\u65e5</th></tr>")
  html <- paste0("<html><body><table>", header, "</table></body></html>")
  result <- suppressMessages(review_session_info(7))
  expect_equal(nrow(result), 0L)
  expect_named(result, c("\u5c46\u671f\u6703\u671f", "\u6703\u8b70\u8d77\u8fc4\u65e5"))
  html <- paste0("<html><body><table>", header,
                  "<tr class='tt_listrow_even'><td>Missing date cell</td></tr></table></body></html>")
  expect_error(suppressMessages(review_session_info(7)), "Unexpected session table row format", fixed = TRUE)
})

test_that("session parsing retains unrecognized session titles after numbered sessions", {
  html <- paste0(
    "<html><body><table><tr class='tt_titlebar2'><th>\u5c46\u671f\u6703\u671f</th><th>\u6703\u8b70\u8d77\u8fc4\u65e5</th></tr>",
    "<tr class='tt_listrow_odd'><td>Unnumbered session</td><td>Unknown dates</td></tr>",
    "<tr class='tt_listrow_even'><td>\u7b2c7\u5c46\u7b2c10\u6703\u671f</td><td>101/09/01~101/12/31</td></tr>",
    "<tr class='tt_listrow_odd'><td>\u7b2c7\u5c46\u7b2c2\u6703\u671f</td><td>97/09/01~97/12/31</td></tr>",
    "</table></body></html>"
  )
  local_mocked_bindings(
    curl_fetch_memory = function(...) list(status_code = 200L, content = charToRaw(enc2utf8(html))),
    .package = "curl"
  )
  result <- suppressMessages(review_session_info(7))
  expect_equal(result[[1]], c("\u7b2c7\u5c46\u7b2c2\u6703\u671f", "\u7b2c7\u5c46\u7b2c10\u6703\u671f", "Unnumberedsession"))
  expect_equal(result[[2]][3], "Unknowndates")
})

test_that("session retrieval rejects empty downloads and propagates connection errors", {
  local_mocked_bindings(
    curl_fetch_memory = function(...) list(status_code = 200L, content = raw()), .package = "curl"
  )
  expect_error(suppressMessages(review_session_info(7)), "Failed to download the HTML content", fixed = TRUE)
  local_mocked_bindings(curl_fetch_memory = function(...) stop("Offline fixture"), .package = "curl")
  expect_error(suppressMessages(review_session_info(7)), "Error retrieving session information: Offline fixture", fixed = TRUE)
})

test_that("name cleanup removes legislative prefixes and participant counts", {
  expect_identical(.clean_names(c("本院委員 王小明 等 12 人", "委員李小華等3人", "本院 張小美", NA_character_)),
                    c("王小明", "李小華", "張小美", NA_character_))
  expect_identical(.clean_names(character()), character())
  expect_identical(.clean_names("   "), "")
})

test_that("date and connectivity helpers validate without contacting the network", {
  expect_no_error(validate_dates_format("1090101", "1101231"))
  expect_error(validate_dates_format("10901", "1101231"), "Dates should be in numeric format", fixed = TRUE)
  expect_error(validate_dates_format("1090101", "110/12/31"), "Dates should be in numeric format", fixed = TRUE)
  expect_no_error(check_internet(TRUE))
  expect_error(check_internet(FALSE), "Please check the internet connection", fixed = TRUE)
  local_mocked_bindings(has_internet = function(...) TRUE, .package = "curl")
  expect_no_error(check_internet())
  old <- as.Date("2020-01-01")
  future <- Sys.Date() + 10
  expect_error(api_check(future, future), "start date should not be after", fixed = TRUE)
  expect_error(api_check(old, future), "end date should not be after", fixed = TRUE)
  expect_error(api_check("2020-01-01", old), "Use numeric format for start_date", fixed = TRUE)
  expect_error(api_check(old, "2020-01-01"), "Use numeric format for end_date", fixed = TRUE)
  expect_error(api_check(NULL, old), "start_date' is missing", fixed = TRUE)
  expect_error(api_check(old, NULL), "end_date' is missing", fixed = TRUE)
  expect_error(api_check(), "start_date' is missing", fixed = TRUE)
  expect_error(api_check(old), "end_date' is missing", fixed = TRUE)
  for (invalid in list(NA_real_, as.Date(NA), as.Date(character()), c(old, old + 1),
                       structure(Inf, class = "Date"))) {
    expect_error(api_check(invalid, old), "start_date must be a single non-missing Date", fixed = TRUE)
    expect_error(api_check(old, invalid), "end_date must be a single non-missing Date", fixed = TRUE)
  }
  expect_equal(check_date("1090229"), as.Date("2020-02-29"))
  expect_equal(transformed_date_bill(1090229), as.Date("2020-02-29"))
  expect_equal(check_date2("109/02/29"), as.Date("2020-02-29"))
  expect_equal(transformed_date_meeting("109/02/29"), as.Date("2020-02-29"))
})

test_that("website checks return a logical result for local success and failure", {
  page <- tempfile(fileext = ".html")
  on.exit(unlink(page), add = TRUE)
  writeLines("<html></html>", page)
  for (check in list(website_availability, website_availability2)) {
    expect_true(check(page))
    expect_false(check(paste0(page, ".missing")))
  }
  writeChar("<html></html>", page, eos = NULL)
  for (check in list(website_availability, website_availability2)) {
    expect_false(check(page))
  }
})
