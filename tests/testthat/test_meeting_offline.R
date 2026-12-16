test_that("spoken meetings preserve records and Gregorian dates", {
  payload <- data.frame(
    smeeting_date = c("109/01/01", "109/01/02"),
    meeting_name = c("Education hearing", "Plenary"),
    meeting_type = c("committee", "plenary"),
    speechers = c("A", "B"), stringsAsFactors = FALSE
  )
  calls <- local_meeting_api(payload)
  output <- capture.output(result <- get_meetings(
    1090101, 1090102, meeting_unit = "Education", verbose = TRUE
  ))
  expect_s3_class(result$data, "tbl_df")
  expect_equal(result$data$meeting_name, payload$meeting_name)
  expect_equal(result$data$date_ad, as.Date(c("2020-01-01", "2020-01-02")))
  expect_equal(result$retrieved_number, 2L)
  expect_equal(result$meeting_unit, "Education")
  expect_equal(result$start_date_ad, as.Date("2020-01-01"))
  expect_equal(result$end_date_ad, as.Date("2020-01-02"))
  expect_identical(result$variable_names, names(result$data))
  query <- httr::parse_url(calls$json[1])$query
  expect_equal(query$from, "1090101")
  expect_equal(query$to, "1090102")
  expect_equal(query$meeting_unit, "Education")
  expect_equal(query$mode, "json")
  expect_true(any(grepl("Meeting Type Distribution", output, fixed = TRUE)))
})

test_that("spoken meeting queries can omit the meeting unit", {
  calls <- local_meeting_api(data.frame(smeeting_date = "109/01/01"))
  result <- get_meetings(1090101, 1090101, verbose = FALSE)
  expect_null(result$meeting_unit)
  expect_equal(result$retrieved_number, 1L)
  expect_equal(httr::parse_url(calls$json[1])$query$meeting_unit, "")
})

test_that("spoken meetings reject reversed dates before downloading", {
  calls <- local_meeting_api(data.frame(smeeting_date = "109/01/01"))
  expect_error(get_meetings(1090102, 1090101, verbose = FALSE),
               "should not be later than")
  expect_length(calls$json, 0L)
})

test_that("spoken meetings require both dates before downloading", {
  calls <- local_meeting_api(data.frame(smeeting_date = "109/01/01"))
  local_mocked_bindings(check_internet = function(...) stop("Unexpected internet check"),
                         .package = "legisTaiwan")
  expect_error(get_meetings(verbose = FALSE), "Both start_date and end_date")
  expect_error(get_meetings(start_date = 1090101, verbose = FALSE),
               "Both start_date and end_date")
  expect_error(get_meetings(end_date = 1090102, verbose = FALSE),
               "Both start_date and end_date")
  expect_length(calls$json, 0L)
})

test_that("spoken meetings surface empty responses and download errors", {
  local_meeting_api(data.frame())
  expect_error(invisible(capture.output(
    get_meetings(1090101, 1090102, verbose = TRUE)
  )), "Query returned no data")
})

test_that("spoken meetings report the original download failure", {
  local_meeting_api(error = "meeting download failed")
  expect_error(get_meetings(1090101, 1090102, verbose = FALSE),
               "meeting download failed")
})

test_that("caucus meetings preserve date parameters and response columns", {
  payload <- data.frame(meetingName = c("First negotiation", "Second negotiation"),
                        meetingDate = c("109/01/01", "109/01/02"))
  calls <- local_meeting_api(list(dataList = payload))
  output <- capture.output(result <- get_caucus_meetings(
    "109/01/01", "109/01/02", verbose = TRUE
  ))
  expect_equal(result$data$meetingName, payload$meetingName)
  expect_equal(result$retrieved_number, 2L)
  expect_identical(result$variable_names, names(payload))
  expect_equal(result$start_date_ad, as.Date("2020-01-01"))
  expect_equal(result$end_date_ad, as.Date("2020-01-02"))
  query <- httr::parse_url(calls$json[1])$query
  expect_equal(query$meetingDateS, "109/01/01")
  expect_equal(query$meetingDateE, "109/01/02")
  expect_equal(query$fileType, "json")
  expect_true(any(grepl("Total Meetings", output, fixed = TRUE)))
})

test_that("caucus meetings validate dates and surface unavailable queries", {
  calls <- local_meeting_api(list(dataList = data.frame()))
  expect_error(get_caucus_meetings("2020-01-01", "109/01/02", FALSE),
               "Invalid date format")
  expect_error(get_caucus_meetings("109/01/01", "2020-01-02", FALSE),
               "Invalid date format")
  expect_length(calls$json, 0L)
  expect_error(invisible(capture.output(
    get_caucus_meetings("109/01/01", "109/01/02", TRUE)
  )), "The query is unavailable")
})

