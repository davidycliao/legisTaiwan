test_that("legacy bills preserve dates, proposer filters and returned values", {
  fixture <- data.frame(
    date = c("1090101", "1090102"),
    billName = c("First bill", "Second bill"),
    billProposer = c("A", "B"), stringsAsFactors = FALSE
  )
  requests <- local_legacy_data(fixture)
  output <- capture.output(result <- get_bills(1090101, 1090102, proposer = "A"))

  expect_s3_class(result$data, "tbl_df")
  expect_equal(result$data$billName, fixture$billName)
  expect_equal(result$data$date_ad, as.Date(c("2020-01-01", "2020-01-02")))
  expect_equal(result$start_date_ad, as.Date("2020-01-01"))
  expect_equal(result$end_date_ad, as.Date("2020-01-02"))
  expect_equal(result$retrieved_number, 2L)
  expect_equal(result$proposer, "A")
  expect_equal(result$variable_names, names(result$data))
  expect_s3_class(result$query_time, "POSIXct")
  expect_equal(httr::parse_url(requests$urls[1])$query,
               list(from = "1090101", to = "1090102", proposer = "A", mode = "json"))
  expect_match(paste(output, collapse = "\n"), "Total Unique Proposers: 2")
})

test_that("legacy bills handle same-day ranges and optional proposer columns", {
  local_legacy_data(data.frame(date = "1090101", billName = "Only bill"))
  expect_no_warning(output <- capture.output(result <- get_bills(1090101, 1090101)))
  expect_equal(result$retrieved_number, 1L)
  expect_equal(result$start_date_ad, result$end_date_ad)
  expect_equal(httr::parse_url(result$url)$query$proposer, "")
  expect_match(paste(output, collapse = "\n"), "Total Unique Proposers: 0")

  quiet <- capture.output(result <- get_bills(1090101, 1090101, verbose = FALSE))
  expect_length(quiet, 0L)
  expect_equal(result$data$date_ad, as.Date("2020-01-01"))
})

test_that("legacy bill queries validate ranges before downloading", {
  requests <- local_legacy_data(data.frame(date = "1090101"))
  expect_error(get_bills(1090102, 1090101, verbose = FALSE), "should not be later")
  expect_error(get_bills(10901, 1090102, verbose = FALSE), "Dates should be in numeric format")
  expect_length(requests$urls, 0L)
})

test_that("legacy bill queries expose empty data and download failures", {
  for (verbose in c(FALSE, TRUE)) {
    local_legacy_data(data.frame(date = character()))
    invisible(capture.output(expect_error(
      get_bills(1090101, 1090102, verbose = verbose), "query is unavailable"
    )))

    local_legacy_data(NULL, error = "Fixture download failed")
    invisible(capture.output(expect_error(
      get_bills(1090101, 1090102, verbose = verbose), "Fixture download failed"
    )))
  }
})

test_that("legacy proposal bills calculate budget shares from returned records", {
  fixture <- data.frame(
    term = c(8L, 8L), billName = c("\u9810\u7b97\u6848", "General bill"),
    billOrg = c("A", "B"), stringsAsFactors = FALSE
  )
  requests <- local_legacy_data(list(dataList = fixture))
  output <- capture.output(result <- get_bills_2(8, session_period = 2))
  expect_equal(result$retrieved_number, 2L)
  expect_equal(result$retrieved_term, "08")
  expect_equal(result$budget_bills, 1L)
  expect_equal(result$budget_percentage, 50)
  expect_equal(result$manual_info, "https://data.ly.gov.tw/getds.action?id=20")
  expect_equal(result$data$billName, fixture$billName)
  expect_equal(result$variable_names, names(fixture))
  query <- httr::parse_url(requests$urls[1])$query
  expect_equal(query$term, "08")
  expect_equal(query$sessionPeriod, "02")
  expect_match(paste(output, collapse = "\n"), "Total Unique Proposers: 2")
  expect_match(paste(output, collapse = "\n"), "Retrieved Session Period:")
})

test_that("legacy proposal bills support all terms and missing bill names", {
  local_legacy_data(list(dataList = data.frame(billOrg = "A")))
  invisible(capture.output(expect_message(
    result <- get_bills_2(term = NULL, verbose = TRUE), "term is not defined"
  )))
  expect_equal(result$budget_bills, 0)
  expect_equal(result$budget_percentage, 0)
  expect_null(result$retrieved_term)
  expect_equal(httr::parse_url(result$url)$query$term, "")
  expect_equal(httr::parse_url(result$url)$query$sessionPeriod, "")

  quiet <- capture.output(result <- get_bills_2(8, verbose = FALSE))
  expect_length(quiet, 0L)
  expect_equal(result$retrieved_number, 1L)
})

test_that("legacy proposal bills reject unsupported terms before downloading", {
  requests <- local_legacy_data(list(dataList = data.frame(billName = "Bill")))
  invisible(capture.output(expect_error(get_bills_2("8"), "numeric format only")))
  invisible(capture.output(expect_error(get_bills_2(c(8, 9)), "multiple terms")))
  expect_error(get_bills_2(c(8, 9), verbose = FALSE), "multiple terms")
  expect_length(requests$urls, 0L)
})

test_that("legacy proposal bill errors do not return partially parsed data", {
  for (verbose in c(FALSE, TRUE)) {
    local_legacy_data(list(dataList = data.frame(billOrg = character())))
    invisible(capture.output(expect_error(
      get_bills_2(8, verbose = verbose), "query is unavailable"
    )))

    local_legacy_data(NULL, error = "Fixture proposal failure")
    invisible(capture.output(expect_error(
      get_bills_2(8, verbose = verbose), "Fixture proposal failure"
    )))
  }
})

