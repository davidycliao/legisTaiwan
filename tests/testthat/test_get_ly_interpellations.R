test_that("interpellations translate all filters to v2 fields", {
  calls <- local_ly_api_fixture("interpellations")
  result <- get_ly_interpellations(page = 1, limit = 1, legislator = "\u8d99\u5929\u9e9f",
                                  term = 9, session_period = 2, session_times = 1,
                                  meet_id = "\u9662\u6703-9-2-1", query = "\u6c2b\u80fd", show_progress = FALSE)
  expect_equal(calls$requests[[1]]$url, "https://ly.govapi.tw/v2/interpellations")
  expect_equal(calls$requests[[1]]$query,
               list(page = 1, limit = 1, "\u5c46" = 9, "\u6703\u671f" = 2, "\u6703\u6b21" = 1,
                    "\u8cea\u8a62\u59d4\u54e1" = "\u8d99\u5929\u9e9f", "\u6703\u8b70\u4ee3\u78bc" = "\u9662\u6703-9-2-1", q = "\u6c2b\u80fd"))
  expect_equal(result$metadata$total, 4)
  expect_equal(result$interpellations$id, "9-2-145")
  expect_equal(result$interpellations$legislators, "\u8d99\u5929\u9e9f")
  expect_match(result$interpellations$reason, "\u6c2b\u80fd")
  expect_identical(result$interpellations$term, 9L)
  expect_identical(result$interpellations$page_start, 289L)
  expect_identical(result$interpellations$ppg_url, NA_character_)
})

test_that("interpellations preserve all associated meeting codes", {
  local_ly_api_fixture("interpellations", transform = function(data, query) {
    data$interpellations[[1]][["\u6703\u8b70\u4ee3\u78bc\u5217\u8868"]] <- list("meeting-1", "meeting-2")
    data$interpellations[[1]]["\u8aaa\u660e"] <- list(NULL)
    data
  })
  result <- get_ly_interpellations(show_progress = FALSE)
  expect_equal(result$interpellations$meet_id, "meeting-1, meeting-2")
  expect_identical(result$interpellations$description, NA_character_)
})

test_that("interpellations forward pagination and return stable empty frames", {
  calls <- local_ly_api_fixture("interpellations", transform = function(data, query) {
    data$page <- query$page; data$limit <- query$limit
    if (query$page == 2) { data$interpellations <- list(); data$total <- 0L; data$total_page <- 0L }
    data
  })
  first <- get_ly_interpellations(limit = 1, show_progress = FALSE)
  empty <- get_ly_interpellations(page = 2, limit = 1, show_progress = FALSE)
  expect_equal(calls$requests[[2]]$query$page, 2)
  expect_equal(empty$metadata$current_page, 2)
  expect_equal(empty$metadata$total, 0L)
  expect_equal(nrow(empty$interpellations), 0L)
  expect_identical(names(empty$interpellations), names(first$interpellations))
  expect_type(empty$interpellations$term, "integer")
})

test_that("interpellations reject invalid arguments before HTTP", {
  local_mocked_bindings(GET = function(...) stop("Unexpected HTTP"), .package = "httr")
  expect_error(get_ly_interpellations(page = -1), "positive integer")
  expect_error(get_ly_interpellations(term = NA_real_), "positive integer")
  expect_error(get_ly_interpellations(session_times = c(1, 2)), "positive integer")
  expect_error(get_ly_interpellations(query = NA_character_), "non-empty string")
})

test_that("interpellations keep the requested term session and meeting number", {
  calls <- local_ly_api_fixture("interpellations")
  results <- get_ly_interpellations(
    term = 9, session_period = 2, session_times = 1, limit = 1,
    show_progress = FALSE
  )
  expect_gt(nrow(results$interpellations), 0)
  expect_true(all(results$interpellations$term == 9))
  expect_true(all(results$interpellations$sessionPeriod == 2))
  expect_true(all(results$interpellations$sessionTimes == 1))
  expect_equal(calls$requests[[1]]$query,
               list(page = 1, limit = 1, "\u5c46" = 9, "\u6703\u671f" = 2,
                    "\u6703\u6b21" = 1))
  expect_false("\u6703\u8b70\u4ee3\u78bc" %in% names(calls$requests[[1]]$query))
})

test_that("meeting numbers can be filtered without inventing a term or meeting code", {
  calls <- local_ly_api_fixture("interpellations")
  result <- get_ly_interpellations(session_times = 1, limit = 1, show_progress = FALSE)
  expect_equal(calls$requests[[1]]$query,
               list(page = 1, limit = 1, "\u6703\u6b21" = 1))
  expect_identical(result$interpellations$sessionTimes, 1L)
  expect_equal(result$metadata$filters_used, calls$requests[[1]]$query)
})

test_that("interpellations retain source_page compatibility and prefer the current field", {
  for (source_field in c("source_page", "ppg_url")) {
    local_ly_api_fixture("interpellations", transform = function(data, query) {
      data$interpellations[[1]][["\u4f86\u6e90\u9801\u9762"]] <- NULL
      data$interpellations[[1]][[source_field]] <- "https://example.invalid/legacy-record"
      data
    })
    result <- get_ly_interpellations(show_progress = FALSE)
    expect_equal(result$interpellations$ppg_url, "https://example.invalid/legacy-record")
  }
  local_ly_api_fixture("interpellations", transform = function(data, query) {
    data$interpellations[[1]][["\u4f86\u6e90\u9801\u9762"]] <- "https://example.invalid/current-record"
    data$interpellations[[1]]$source_page <- "https://example.invalid/legacy-record"
    data
  })
  result <- get_ly_interpellations(show_progress = FALSE)
  expect_equal(result$interpellations$ppg_url, "https://example.invalid/current-record")
})