test_that("caucus meetings remove unrelated dates observed in the live API", {
  payload <- data.frame(
    term = c("08", "08", "09", "09"),
    sessionPeriod = c("05", "05", "04", "04"),
    meetingDate = c("10105311011218", "10201081020517", "1061030", "1061031"),
    meetingName = c("Old negotiation 1", "Old negotiation 2", "Negotiation 1", "Negotiation 2")
  )
  local_meeting_api(list(dataList = payload))
  result <- get_caucus_meetings("106/10/20", "106/10/31", verbose = FALSE)
  expect_equal(as.data.frame(result$data), payload[3:4, ], ignore_attr = TRUE)
  expect_identical(result$variable_names, names(payload))
  expect_equal(result$retrieved_number, 2L)
})

test_that("caucus meetings retain composite records when any date matches the inclusive range", {
  payload <- data.frame(
    meetingDate = c("10610191061020", "10610311061101", "10610191061101",
                    "10610201061031", NA_character_, ""),
    meetingName = paste("Record", seq_len(6L))
  )
  local_meeting_api(list(dataList = payload))
  result <- get_caucus_meetings("106/10/20", "106/10/31", verbose = FALSE)
  expect_equal(result$data$meetingDate, payload$meetingDate[c(1L, 2L, 4L)])
  expect_equal(result$data$meetingName, payload$meetingName[c(1L, 2L, 4L)])
  expect_equal(result$retrieved_number, 3L)
})

test_that("caucus meetings report when every upstream record lies outside the range", {
  local_meeting_api(list(dataList = data.frame(meetingDate = c("1061019", "1061101"))))
  expect_error(get_caucus_meetings("106/10/20", "106/10/31", verbose = FALSE),
               "The query is unavailable")
})

test_that("caucus meetings reject malformed and impossible response dates", {
  for (value in c("10610301", "106/02/30", "10602301061031")) {
    local_meeting_api(list(dataList = data.frame(meetingDate = value)))
    expect_error(get_caucus_meetings("106/10/20", "106/10/31", verbose = FALSE),
                 "Cannot validate caucus meetingDate")
  }
})

test_that("caucus meetings require the date column to validate the response", {
  local_meeting_api(list(dataList = data.frame(meetingName = "Undated")))
  expect_error(get_caucus_meetings("106/10/20", "106/10/31", verbose = FALSE),
               "meetingDate is missing")
})

test_that("speech videos support JSON and preserve numeric filters", {
  payload <- data.frame(legislatorName = c("A", "B"), videoUrl = c("video-a", "video-b"))
  calls <- local_meeting_api(list(dataList = payload))
  output <- capture.output(result <- get_speech_video(
    term = 10, session_period = 4, start_date = "110/10/01",
    end_date = "110/10/02", verbose = TRUE
  ))
  expect_equal(result$data$videoUrl, payload$videoUrl)
  expect_equal(result$retrieved_number, 2L)
  expect_identical(result$term, "10")
  expect_identical(result$session_period, "04")
  expect_identical(result$format, "json")
  query <- httr::parse_url(calls$json[1])$query
  expect_equal(query$term, "10")
  expect_equal(query$sessionPeriod, "04")
  expect_equal(query$meetingDateS, "110/10/01")
  expect_equal(query$meetingDateE, "110/10/02")
  expect_equal(query$fileType, "json")
  expect_true(any(grepl("Total Videos", output, fixed = TRUE)))
})

test_that("speech videos support CSV and optional term filters", {
  payload <- data.frame(legislatorName = "A", videoUrl = "csv-video")
  calls <- local_meeting_api(payload)
  result <- get_speech_video(start_date = "110/10/01", end_date = "110/10/02",
                             format = "csv", verbose = FALSE)
  expect_equal(result$data$videoUrl, "csv-video")
  expect_identical(result$term, "")
  expect_identical(result$session_period, "")
  expect_identical(result$format, "csv")
  expect_length(calls$json, 0L)
  query <- httr::parse_url(calls$csv[1])$query
  expect_equal(query$term, "")
  expect_equal(query$sessionPeriod, "")
  expect_equal(query$fileType, "csv")
})

test_that("speech videos validate required dates and response format", {
  calls <- local_meeting_api()
  expect_error(get_speech_video(start_date = "110/10/01", verbose = FALSE),
               "Both start_date and end_date")
  expect_error(get_speech_video(end_date = "110/10/02", verbose = FALSE),
               "Both start_date and end_date")
  expect_error(get_speech_video(format = "xml", verbose = FALSE), "arg.*one of")
  expect_length(calls$json, 0L)
  expect_length(calls$csv, 0L)
})

test_that("speech videos return NULL for empty JSON responses", {
  local_meeting_api(list(dataList = data.frame()))
  output <- capture.output(result <- get_speech_video(
    start_date = "110/10/01", end_date = "110/10/02", verbose = TRUE
  ))
  expect_null(result)
  expect_true(any(grepl("No records found", output, fixed = TRUE)))
})

