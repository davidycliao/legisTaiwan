test_that("legislator lists use the plural v2 endpoint and Chinese term filter", {
  calls <- local_ly_api_fixture("legislators")
  result <- get_ly_legislators_by_term(9, limit = 1, show_progress = FALSE)
  expect_equal(calls$requests[[1]]$url, "https://ly.govapi.tw/v2/legislators")
  expect_equal(calls$requests[[1]]$query, list(page = 1, limit = 1, "\u5c46" = 9))
  expect_named(result, c("metadata", "legislators"))
  expect_equal(result$metadata$total, 128)
  expect_equal(result$metadata$per_page, 1)
  expect_equal(result$legislators$name, "\u738b\u91d1\u5e73")
  expect_identical(result$legislators$term, 9L)
  expect_equal(result$legislators$party, "\u4e2d\u570b\u570b\u6c11\u9ee8")
})

test_that("legislator pagination is forwarded and returned without alteration", {
  calls <- local_ly_api_fixture("legislators", transform = function(data, query) {
    data$page <- query$page
    data$limit <- query$limit
    data$legislators[[1]][["\u59d4\u54e1\u59d3\u540d"]] <- paste0("Legislator ", query$page)
    data
  })
  a <- get_ly_legislators_by_term(9, page = 1, limit = 3, show_progress = FALSE)
  b <- get_ly_legislators_by_term(9, page = 2, limit = 3, show_progress = FALSE)
  expect_equal(a$metadata$current_page, 1)
  expect_equal(b$metadata$current_page, 2)
  expect_equal(calls$requests[[2]]$query$page, 2)
  expect_false(identical(a$legislators$name, b$legislators$name))
})

test_that("legislator lists return a typed empty frame", {
  local_ly_api_fixture("legislators", transform = function(data, query) {
    data$total <- 0L; data$total_page <- 0L; data$legislators <- list(); data
  })
  result <- get_ly_legislators_by_term(999, show_progress = FALSE)
  expect_equal(result$metadata$total, 0L)
  expect_equal(nrow(result$legislators), 0L)
  expect_type(result$legislators$term, "integer")
  expect_type(result$legislators$name, "character")
})

test_that("legislator list parameter validation rejects invalid pagination", {
  local_mocked_bindings(GET = function(...) stop("Unexpected HTTP"), .package = "httr")
  expect_error(get_ly_legislators_by_term(), "term parameter is required")
  expect_error(get_ly_legislators_by_term("9"), "term must be numeric")
  expect_error(get_ly_legislators_by_term(9, page = 0), "positive integer")
  expect_error(get_ly_legislators_by_term(9, limit = Inf), "positive integer")
})
