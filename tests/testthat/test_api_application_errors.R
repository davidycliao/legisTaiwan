# HTTP 200 can still carry the API's genuine not-found error envelope.
for (case in list(
  list(label = "bill list", call = function(progress) get_ly_bills(show_progress = progress)),
  list(label = "committee list", call = function(progress) get_ly_committees_type(show_progress = progress)),
  list(label = "committee meetings", call = function(progress) get_ly_committee_meets(999, show_progress = progress)),
  list(label = "statistics", call = function(progress) get_tly_stat())
)) {
  local({
    current <- case
    test_that(paste(current$label, "propagates HTTP200 application errors instead of empty data"), {
      calls <- local_remaining_v2_response(list(error = TRUE, message = "Missing API record"))
      for (progress in c(FALSE, TRUE)) {
        expect_error(invisible(capture.output(current$call(progress))),
                     "API request failed: Missing API record", fixed = TRUE)
      }
      expect_length(calls$queries, 2L)
    })

    test_that(paste(current$label, "rejects scalar JSON envelopes"), {
      local_remaining_v2_response(42L)
      expect_error(invisible(capture.output(current$call(TRUE))),
                   "Invalid API response", fixed = TRUE)
    })
  })
}

test_that("a valid empty committee relation remains distinct from a not-found error", {
  local_remaining_v2_response(list(total = 0L, total_page = 0L, page = 1L,
    limit = 1L, filter = list(), meets = list(), error_details = TRUE))
  result <- get_ly_committee_meets(15, per_page = 1, show_progress = FALSE)
  expect_equal(nrow(result$meetings), 0L)
  expect_equal(result$metadata$total, 0L)
  expect_identical(result$meetings[["\u6703\u671f"]], integer())
})

test_that("malformed error flags cannot turn failed responses into empty records", {
  for (flag in list(NULL, 1L, "maintenance", NA, list(TRUE, FALSE))) {
    local_remaining_v2_response(list(error = flag, total = 0L, total_page = 0L,
      page = 1L, limit = 1L, meets = list()))
    expect_error(get_ly_committee_meets(15, per_page = 1, show_progress = FALSE),
                 "error must be a single logical value", fixed = TRUE)
  }
})
