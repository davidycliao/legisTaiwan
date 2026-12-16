test_that("current speech-video JSON uses the replacement official dataset", {
  payload <- data.frame(term = "11", sessionPeriod = "2", meetingDate = "2024-10-01",
                        legislatorName = "A", videoUrl = "https://ivod.ly.gov.tw/Play/Clip/1")
  calls <- local_meeting_api(list(dataList = payload))
  result <- get_speech_video(11, 2, "113/10/01", "113/10/01", verbose = FALSE)
  expect_equal(result$data, tibble::as_tibble(payload))
  expect_identical(result$variable_names, names(payload))
  expect_equal(result$retrieved_number, 1L)
  expect_equal(result$manual_info, "https://data.ly.gov.tw/getds.action?id=421")
  expect_match(calls$json, "^https://data[.]ly[.]gov[.]tw/odw/ID421Action[.]action[?]")
  expect_equal(result$url, calls$json)
  query <- httr::parse_url(calls$json)$query
  expect_equal(query$term, "11")
  expect_equal(query$sessionPeriod, "2")
  expect_identical(result$session_period, "02")
  expect_equal(query$meetingDateS, "113/10/01")
  expect_equal(query$meetingDateE, "113/10/01")
  expect_equal(query$fileType, "json")
})

test_that("current speech-video CSV routes by date with unspecified filters", {
  payload <- data.frame(term = 11L, sessionPeriod = 2L, meetingDate = "2024-10-01")
  calls <- local_meeting_api(payload)
  result <- get_speech_video(start_date = "113/10/01", end_date = "113/10/01",
                             format = "csv", verbose = FALSE)
  expect_equal(result$data, tibble::as_tibble(payload))
  expect_equal(result$manual_info, "https://data.ly.gov.tw/getds.action?id=421")
  expect_identical(result$term, "")
  expect_identical(result$session_period, "")
  expect_length(calls$json, 0L)
  expect_match(calls$csv, "/ID421Action[.]action[?]")
  query <- httr::parse_url(calls$csv)$query
  expect_equal(query$term, "")
  expect_equal(query$sessionPeriod, "")
  expect_equal(query$fileType, "csv")
})

test_that("explicit speech-video terms and sessions select the complete archive", {
  cases <- list(
    list(term = 9, session = NULL, dataset = 148),
    list(term = 10, session = 4, dataset = 148),
    list(term = 10, session = 5, dataset = 421),
    list(term = 10, session = 8, dataset = 421),
    list(term = 11, session = NULL, dataset = 421)
  )
  for (case in cases) {
    calls <- local_meeting_api(list(dataList = data.frame(meetingDate = "2022-02-25")))
    result <- get_speech_video(case$term, case$session, "110/10/01", "113/10/30",
                               verbose = FALSE)
    expect_match(calls$json, paste0("/ID", case$dataset, "Action[.]action[?]"))
    expect_equal(result$manual_info, paste0("https://data.ly.gov.tw/getds.action?id=", case$dataset))
    expect_length(calls$json, 1L)
    query <- httr::parse_url(calls$json)$query
    expected <- if (is.null(case$session)) "" else if (case$dataset == 421) as.character(case$session) else sprintf("%02d", case$session)
    expect_equal(query$sessionPeriod, expected)
  }
})

test_that("speech-video date routing honors the verified session boundary", {
  cases <- list(
    list(term = NULL, session = NULL, date = "111/02/24", dataset = 148),
    list(term = NULL, session = NULL, date = "111/02/25", dataset = 421),
    list(term = 10, session = NULL, date = "111/02/24", dataset = 148),
    list(term = 10, session = NULL, date = "111/02/25", dataset = 421),
    list(term = NULL, session = 4, date = "111/02/25", dataset = 421)
  )
  for (case in cases) {
    calls <- local_meeting_api(list(dataList = data.frame(meetingDate = "2022-02-25")))
    get_speech_video(case$term, case$session, case$date, case$date, verbose = FALSE)
    expect_match(calls$json, paste0("/ID", case$dataset, "Action[.]action[?]"))
    expect_length(calls$json, 1L)
  }
})

test_that("ambiguous speech-video ranges must be split before any network request", {
  calls <- local_meeting_api()
  local_mocked_bindings(check_internet = function(...) stop("Unexpected network check"),
                         .package = "legisTaiwan")
  for (args in list(list(), list(term = 10), list(session_period = 4))) {
    expect_error(do.call(get_speech_video, c(args, list(
      start_date = "111/02/24", end_date = "111/02/25", verbose = FALSE))),
      "Split the query before/at 111/02/25", fixed = TRUE)
  }
  expect_length(calls$json, 0L)
  expect_length(calls$csv, 0L)
})

test_that("speech-video invalid dates and filters fail before network access", {
  calls <- local_meeting_api()
  local_mocked_bindings(check_internet = function(...) stop("Unexpected network check"),
                         .package = "legisTaiwan")
  for (date in list(1131001, NA_character_, character(), c("113/10/01", "113/10/02"),
                    "", "2024-10-01", "113/02/30", "111/02/29")) {
    expect_error(get_speech_video(start_date = date, end_date = "113/10/02", verbose = FALSE),
                 "start_date must be a valid ROC date")
  }
  expect_error(get_speech_video(start_date = "113/10/01", end_date = "113/02/30", verbose = FALSE),
               "end_date must be a valid ROC date")
  expect_error(get_speech_video(start_date = "113/10/02", end_date = "113/10/01", verbose = FALSE),
               "start_date must not be later than end_date")
  for (value in list("11", c(10, 11), NA_real_, Inf, 0, 1.5)) {
    expect_error(get_speech_video(term = value, start_date = "113/10/01",
                                  end_date = "113/10/01", verbose = FALSE), "term must be")
    expect_error(get_speech_video(session_period = value, start_date = "113/10/01",
                                  end_date = "113/10/01", verbose = FALSE), "session_period must be")
  }
  expect_error(get_speech_video(session_period = 9, start_date = "113/10/01",
                                end_date = "113/10/01", verbose = FALSE),
               "session_period must be between 1 and 8")
  expect_length(calls$json, 0L)
  expect_length(calls$csv, 0L)
})
