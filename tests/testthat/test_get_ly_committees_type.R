test_that("live committee listings respect the requested page size", {
  skip_ly_live()
  result <- get_ly_committees_type(per_page = 5, show_progress = FALSE)
  expect_named(result, c("metadata", "committees"))
  expect_s3_class(result$committees, "data.frame")
  expect_named(result$committees, c("\u4ee3\u865f", "\u540d\u7a31", "\u8077\u638c", "\u985e\u5225"))
  expect_gt(nrow(result$committees), 0L)
  expect_lte(nrow(result$committees), 5L)
  expect_equal(result$metadata$current_page, 1)
  expect_equal(result$metadata$per_page, 5)
  expect_gte(result$metadata$total, nrow(result$committees))
})

test_that("live committee listings honor the requested type", {
  skip_ly_live()
  result <- get_ly_committees_type(page = 1, per_page = 10,
                                   type = "\u5e38\u8a2d\u59d4\u54e1\u6703", show_progress = FALSE)
  expect_gt(nrow(result$committees), 0L)
  expect_lte(nrow(result$committees), 10L)
  expect_equal(result$metadata$current_page, 1)
  expect_equal(result$metadata$per_page, 10)
  expect_true(all(result$committees[["\u985e\u5225"]] == "\u5e38\u8a2d\u59d4\u54e1\u6703"))
})

test_that("live committee listings honor the requested code", {
  skip_ly_live()
  result <- get_ly_committees_type(code = 15, per_page = 1, show_progress = FALSE)
  expect_gt(nrow(result$committees), 0L)
  expect_lte(nrow(result$committees), 1L)
  expect_equal(result$metadata$per_page, 1)
  expect_true(all(as.numeric(result$committees[["\u4ee3\u865f"]]) == 15))
})