test_that("speech videos tolerate missing dataList and failed downloads", {
  local_meeting_api(list())
  expect_null(get_speech_video(start_date = "110/10/01", end_date = "110/10/02",
                               verbose = FALSE))
})

test_that("speech video transport failures keep the documented NULL result", {
  local_meeting_api(error = "video download failed")
  output <- capture.output(result <- get_speech_video(
    start_date = "110/10/01", end_date = "110/10/02", verbose = TRUE
  ))
  expect_null(result)
  expect_true(any(grepl("Error occurred", output, fixed = TRUE)))
})

test_that("public debates preserve term, session, and legislator records", {
  payload <- data.frame(legislatorName = c("A", "B"), subject = c("First", "Second"))
  calls <- local_meeting_api(list(dataList = payload))
  output <- capture.output(result <- get_public_debates(10, 2, verbose = TRUE))
  expect_identical(result$retrieved_term, "10")
  expect_equal(result$retrieved_number, 2L)
  expect_equal(result$data$subject, payload$subject)
  expect_identical(result$variable_names, names(payload))
  query <- httr::parse_url(calls$json[1])$query
  expect_equal(query$term, "10")
  expect_equal(query$sessionPeriod, "02")
  expect_equal(query$fileType, "json")
  expect_true(any(grepl("Unique Legislators", output, fixed = TRUE)))
})

test_that("public debates permit unspecified terms and sessions", {
  calls <- local_meeting_api(list(dataList = data.frame(subject = "Open debate")))
  expect_message(result <- get_public_debates(verbose = FALSE), "term is not defined")
  query <- httr::parse_url(calls$json[1])$query
  expect_equal(query$term, "")
  expect_equal(query$sessionPeriod, "")
  expect_equal(result$data$subject, "Open debate")
})

test_that("public debates validate term types and unavailable responses", {
  local_meeting_api(list(dataList = data.frame()))
  expect_error(get_public_debates("10", 1, verbose = FALSE), "numeric format only")
  expect_error(invisible(capture.output(get_public_debates(10, 1, verbose = TRUE))),
               "The query is unavailable")
})

test_that("committee records preserve values and display committee counts", {
  payload <- data.frame(committee = c("Education", "Education", "Finance"),
                        billNo = c("B1", "B2", "B3"))
  calls <- local_meeting_api(list(dataList = payload))
  output <- capture.output(result <- get_committee_record(10, 1, verbose = TRUE))
  expect_identical(result$retrieved_term, "10")
  expect_equal(result$retrieved_number, 3L)
  expect_equal(result$data$billNo, payload$billNo)
  expect_identical(result$variable_names, names(payload))
  query <- httr::parse_url(calls$json[1])$query
  expect_equal(query$term, "10")
  expect_equal(query$sessionPeriod, "01")
  expect_equal(query$fileType, "json")
  expect_true(any(grepl("Committee Distribution", output, fixed = TRUE)))
})

test_that("committee records support unspecified terms and sessions", {
  calls <- local_meeting_api(list(dataList = data.frame(billNo = "B1")))
  expect_message(result <- get_committee_record(term = NULL, verbose = FALSE),
                  "term is not defined")
  query <- httr::parse_url(calls$json[1])$query
  expect_equal(query$term, "")
  expect_equal(query$sessionPeriod, "")
  expect_equal(result$data$billNo, "B1")
})

test_that("committee records validate term types and unavailable responses", {
  local_mocked_bindings(GET = function(...) {
    structure(list(status_code = 200L,
      headers = list(`Content-Type` = "text/html"),
      content = charToRaw("<html><body>No matching archive</body></html>")),
      class = "response")
  }, .package = "httr")
  local_meeting_api(list(dataList = data.frame()))
  expect_error(get_committee_record("10", 1, verbose = FALSE), "numeric format only")
  expect_error(invisible(capture.output(get_committee_record(10, 1, verbose = TRUE))),
               "The query is unavailable")
})

test_that("legacy meeting term vectors clearly report the API limitation", {
  payload <- data.frame(billNo = "B1", subject = "Example agenda")
  calls <- local_meeting_api(list(dataList = payload))
  capture.output(expect_message(
    debates <- get_public_debates(c(10, 11), 1, verbose = TRUE),
    "multiple terms"
  ))
  capture.output(expect_message(
    committee <- get_committee_record(c(10, 11), 1, verbose = TRUE),
    "multiple terms"
  ))
  expect_equal(debates$data$subject, "Example agenda")
  expect_equal(committee$data$billNo, "B1")
  expect_equal(debates$retrieved_number, 1L)
  expect_equal(committee$retrieved_number, 1L)
  expect_length(calls$json, 2L)
})
