# Government historical records may come from the live API or its official archive.
local({
  state <- new.env(parent = emptyenv())
  state$json <- NULL

  test_that("live committee records retain the requested historical scope and source", {
    skip_ly_live()
    result <- get_committee_record(10, 4, verbose = FALSE)
    expect_gt(nrow(result$data), 0L)
    expect_equal(result$retrieved_number, nrow(result$data))
    expect_true(all(as.integer(result$data$term) == 10L))
    expect_true(all(as.integer(result$data$sessionPeriod) == 4L))
    expect_true(all(c("meetingNo", "billNo", "billName", "docUrl") %in% names(result$data)))
    expect_false(any(!nzchar(names(result$data))))
    if (grepl("usageFile.action", result$url, fixed = TRUE)) {
      expect_match(result$url, "^https://data[.]ly[.]gov[.]tw/odw/usageFile[.]action[?]")
      expect_match(result$api_url, "ID46Action[.]action")
    } else {
      expect_match(result$url, "ID46Action[.]action")
    }
  })

  speech <- function(format) {
    result <- get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE, format = format)
    expect_gt(nrow(result$data), 0L)
    expect_equal(result$retrieved_number, nrow(result$data))
    expect_equal(ncol(result$data), 15L)
    expect_identical(result$format, format)
    expect_true(all(as.integer(result$data$term) == 8L))
    expect_true(all(as.integer(result$data$sessionPeriod) == 8L))
    expect_true(all(as.character(result$data$meetingDate) == "2015-10-01"))
    expect_true(all(grepl("^https://ivod[.]ly[.]gov[.]tw/Play/", result$data$videoUrl)))
    if (grepl("usageFile.action", result$url, fixed = TRUE)) {
      expect_match(result$url, "^https://data[.]ly[.]gov[.]tw/odw/usageFile[.]action[?]")
      expect_match(result$api_url, "ID148Action[.]action")
    } else {
      expect_match(result$url, "ID148Action[.]action")
    }
    result
  }
  json_speech <- function() {
    if (is.null(state$json)) state$json <- speech("json")
    state$json
  }

  test_that("live historical speech videos retain inclusive dates in JSON", {
    skip_ly_live()
    expect_identical(json_speech()$format, "json")
  })

  test_that("live historical speech CSV agrees with JSON identities", {
    skip_ly_live()
    first <- json_speech()
    Sys.sleep(2)
    second <- speech("csv")
    expect_identical(names(second$data), names(first$data))
    identity <- function(data) paste(data$meetingDate, data$legislatorName, data$videoUrl, sep = "|")
    expect_identical(sort(identity(second$data)), sort(identity(first$data)))
  })
})
