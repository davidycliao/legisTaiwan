test_that("bill listing preserves values, nullable fields and every filter", {
  payload <- list(total = 2L, total_page = 1L, page = 1L, limit = 2L, bills = list(
    list("\u8b70\u6848\u7de8\u865f" = "B1", "\u8b70\u6848\u540d\u7a31" = "Example bill",
         "\u8b70\u6848\u72c0\u614b" = "Passed", "\u8b70\u6848\u985e\u5225" = "Law",
         "\u63d0\u6848\u4f86\u6e90" = "Legislator", "\u6703\u671f" = 6L, "\u5c46" = 11L,
         "\u6700\u65b0\u9032\u5ea6\u65e5\u671f" = "2026-12-01", "\u63d0\u6848\u4eba" = c("A", "B"),
         "\u63d0\u6848\u55ae\u4f4d/\u63d0\u6848\u59d4\u54e1" = "A", url = "https://example.test/B1"),
    list("\u8b70\u6848\u7de8\u865f" = "B2")
  ))
  calls <- local_remaining_v2_response(payload)
  output <- capture.output(result <- get_ly_bills(
    per_page = 2, term = 11, session = 6, bill_type = "Law", current_status = "Passed",
    process_status = "Review", proposer = "A", cosigner = "B", source = "Legislator",
    bill_id = "B1", law_id = "L1", meeting_code = "M1"
  ))
  expect_equal(nrow(result$bills), 2L)
  expect_equal(result$bills[["\u8b70\u6848\u7de8\u865f"]], c("B1", "B2"))
  expect_identical(result$bills[["\u6703\u671f"]], c(6L, NA_integer_))
  expect_equal(result$bills[["\u63d0\u6848\u4eba"]], c("A, B", NA_character_))
  expect_equal(result$bills[["\u63d0\u6848\u55ae\u4f4d"]], c("A", NA_character_))
  expect_equal(result$bills$url, c("https://example.test/B1", NA_character_))
  expect_equal(calls$queries[[1]], result$metadata$filters_used)
  expect_equal(calls$queries[[1]], list(
    page = 1, limit = 2, "\u5c46" = 11, "\u6703\u671f" = 6,
    "\u8b70\u6848\u985e\u5225" = "Law", "\u8b70\u6848\u72c0\u614b" = "Passed",
    "\u8b70\u6848\u6d41\u7a0b.\u72c0\u614b" = "Review", "\u63d0\u6848\u4eba" = "A",
    "\u9023\u7f72\u4eba" = "B", "\u63d0\u6848\u4f86\u6e90" = "Legislator",
    "\u8b70\u6848\u7de8\u865f" = "B1", "\u6cd5\u5f8b\u7de8\u865f" = "L1",
    "\u6703\u8b70\u4ee3\u78bc" = "M1"
  ))
  expect_equal(calls$queries[[1]][["\u8b70\u6848\u6d41\u7a0b.\u72c0\u614b"]], "Review")
  expect_equal(calls$queries[[1]][["\u6cd5\u5f8b\u7de8\u865f"]], "L1")
  expect_true(any(grepl("Total bills processed: 2", output, fixed = TRUE)))
})

test_that("committee listings preserve duties, types, filters and summary counts", {
  payload <- list(total = 2L, total_page = 1L, page = 1L, limit = 2L, committees = list(
    list("\u59d4\u54e1\u6703\u4ee3\u865f" = 15L, "\u59d4\u54e1\u6703\u540d\u7a31" = "Interior",
         "\u59d4\u54e1\u6703\u8077\u638c" = "Interior affairs", "\u59d4\u54e1\u6703\u985e\u5225:str" = "Standing"),
    list("\u59d4\u54e1\u6703\u4ee3\u865f" = 16L, "\u59d4\u54e1\u6703\u540d\u7a31" = "Foreign",
         "\u59d4\u54e1\u6703\u8077\u638c" = "Foreign affairs", "\u59d4\u54e1\u6703\u985e\u5225:str" = "Special")
  ))
  calls <- local_remaining_v2_response(payload)
  output <- capture.output(result <- get_ly_committees_type(per_page = 2, type = "Standing Committee", code = 15))
  expect_equal(result$committees[["\u4ee3\u865f"]], c(15L, 16L))
  expect_equal(result$committees[["\u8077\u638c"]], c("Interior affairs", "Foreign affairs"))
  expect_equal(result$committees[["\u985e\u5225"]], c("Standing", "Special"))
  expect_equal(calls$queries[[1]][["\u59d4\u54e1\u6703\u4ee3\u865f"]], 15)
  expect_identical(calls$queries[[1]][["\u59d4\u54e1\u6703\u985e\u5225"]], 1L)
  expect_true(any(grepl("Standing: 1", output, fixed = TRUE)))
  expect_true(any(grepl("15 (Interior): 1", output, fixed = TRUE)))
})

