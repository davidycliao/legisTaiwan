test_that("committee category labels become numeric API filters without changing output labels", {
  label <- "\u5e38\u8a2d\u59d4\u54e1\u6703"
  payload <- list(total = 1L, total_page = 1L, page = 1L, limit = 1L,
    committees = list(list(
      "\u59d4\u54e1\u6703\u4ee3\u865f" = 15L,
      "\u59d4\u54e1\u6703\u540d\u7a31" = "\u5167\u653f\u59d4\u54e1\u6703",
      "\u59d4\u54e1\u6703\u8077\u638c" = "Interior affairs",
      "\u59d4\u54e1\u6703\u985e\u5225" = 1L,
      "\u59d4\u54e1\u6703\u985e\u5225:str" = label)))
  calls <- local_remaining_v2_response(payload)
  result <- get_ly_committees_type(type = label, per_page = 1, show_progress = FALSE)
  expect_identical(calls$queries[[1]][["\u59d4\u54e1\u6703\u985e\u5225"]], 1L)
  expect_identical(result$metadata$filters_used[["\u59d4\u54e1\u6703\u985e\u5225"]], 1L)
  expect_identical(result$committees[["\u985e\u5225"]], label)
})

test_that("committee filters accept documented English labels and numeric codes", {
  inputs <- list(1L, 2, 3L, "Standing Committee", "Standing Committees",
                 "Special Committee", "Special Committees", "Former Committee Names",
                 "Former Committee Names before Reform", " standing committee ",
                 "\u7279\u7a2e\u59d4\u54e1\u6703",
                 "\u570b\u6703\u6539\u9769\u524d\u820a\u59d4\u54e1\u6703\u540d\u7a31")
  expected <- c(1L, 2L, 3L, 1L, 1L, 2L, 2L, 3L, 3L, 1L, 2L, 3L)
  calls <- local_remaining_v2_response(list(total = 0L, total_page = 0L,
    page = 1L, limit = 20L, committees = list()))
  for (index in seq_along(inputs)) {
    get_ly_committees_type(type = inputs[[index]], show_progress = FALSE)
    expect_identical(calls$queries[[index]][["\u59d4\u54e1\u6703\u985e\u5225"]], expected[[index]])
  }
})

test_that("unknown or malformed committee types fail before making HTTP requests", {
  calls <- local_remaining_v2_response(list())
  invalid <- list("unknown committee type", "", "  ", NA_character_,
                  character(), c("Standing Committee", "Special Committee"),
                  0, 4, 1.5, Inf, NA_real_, NaN, numeric(), c(1, 2), TRUE,
                  list(1L), 1 + 0i)
  for (type in invalid) {
    expect_error(get_ly_committees_type(type = type, show_progress = FALSE),
                 "type must be NULL, a committee category label, or a numeric code 1, 2 or 3",
                 fixed = TRUE)
  }
  expect_length(calls$queries, 0L)
})

test_that("NULL committee types retain an unfiltered request", {
  calls <- local_remaining_v2_response(list(total = 0L, total_page = 0L,
    page = 1L, limit = 20L, committees = list()))
  result <- get_ly_committees_type(type = NULL, show_progress = FALSE)
  expect_false("\u59d4\u54e1\u6703\u985e\u5225" %in% names(calls$queries[[1]]))
  expect_false("\u59d4\u54e1\u6703\u985e\u5225" %in% names(result$metadata$filters_used))
})
