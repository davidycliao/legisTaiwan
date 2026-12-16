test_that("nested pagination totals are read as counts rather than records", {
  local_ly_api_fixture("legislators", transform = function(data, query) {
    data$total <- list(value = 23L, relation = "eq")
    data$total_page <- 5L
    data$page <- 2L
    data$limit <- 5L
    data
  })

  result <- get_ly_legislators_by_term(11, page = 2, limit = 5,
                                       show_progress = FALSE)
  expect_equal(result$metadata,
               list(total = 23L, total_page = 5L, current_page = 2L, per_page = 5L))
  expect_equal(nrow(result$legislators), 1L)
})

test_that("nested pagination totals still require a valid numeric count", {
  for (total in list(list(value = "23"), list(value = -1L), list(relation = "eq"))) {
    local_ly_api_fixture("legislators", transform = function(data, query) {
      data$total <- total
      data
    })
    expect_error(get_ly_legislators_by_term(11, show_progress = FALSE),
                 "Invalid API pagination metadata", fixed = TRUE)
  }
})

test_that("absent and empty nested meeting data do not discard independent meeting records", {
  local_remaining_v2_response(list(
    total = 2L, total_page = 1L, page = 1L, limit = 2L,
    meets = list(
      list(name = "Absent meeting data", "\u6703\u8b70\u4ee3\u78bc" = "M1",
           "\u767c\u8a00\u7d00\u9304" = list(list(
             legislatorNameList = "A", meetingContent = "Speech content"))),
      list(name = "Empty meeting data", "\u6703\u8b70\u4ee3\u78bc" = "M2",
           "\u6703\u8b70\u8cc7\u6599" = list(),
           "\u8b70\u4e8b\u9304" = list("\u51fa\u5e2d\u59d4\u54e1" = "B"))
    )
  ))

  result <- get_ly_committee_meets(15, per_page = 2, show_progress = FALSE)
  expect_equal(nrow(result$meetings), 2L)
  expect_equal(result$meetings[["\u6703\u8b70\u4ee3\u78bc"]], c("M1", "M2"))
  expect_equal(result$meetings[["\u6703\u8b70\u540d\u7a31"]],
               c("Absent meeting data", "Empty meeting data"))
  expect_identical(result$meetings[["\u5730\u9ede"]], rep(NA_character_, 2L))
  expect_identical(result$meetings[["\u53ec\u59d4"]], rep(NA_character_, 2L))
  expect_equal(result$meetings[["\u51fa\u5e2d\u59d4\u54e1"]], c("A", "B"))
  expect_equal(result$meetings[["\u6703\u8b70\u5167\u5bb9"]],
               c("Speech content", NA_character_))
})