test_that("meeting listings combine attendance and choose the correct content source", {
  payload <- list(total = 2L, total_page = 1L, page = 1L, limit = 2L, filter = list(term = 11), meets = list(
    list(name = "Speech", "\u6703\u8b70\u4ee3\u78bc" = "M1", "\u6703\u8b70\u7a2e\u985e" = "Committee",
         "\u5c46" = 11L, "\u6703\u671f" = 6L, "\u6703\u6b21" = 1L,
         "\u767c\u8a00\u7d00\u9304" = list(list(legislatorNameList = c("A", "B"), meetingContent = "Speech text"),
                                             list(legislatorNameList = c("B", "C"))),
         "\u8b70\u4e8b\u9304" = list("\u51fa\u5e2d\u59d4\u54e1" = c("D", "A")),
         "\u6703\u8b70\u8cc7\u6599" = list(list("\u6703\u8b70\u5730\u9ede" = "Room 1", "\u59d4\u54e1\u6703\u53ec\u96c6\u59d4\u54e1" = "A")),
         "\u65e5\u671f" = c("2026-12-01", "2026-12-02")),
    list(name = "Minutes", "\u6703\u8b70\u4ee3\u78bc" = "M2", "\u6703\u8b70\u7a2e\u985e" = "Committee",
         "\u5c46" = 11L, "\u6703\u671f" = 6L, "\u6703\u6b21" = 2L,
         "\u6703\u8b70\u8cc7\u6599" = list(list("\u6703\u8b70\u4e8b\u7531" = "Minutes text")))
  ))
  calls <- local_remaining_v2_response(payload)
  output <- capture.output(result <- get_ly_committee_meets(
    15, per_page = 2, term = 11, session = 6, meeting_code = "M1", meeting_type = "Committee",
    attending_member = "A", date = "2026-12-01", meeting_number = "N1", bill_id = "B1"
  ))
  expect_equal(result$meetings[["\u6703\u8b70\u5167\u5bb9"]], c("Speech text", "Minutes text"))
  expect_equal(result$meetings[["\u51fa\u5e2d\u59d4\u54e1"]], c("A, B, C, D", NA_character_))
  expect_equal(result$meetings[["\u6703\u8b70\u65e5\u671f"]], c("2026-12-01, 2026-12-02", NA_character_))
  expect_equal(result$metadata$filters, list(term = 11L))
  expect_equal(calls$queries[[1]][["\u6703\u8b70\u8cc7\u6599.\u6703\u8b70\u7de8\u865f"]], "N1")
  expect_equal(calls$queries[[1]][["\u65e5\u671f"]], "2026-12-01")
  expect_true(any(grepl("Session 6: 2", output, fixed = TRUE)))
  expect_true(any(grepl("Room 1: 1", output, fixed = TRUE)))
})

test_that("empty v2 listings retain typed schemas and work with progress enabled", {
  local_remaining_v2_response(list(total = 0L, total_page = 0L, page = 1L, limit = 20L,
                                  bills = list(), committees = list(), meets = list()))
  invisible(capture.output(bills <- get_ly_bills()))
  invisible(capture.output(committees <- get_ly_committees_type()))
  invisible(capture.output(meets <- get_ly_committee_meets(15)))
  expect_equal(nrow(bills$bills), 0L)
  expect_type(bills$bills[["\u5c46"]], "integer")
  expect_equal(nrow(committees$committees), 0L)
  expect_type(committees$committees[["\u4ee3\u865f"]], "integer")
  expect_equal(nrow(meets$meetings), 0L)
  expect_type(meets$meetings[["\u6703\u671f"]], "integer")
})

test_that("v2 listing HTTP failures are surfaced with and without progress", {
  local_remaining_v2_response(list(error = TRUE), status = 503L)
  for (progress in c(FALSE, TRUE)) {
    invisible(capture.output(expect_error(get_ly_bills(show_progress = progress), "status code: 503")))
    invisible(capture.output(expect_error(get_ly_committees_type(show_progress = progress), "status code: 503")))
    invisible(capture.output(expect_error(get_ly_committee_meets(15, show_progress = progress), "status code: 503")))
  }
})

test_that("committee meeting inputs and connection failures are explicit", {
  local_mocked_bindings(GET = function(...) stop("Connection lost"), .package = "httr")
  expect_error(get_ly_committee_meets(), "committee_id is required")
  expect_error(get_ly_committee_meets("15"), "committee_id must be numeric")
  for (progress in c(FALSE, TRUE)) {
    invisible(capture.output(expect_error(get_ly_committee_meets(15, show_progress = progress),
                                         "API request failed: Connection lost", fixed = TRUE)))
  }
})

test_that("network verbose output agrees with returned rankings and graph sizes", {
  withr::with_seed(94216, {
    bills <- data.frame(billProposer = c("A;B", "B;C", "A;C"))
    output <- capture.output(top <- bill_to_network(bills, top_n = 2))
    expect_equal(nrow(top$nodes), 2L)
    expect_true(any(grepl("Network density:", output, fixed = TRUE)))
    expect_true(any(grepl("important legislators ranking:", output, fixed = TRUE)))
    output <- capture.output(all <- bill_to_network(bills, use_all = TRUE))
    expect_equal(igraph::vcount(all$igraph), 3L)
    expect_true(any(grepl("Using all legislators, total 3", output, fixed = TRUE)))
    expect_true(any(grepl("Community detection results:", output, fixed = TRUE)))
    output <- capture.output(empty <- bill_to_network(data.frame(billProposer = character())))
    expect_equal(igraph::vcount(empty$igraph), 0L)
    expect_true(any(grepl("Number of connections: 0", output, fixed = TRUE)))
    expect_error(bill_to_network(list(billProposer = "A")), "df must be a data frame")
  })
})

test_that("API wrappers emit progress and reject primitive JSON responses", {
  local_ly_api_fixture("detail")
  output <- capture.output(detail <- get_ly_legislator_detail(9, "A"))
  expect_equal(detail$term, 9L)
  expect_true(any(grepl("Fetching legislator details", output, fixed = TRUE)))
  local_ly_api_fixture("legislators")
  output <- capture.output(result <- get_ly_legislators_by_term(9))
  expect_equal(nrow(result$legislators), 1L)
  expect_true(any(grepl("Fetching legislators", output, fixed = TRUE)))
  local_ly_api_fixture("ivods", transform = function(data, query) 1L)
  expect_error(get_ly_ivod(show_progress = FALSE), "Invalid API response")
})
