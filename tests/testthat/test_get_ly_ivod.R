test_that("IVOD reads current v2 fields including nested meeting data", {
  calls <- local_ly_api_fixture("ivods")
  result <- get_ly_ivod(term = 11, session_period = 6, limit = 1, show_progress = FALSE)
  expect_equal(calls$requests[[1]]$url, "https://ly.govapi.tw/v2/ivods")
  expect_equal(calls$requests[[1]]$query, list(page = 1, limit = 1, "\u5c46" = 11, "\u6703\u671f" = 6))
  expect_equal(result$metadata$per_page, 1)
  expect_identical(result$ivods$id, "17897")
  expect_match(result$ivods$url, "^https://ivod[.]ly[.]gov[.]tw/Play/")
  expect_identical(result$ivods$duration, 3840L)
  expect_identical(result$ivods$video_length, "01:04:00")
  expect_identical(result$ivods$term, 11L)
  expect_identical(result$ivods$session_period, 6L)
  expect_equal(result$ivods$meet_id, "\u59d4\u54e1\u6703-11-6-20-10")
  expect_equal(result$ivods$date, "2026-12-14")
  expect_match(result$ivods$meeting_time, "^2026-12-14T09:00:00")
})

test_that("IVOD tolerates null optional fields and meeting data", {
  local_ly_api_fixture("ivods", transform = function(data, query) {
    data$ivods[[1]]["\u6703\u8b70\u8cc7\u6599"] <- list(NULL)
    data$ivods[[1]]["\u5f71\u7247\u9577\u5ea6"] <- list(NULL)
    data$ivods[[1]]["video_url"] <- list(NULL)
    data
  })
  result <- get_ly_ivod(show_progress = FALSE)
  expect_equal(nrow(result$ivods), 1L)
  expect_identical(result$ivods$term, NA_integer_)
  expect_identical(result$ivods$duration, NA_integer_)
  expect_identical(result$ivods$video_length, NA_character_)
  expect_identical(result$ivods$video_url, NA_character_)
})

test_that("IVOD pagination and empty result types are stable", {
  calls <- local_ly_api_fixture("ivods", transform = function(data, query) {
    data$page <- query$page; data$limit <- query$limit
    if (query$page == 2) { data$ivods <- list(); data$total <- 0L; data$total_page <- 0L }
    data
  })
  first <- get_ly_ivod(show_progress = FALSE)
  empty <- get_ly_ivod(page = 2, limit = 3, show_progress = FALSE)
  expect_equal(calls$requests[[2]]$query$page, 2)
  expect_equal(empty$metadata$current_page, 2)
  expect_equal(empty$metadata$per_page, 3)
  expect_equal(nrow(empty$ivods), 0L)
  expect_equal(empty$metadata$total, 0L)
  expect_identical(names(empty$ivods), names(first$ivods))
  expect_type(empty$ivods$duration, "integer")
  expect_type(empty$ivods$id, "character")
})

test_that("IVOD validates optional filters and pagination", {
  local_mocked_bindings(GET = function(...) stop("Unexpected HTTP"), .package = "httr")
  expect_error(get_ly_ivod(term = "9"), "term must be numeric")
  expect_error(get_ly_ivod(session_period = 0), "positive integer")
  expect_error(get_ly_ivod(page = c(1, 2)), "positive integer")
  expect_error(get_ly_ivod(limit = NULL), "limit must be numeric")
})
