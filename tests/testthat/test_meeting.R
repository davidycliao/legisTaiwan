test_that("live spoken meeting queries return dates within the requested range", {
  skip_ly_live()
  result <- get_meetings(start_date = 1050120, end_date = 1050210, verbose = FALSE)
  expect_s3_class(result$data, "tbl_df")
  expect_gt(nrow(result$data), 0L)
  expect_equal(result$retrieved_number, nrow(result$data))
  expect_true(all(c("smeeting_date", "date_ad") %in% names(result$data)))
  expect_false(anyNA(result$data$date_ad))
  expect_true(all(result$data$date_ad >= result$start_date_ad &
                  result$data$date_ad <= result$end_date_ad))
})

test_that("live caucus meeting queries return dates within the requested range", {
  skip_ly_live()
  result <- get_caucus_meetings(start_date = "106/10/20", end_date = "107/03/10", verbose = FALSE)
  expect_s3_class(result$data, "tbl_df")
  expect_gt(nrow(result$data), 0L)
  expect_equal(result$retrieved_number, nrow(result$data))
  expect_true("meetingDate" %in% names(result$data))
  dates <- lapply(result$data$meetingDate, .ly_caucus_meeting_dates)
  expect_true(all(vapply(dates, function(value) {
    length(value) > 0L && !anyNA(value) &&
      any(value >= result$start_date_ad & value <= result$end_date_ad)
  }, logical(1))))
  query <- httr::parse_url(result$url)$query
  expect_equal(query$meetingDateS, "106/10/20")
  expect_equal(query$meetingDateE, "107/03/10")
})

test_that("live public debates retain their requested term and session", {
  skip_ly_live()
  result <- get_public_debates(term = 10, session_period = 1, verbose = FALSE)
  expect_s3_class(result$data, "tbl_df")
  expect_gt(nrow(result$data), 0L)
  expect_equal(result$retrieved_number, nrow(result$data))
  expect_true(all(c("term", "sessionPeriod", "legislatorName") %in% names(result$data)))
  expect_true(all(as.numeric(result$data$term) == 10))
  expect_true(all(as.numeric(result$data$sessionPeriod) == 1))
  expect_equal(result$retrieved_term, "10")
})
