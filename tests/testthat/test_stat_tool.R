test_that("bill trends do not infer observation periods from neighboring terms", {
  stats <- list(
    bill = list(terms = data.frame(term = c(11L, 10L), count = c(100L, 200L))),
    meet = list(terms = data.frame(
      term = c(10L, 11L), count = c(20L, 10L),
      max_meeting_date = as.Date(c("2024-01-31", "2026-12-01"))
    ))
  )
  invisible(capture.output(result <- calculate_bill_trends(stats)))

  expect_equal(result$term, c(10L, 11L))
  expect_equal(result$bills, c(200L, 100L))
  expect_equal(result$meetings, c(20L, 10L))
  expect_equal(result$bills_per_meeting, c(10, 10))
  expect_true(all(is.na(result$bills_per_day)))
})

test_that("bill trends use each term's explicit inclusive observation period", {
  stats <- list(
    bill = list(terms = data.frame(
      term = c(11L, 10L), count = c(100L, 200L),
      start_date = as.Date(c("2024-02-01", "2020-02-01")),
      end_date = as.Date(c("2024-02-04", "2020-02-20"))
    )),
    meet = list(terms = data.frame(term = c(10L, 11L), count = c(20L, 10L)))
  )
  invisible(capture.output(result <- calculate_bill_trends(stats)))

  expect_equal(result$bills_per_day, c(10, 25))
  expect_named(result, c("term", "bills", "meetings", "bills_per_meeting", "bills_per_day"))
})

test_that("bill trends return NA for unavailable denominators", {
  stats <- list(
    bill = list(terms = data.frame(
      term = 8:11, count = rep(10L, 4),
      start_date = c("2020-02-01", NA, "2021-02-01", "2022-02-01"),
      end_date = c("2020-01-31", "2020-02-20", NA, "2022-02-01")
    )),
    meet = list(terms = data.frame(term = 8:11, count = c(0L, NA_integer_, 2L, 4L)))
  )
  invisible(capture.output(result <- calculate_bill_trends(stats)))

  expect_equal(result$bills_per_day, c(NA_real_, NA_real_, NA_real_, 10))
  expect_equal(result$bills_per_meeting, c(NA_real_, NA_real_, 5, 2.5))

  stats$bill$terms$end_date <- NULL
  invisible(capture.output(partial <- calculate_bill_trends(stats)))
  expect_true(all(is.na(partial$bills_per_day)))

  stats$meet$terms <- stats$meet$terms[0, ]
  invisible(capture.output(unmatched <- calculate_bill_trends(stats)))
  expect_true(all(is.na(unmatched$bills_per_meeting)))
})

test_that("bill trends preserve the schema for no observed terms", {
  stats <- list(
    bill = list(terms = data.frame(term = integer(), count = integer())),
    meet = list(terms = data.frame(term = integer(), count = integer()))
  )
  invisible(capture.output(result <- calculate_bill_trends(stats)))

  expect_equal(nrow(result), 0)
  expect_named(result, c("term", "bills", "meetings", "bills_per_meeting", "bills_per_day"))
})
