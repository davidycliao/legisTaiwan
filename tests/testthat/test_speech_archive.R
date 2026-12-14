local({
  fields <- c("term", "sessionPeriod", "meetingDate", "meetingTime",
              "meetingTypeName", "meetingName", "meetingContent", "legislatorName",
              "areaName", "speechStartTime", "speechEndTime", "speechRecordUrl",
              "videoLength", "videoUrl", "selectTerm")
  archive_url <- paste0("https://data.ly.gov.tw/odw/usageFile.action?",
                        "id=148&type=CSV&fname=148_0808CSV-1.csv")
  fixture_bytes <- function() {
    path <- test_path("fixtures", "speech-148-0808.csv")
    readBin(path, "raw", n = file.info(path)$size)
  }
  local_speech_archive <- function(primary_json = '{"dataList":[]}',
                                    primary_csv = paste(fields, collapse = ","),
                                    archive_csv = fixture_bytes(),
                                    has_archive = TRUE, status = c(200L, 200L),
                                    archive_error = NULL, .env = parent.frame()) {
    calls <- new.env(parent = emptyenv())
    calls$primary <- character()
    calls$archive <- character()
    json <- jsonlite::fromJSON
    csv <- readr::read_csv
    index <- if (has_archive) {
      paste0("<html><body><a href='", gsub("&", "&amp;", archive_url, fixed = TRUE),
             "'>0808 CSV</a></body></html>")
    } else "<html><body>No matching archive</body></html>"
    local_mocked_bindings(check_internet = function(...) invisible(TRUE),
                           .package = "legisTaiwan", .env = .env)
    local_mocked_bindings(fromJSON = function(txt, ...) {
      if (is.character(txt) && length(txt) == 1L && grepl("^https://", txt)) {
        calls$primary <- c(calls$primary, txt)
        if (inherits(primary_json, "error")) stop(primary_json)
        return(json(primary_json, ...))
      }
      json(txt, ...)
    }, .package = "jsonlite", .env = .env)
    local_mocked_bindings(read_csv = function(file, ...) {
      if (is.character(file) && length(file) == 1L && !inherits(file, "AsIs") &&
          grepl("^https://", file)) {
        calls$primary <- c(calls$primary, file)
        if (inherits(primary_csv, "error")) stop(primary_csv)
        return(csv(I(primary_csv), ...))
      }
      csv(file, ...)
    }, .package = "readr", .env = .env)
    local_mocked_bindings(GET = function(url, ...) {
      calls$archive <- c(calls$archive, url)
      if (!is.null(archive_error)) stop(archive_error)
      index_request <- grepl("/usagelist[.]action[?]id=148$", url)
      position <- if (index_request) 1L else 2L
      bytes <- if (index_request) charToRaw(index) else archive_csv
      structure(list(status_code = status[[position]], url = url,
                     headers = list(`Content-Type` = "application/octet-stream"),
                     content = bytes), class = "response")
    }, .package = "httr", .env = .env)
    calls
  }

  test_that("empty historical JSON recovers and date-filters real official archive rows", {
    calls <- local_speech_archive()
    result <- get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE)
    expect_equal(result$retrieved_number, 2L)
    expect_identical(names(result$data), fields)
    expect_true(all(vapply(result$data, is.character, logical(1))))
    expect_identical(result$data$meetingDate, rep("2015-10-01", 2L))
    expect_equal(result$data$videoUrl, paste0("https://ivod.ly.gov.tw/Play/Clip/300K/",
                                           c("83742", "83792")))
    expect_identical(result$term, "08")
    expect_identical(result$session_period, "08")
    expect_identical(result$format, "json")
    expect_equal(result$url, archive_url)
    expect_equal(result$api_url, calls$primary)
    expect_match(result$api_url, "/ID148Action[.]action[?]")
    expect_equal(result$manual_info, "https://data.ly.gov.tw/getds.action?id=148")
    expect_identical(result$variable_names, fields)
    expect_equal(calls$archive, c("https://data.ly.gov.tw/usagelist.action?id=148", archive_url))
  })

  test_that("valid header-only historical CSV uses the same inclusive archive filter", {
    calls <- local_speech_archive()
    result <- get_speech_video(8, 8, "104/09/30", "104/10/01",
                               format = "csv", verbose = FALSE)
    expect_equal(result$retrieved_number, 3L)
    expect_equal(result$data$meetingDate, c("2015-09-30", "2015-10-01", "2015-10-01"))
    expect_identical(names(result$data), fields)
    expect_identical(result$format, "csv")
    expect_equal(result$url, archive_url)
    expect_equal(httr::parse_url(result$api_url)$query$fileType, "csv")
    expect_length(calls$archive, 2L)
  })

  test_that("archive retrieval does not broaden unscoped or current speech queries", {
    calls <- local_speech_archive()
    expect_null(get_speech_video(8, NULL, "104/10/01", "104/10/01", verbose = FALSE))
    expect_null(get_speech_video(NULL, 8, "104/10/01", "104/10/01", verbose = FALSE))
    expect_null(get_speech_video(11, 2, "113/10/01", "113/10/01", verbose = FALSE))
    expect_length(calls$primary, 3L)
    expect_length(calls$archive, 0L)
  })

  test_that("nonempty primary speech results do not fetch an archive", {
    calls <- local_speech_archive(primary_json = paste0(
      '{"dataList":[{"term":"8","sessionPeriod":"8",',
      '"meetingDate":"2015-10-01","videoUrl":"primary-video"}]}'))
    result <- get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE)
    expect_equal(result$data$videoUrl, "primary-video")
    expect_equal(result$url, calls$primary)
    expect_false("api_url" %in% names(result))
    expect_length(calls$archive, 0L)
  })

  test_that("missing malformed and failed JSON responses never trigger archive retrieval", {
    cases <- list("{}", '{"dataList":null}', '{"dataList":{}}',
                  '{"dataList":"invalid"}', '{"dataList":0}',
                  '{"dataList":[1,2]}', '{"dataList":{"term":"8"}}',
                  '{"dataList":[1,{"term":"8"}]}',
                  "{bad JSON", '{"error":true,"dataList":[]}',
                  '{"error":"maintenance","dataList":[]}',
                  '{"error":null,"dataList":[]}',
                  '{"error":true,"message":"upstream failure","dataList":[{"term":"8"}]}',
                  simpleError("primary transport failed"))
    for (payload in cases) {
      calls <- local_speech_archive(primary_json = payload)
      expect_null(get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE))
      expect_length(calls$archive, 0L)
    }
  })

  test_that("invalid CSV responses are not mistaken for empty valid headers", {
    for (payload in list("<html>upstream error</html>", "term,sessionPeriod",
                         simpleError("primary CSV transport failed"))) {
      calls <- local_speech_archive(primary_csv = payload)
      expect_null(get_speech_video(8, 8, "104/10/01", "104/10/01",
                                   format = "csv", verbose = FALSE))
      expect_length(calls$archive, 0L)
    }
  })

  test_that("missing archives or genuinely empty filtered archives retain NULL results", {
    calls <- local_speech_archive(has_archive = FALSE)
    expect_null(get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE))
    expect_length(calls$archive, 1L)
    calls <- local_speech_archive()
    expect_null(get_speech_video(8, 8, "104/10/03", "104/10/03", verbose = FALSE))
    expect_length(calls$archive, 2L)
    calls <- local_speech_archive(archive_csv = charToRaw(paste(fields, collapse = ",")))
    expect_null(get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE))
    expect_length(calls$archive, 2L)
  })

  test_that("archive download and schema failures surface instead of returning NULL", {
    cases <- list(
      list(status = c(500L, 200L)), list(status = c(200L, 503L)),
      list(archive_error = "archive connection failed"),
      list(archive_csv = charToRaw("term,sessionPeriod,meetingDate\n8,8,2015-10-01")),
      list(archive_csv = charToRaw(sub("8,8,2015-09-30", "9,8,2015-09-30",
                                      rawToChar(fixture_bytes()), fixed = TRUE)))
    )
    for (args in cases) {
      do.call(local_speech_archive, c(args, list(.env = environment())))
      expect_error(get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE),
                   class = "legisTaiwan_archive_error")
    }
  })

  test_that("archive dates must be valid full Gregorian dates before filtering", {
    for (date in c("2015-02-30", "2015-9-30", "2015-09-30junk", "")) {
      csv <- sub("2015-09-30", date, rawToChar(fixture_bytes()), fixed = TRUE)
      local_speech_archive(archive_csv = charToRaw(csv))
      expect_error(get_speech_video(8, 8, "104/10/01", "104/10/01", verbose = FALSE),
                   "invalid meetingDate", class = "legisTaiwan_archive_error")
    }
  })
})
