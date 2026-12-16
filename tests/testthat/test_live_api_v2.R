# Run explicitly with NOT_CRAN=true and LEGISTAIWAN_LIVE_TESTS=true.
# Cached responses make these small live queries independent of test order.
local({
  state <- new.env(parent = emptyenv())
  state$cache <- new.env(parent = emptyenv())
  state$last_finished <- NULL
  state$rate_limited <- FALSE

  live_request <- function(key, code) {
    skip_ly_live()
    testthat::skip_if_not(ly_live_tests_enabled(),
      "Live API tests require NOT_CRAN=true and LEGISTAIWAN_LIVE_TESTS=true")
    if (state$rate_limited) {
      stop("Live API requests stopped after an earlier HTTP 429 response.", call. = FALSE)
    }
    if (exists(key, envir = state$cache, inherits = FALSE)) {
      result <- get(key, envir = state$cache, inherits = FALSE)
    } else {
      if (!is.null(state$last_finished)) {
        elapsed <- as.numeric(difftime(Sys.time(), state$last_finished, units = "secs"))
        if (elapsed < 15) Sys.sleep(15 - elapsed)
      }
      # Individual API functions may set their own longer request timeout.
      # with_config() restores the caller's HTTP defaults when this call ends.
      result <- tryCatch(
        httr::with_config(httr::config(timeout = 20, connecttimeout = 10), force(code)),
        error = function(error) error,
        finally = { state$last_finished <- Sys.time() }
      )
      assign(key, result, envir = state$cache)
    }
    if (inherits(result, "error")) {
      if (grepl("\\b429\\b", conditionMessage(result))) state$rate_limited <- TRUE
      stop(result)
    }
    result
  }

  legislators <- function(page = 1L) {
    live_request(paste0("legislators-", page),
      get_ly_legislators_by_term(11, page = page, limit = 2, show_progress = FALSE))
  }
  proposed_bills <- function(page = 1L) {
    live_request(paste0("proposed-bills-", page),
      get_ly_legislator_bills(9, "\u738b\u91d1\u5e73", page = page, limit = 1,
                            show_progress = FALSE))
  }
  expect_page <- function(result, key, page, per_page, rows) {
    expect_s3_class(result[[key]], "data.frame")
    expect_equal(nrow(result[[key]]), rows)
    expect_equal(result$metadata$current_page, page)
    expect_equal(result$metadata$per_page, per_page)
    expect_gte(result$metadata$total, nrow(result[[key]]))
    expect_equal(result$metadata$total_page,
                 ceiling(result$metadata$total / result$metadata$per_page))
  }

  test_that("live v2 legislators keep term and distinct records across pages", {
    skip_ly_live()
    first <- legislators(1L)
    second <- legislators(2L)
    expect_page(first, "legislators", 1L, 2L, 2L)
    expect_page(second, "legislators", 2L, 2L, 2L)
    expect_equal(first$metadata$total, second$metadata$total)
    rows <- rbind(first$legislators, second$legislators)
    expect_identical(rows$term, rep(11L, 4L))
    expect_false(anyNA(rows$name))
    expect_true(all(nzchar(rows$name)))
    expect_equal(length(unique(rows$name)), nrow(rows))
  })

  test_that("live v2 detail matches an identity returned by the list endpoint", {
    skip_ly_live()
    first <- legislators(1L)$legislators
    expect_gt(nrow(first), 0L)
    detail <- live_request("legislator-detail",
      get_ly_legislator_detail(first$term[[1L]], first$name[[1L]], show_progress = FALSE))
    expect_identical(detail$term, first$term[[1L]])
    expect_identical(detail$name, first$name[[1L]])
    expect_identical(detail$party, first$party[[1L]])
    expect_identical(detail$areaName, first$areaName[[1L]])
  })

  test_that("live v2 proposed bills keep historical scope and distinct pages", {
    skip_ly_live()
    first <- proposed_bills(1L)
    second <- proposed_bills(2L)
    expect_page(first, "bills", 1L, 1L, 1L)
    expect_page(second, "bills", 2L, 1L, 1L)
    expect_equal(first$metadata$total, second$metadata$total)
    rows <- rbind(first$bills, second$bills)
    expect_identical(rows[["\u5c46\u671f"]], rep(9L, 2L))
    expect_false(anyNA(rows$billNo))
    expect_true(all(nzchar(rows$billNo)))
    expect_equal(length(unique(rows$billNo)), 2L)
    expect_false(anyNA(rows[["\u8b70\u6848\u540d\u7a31"]]))
    expect_true(all(nzchar(rows[["\u8b70\u6848\u540d\u7a31"]])))
  })

  test_that("live v2 interpellations honor the requested legislator term and session", {
    skip_ly_live()
    result <- live_request("interpellations",
      get_ly_interpellations(term = 9, session_period = 2, session_times = 1,
        legislator = "\u8d99\u5929\u9e9f", limit = 1, show_progress = FALSE))
    expect_page(result, "interpellations", 1L, 1L, 1L)
    row <- result$interpellations
    expect_identical(row$term, 9L)
    expect_identical(row$sessionPeriod, 2L)
    expect_identical(row$sessionTimes, 1L)
    expect_false(anyNA(row$id))
    expect_true(all(nzchar(row$id)))
    expect_match(row$legislators, "\u8d99\u5929\u9e9f", fixed = TRUE)
  })

  test_that("live v2 committee meetings retain their requested committee and term", {
    skip_ly_live()
    result <- live_request("committee-meetings",
      get_ly_committee_meets(15, term = 11, per_page = 1, show_progress = FALSE))
    expect_page(result, "meetings", 1L, 1L, 1L)
    row <- result$meetings
    expect_identical(row[["\u5c46\u671f"]], 11L)
    expect_match(row[["\u6703\u8b70\u4ee3\u78bc"]], "^\u59d4\u54e1\u6703-11-[0-9]+-15-")
    expect_false(anyNA(row[["\u6703\u8b70\u540d\u7a31"]]))
    expect_true(all(nzchar(row[["\u6703\u8b70\u540d\u7a31"]])))
  })

  test_that("live v2 out-of-range pages preserve an empty typed bill frame", {
    skip_ly_live()
    first <- proposed_bills(1L)
    page <- first$metadata$total_page + 1
    empty <- proposed_bills(page)
    expect_page(empty, "bills", page, 1L, 0L)
    expect_equal(empty$metadata$total, first$metadata$total)
    expect_equal(empty$metadata$total_page, first$metadata$total_page)
    expect_identical(names(empty$bills), names(first$bills))
    expect_identical(vapply(empty$bills, typeof, character(1)),
                     vapply(first$bills, typeof, character(1)))
  })

  test_that("live v2 missing committees report API errors rather than empty meetings", {
    skip_ly_live()
    expect_error(live_request("missing-committee",
      get_ly_committee_meets(999, per_page = 1, show_progress = FALSE)),
      "API request failed: \u627e\u4e0d\u5230\u8cc7\u6599|status code: 404")
  })

  test_that("live v2 excessive page depth reports the upstream limit", {
    skip_ly_live()
    expect_error(live_request("excessive-page",
      get_ly_legislators_by_term(11, page = 10001, limit = 1, show_progress = FALSE)),
      "status code: 413", fixed = TRUE)
  })

})