test_that("legacy legislator summaries reflect returned terms and parties", {
  fixture <- data.frame(
    term = rep(9L, 3), name = c("A", "B", "C"),
    party = c("Party A", "Party B", ""), stringsAsFactors = FALSE
  )
  requests <- local_legacy_data(list(dataList = fixture))
  output <- capture.output(result <- get_legislators(9))
  expect_equal(result$queried_term, "9")
  expect_equal(result$total_legislators, 3L)
  expect_equal(result$data$name, fixture$name)
  expect_equal(result$variable_names, names(fixture))
  expect_equal(as.integer(result$party_distribution[c("Party A", "Party B")]), c(1L, 1L))
  expect_match(requests$urls[1], "term=09", fixed = TRUE)
  expect_match(paste(output, collapse = "\n"), "Party A: 1")
  expect_match(paste(output, collapse = "\n"), "Party B: 1")

  quiet <- capture.output(result <- get_legislators(9, verbose = FALSE))
  expect_length(quiet, 0L)
  expect_equal(result$total_legislators, 3L)
})

test_that("legacy legislators support unspecified terms and report unsupported combinations", {
  local_legacy_data(list(dataList = data.frame(term = c(10L, 9L), name = c("A", "B"), party = c("P", "Q"))))
  expect_message(result <- get_legislators(NULL, verbose = FALSE), "Term is not defined")
  expect_equal(result$queried_term, "9 10")
  expect_message(result <- get_legislators(c(8, 9), verbose = FALSE), "does not support multiple terms")
  expect_equal(result$total_legislators, 2L)
  invisible(capture.output(expect_error(get_legislators("9"), "numeric format only")))
})

test_that("legacy legislator failures emit a diagnostic without returning rows", {
  for (verbose in c(FALSE, TRUE)) {
    local_legacy_data(list(dataList = data.frame(term = integer(), party = character())))
    invisible(capture.output(expect_error(
      get_legislators(9, verbose = verbose), "Query returned no data"
    )))

    local_legacy_data(NULL, error = "Fixture legislator failure")
    output <- capture.output(expect_error(
      get_legislators(9, verbose = verbose), "Fixture legislator failure"
    ))
    if (verbose) expect_match(paste(output, collapse = "\n"), "Error occurred while fetching data")
  }
})

for (case in list(
  list(label = "parliamentary questions", fun = get_parlquestions, path = "ID6Action.action"),
  list(label = "executive responses", fun = get_executive_response, path = "ID2Action.action")
)) {
  test_that(paste("legacy", case$label, "preserve records and session queries"), {
    fixture <- data.frame(
      term = c(8L, 8L), sessionPeriod = c(1L, 2L),
      item = c("First item", "Second item"), stringsAsFactors = FALSE
    )
    requests <- local_legacy_data(list(dataList = fixture))
    output <- capture.output(result <- case$fun(8, session_period = 2))
    expect_equal(result$retrieved_number, 2L)
    expect_equal(result$retrieved_term, "08")
    expect_equal(result$data$item, fixture$item)
    expect_equal(result$variable_names, names(fixture))
    expect_match(requests$urls[1], case$path, fixed = TRUE)
    query <- httr::parse_url(result$url)$query
    expect_equal(query$term, "08")
    expect_equal(query$sessionPeriod, "02")
    expect_match(paste(output, collapse = "\n"), "Session 1: 1")
    expect_match(paste(output, collapse = "\n"), "Session 2: 1")

    quiet <- capture.output(result <- case$fun(8, session_period = 2, verbose = FALSE))
    expect_length(quiet, 0L)
    expect_equal(result$retrieved_number, 2L)
  })

  test_that(paste("legacy", case$label, "allow unfiltered queries and optional session columns"), {
    requests <- local_legacy_data(list(dataList = data.frame(item = "Only item")))
    output <- capture.output(expect_message(
      result <- case$fun(term = NULL), "Term is not defined"
    ))
    expect_equal(result$retrieved_number, 1L)
    expect_null(result$retrieved_term)
    query <- httr::parse_url(result$url)$query
    expect_equal(query$term, "")
    expect_equal(query$sessionPeriod, "")
    expect_false(any(grepl("Session Distribution", output, fixed = TRUE)))
    expect_length(requests$urls, 1L)
  })

  test_that(paste("legacy", case$label, "validate terms before downloading"), {
    requests <- local_legacy_data(list(dataList = data.frame(item = "Only item")))
    invisible(capture.output(expect_error(case$fun("8"), "numeric format only")))
    invisible(capture.output(expect_error(case$fun(c(8, 9)), "does not support multiple terms")))
    expect_error(case$fun(c(8, 9), verbose = FALSE), "does not support multiple terms")
    expect_length(requests$urls, 0L)
  })

  test_that(paste("legacy", case$label, "handle empty and failed downloads"), {
    for (verbose in c(FALSE, TRUE)) {
      local_legacy_data(list(dataList = data.frame(item = character())))
      invisible(capture.output(expect_error(
        case$fun(8, verbose = verbose), "Query returned no data"
      )))

      local_legacy_data(NULL, error = "Fixture question failure")
      output <- capture.output(expect_error(
        case$fun(8, verbose = verbose), "Fixture question failure"
      ))
      if (verbose) expect_match(paste(output, collapse = "\n"), "Error occurred while fetching data")
    }
  })
}
