test_that("get_ly_legislator_cosign_bills forwards v2 role filters and normalizes bill fields", {
  calls <- local_ly_api_fixture("cosign")
  result <- get_ly_legislator_cosign_bills(9, "\u738b\u91d1\u5e73", limit = 1, show_progress = FALSE)
  expect_equal(calls$requests[[1]]$url, "https://ly.govapi.tw/v2/bills")
  expect_equal(calls$requests[[1]]$query[["\u9023\u7f72\u4eba"]], "\u738b\u91d1\u5e73")
  expect_equal(calls$requests[[1]]$query[["\u5c46"]], 9)
  expect_equal(calls$requests[[1]]$query$limit, 1)
  expect_named(result, c("metadata", "bills"))
  expect_named(result$bills, c("billNo", "\u8b70\u6848\u540d\u7a31", "\u63d0\u6848\u55ae\u4f4d", "\u8b70\u6848\u72c0\u614b", "\u8b70\u6848\u985e\u5225",
                              "\u63d0\u6848\u4f86\u6e90", "meet_id", "\u6703\u671f", "\u5b57\u865f", "\u63d0\u6848\u7de8\u865f", "\u5c46\u671f", "mtime"))
  expect_identical(result$bills$billNo, "1050222070202000")
  expect_identical(result$bills$mtime, "2024-01-19T00:17:27+08:00")
  expect_identical(result$bills[["\u5c46\u671f"]], 9L)
  expect_identical(result$bills[["\u6703\u671f"]], 1L)
  expect_identical(result$bills[["\u8b70\u6848\u540d\u7a31"]], "\u300c\u53f0\u4e5d\u7dda\u9053\u8def\u6539\u5584\u5efa\u8a2d\u7279\u5225\u689d\u4f8b\u8349\u6848\u300d\uff0c\u8acb\u5be9\u8b70\u6848\u3002")
  expect_equal(result$metadata$total, 84)
  expect_equal(result$metadata$per_page, 1)
})

test_that("get_ly_legislator_cosign_bills forwards pagination", {
  calls <- local_ly_api_fixture("cosign", transform = function(data, query) {
    data$page <- query$page; data$limit <- query$limit; data
  })
  result <- get_ly_legislator_cosign_bills(9, "\u738b\u91d1\u5e73", page = 2, limit = 3, show_progress = FALSE)
  expect_equal(calls$requests[[1]]$query$page, 2)
  expect_equal(result$metadata$current_page, 2)
  expect_equal(result$metadata$per_page, 3)
})

test_that("get_ly_legislator_cosign_bills keeps nullable and empty bill schemas stable", {
  local_ly_api_fixture("cosign", transform = function(data, query) {
    data$bills[[1]]["\u63d0\u6848\u55ae\u4f4d/\u63d0\u6848\u59d4\u54e1"] <- list(NULL)
    data$bills[[1]]["\u8cc7\u6599\u6293\u53d6\u6642\u9593"] <- list(NULL)
    if (query$page == 2) { data$bills <- list(); data$total <- 0L; data$total_page <- 0L }
    data
  })
  result <- get_ly_legislator_cosign_bills(9, "\u738b\u91d1\u5e73", show_progress = FALSE)
  expect_identical(result$bills[["\u63d0\u6848\u55ae\u4f4d"]], NA_character_)
  expect_identical(result$bills$mtime, NA_character_)
  empty <- get_ly_legislator_cosign_bills(9, "\u738b\u91d1\u5e73", page = 2, show_progress = FALSE)
  expect_equal(nrow(empty$bills), 0L)
  expect_equal(empty$metadata$total, 0L)
  expect_identical(names(empty$bills), names(result$bills))
  expect_type(empty$bills[["\u5c46\u671f"]], "integer")
})

test_that("get_ly_legislator_cosign_bills validates inputs before sending requests", {
  local_mocked_bindings(GET = function(...) stop("Unexpected HTTP"), .package = "httr")
  expect_error(get_ly_legislator_cosign_bills(), "term parameter is required")
  expect_error(get_ly_legislator_cosign_bills(9), "name parameter is required")
  expect_error(get_ly_legislator_cosign_bills("9", "\u738b\u91d1\u5e73"), "term must be numeric")
  expect_error(get_ly_legislator_cosign_bills(9, 123), "name must be character")
  expect_error(get_ly_legislator_cosign_bills(9, "\u738b\u91d1\u5e73", page = -1), "positive integer")
  expect_error(get_ly_legislator_cosign_bills(9, "\u738b\u91d1\u5e73", limit = 1.5), "positive integer")
})
