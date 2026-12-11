test_that("legacy clients use versioned routes", {
  skip_if_not(
    "local_mocked_bindings" %in% getNamespaceExports("testthat"),
    "testthat 3.1.7 or later is required for mocking"
  )

  url <- NULL
  query <- NULL
  testthat::local_mocked_bindings(
    GET = function(request_url, ..., query = NULL) {
      url <<- request_url
      query <<- query
      structure(list(status_code = 503L), class = "response")
    },
    .package = "httr"
  )

  requests <- list(
    list(function() get_ly_ivod(term = 9, session_period = 1, show_progress = FALSE),
         "ivod", list(page = 1, limit = 20, term = 9, sessionPeriod = 1)),
    list(function() get_ly_legislators_by_term(9, show_progress = FALSE),
         "legislator/9", list(page = 1, limit = 20)),
    list(function() get_ly_legislator_detail(9, "王金平", show_progress = FALSE),
         "legislator/9/王金平", NULL),
    list(function() get_ly_legislator_bills(9, "王金平", show_progress = FALSE),
         "legislator/9/王金平/propose_bill", list(page = 1, limit = 20)),
    list(function() get_ly_legislator_cosign_bills(9, "王金平", show_progress = FALSE),
         "legislator/9/王金平/cosign_bill", list(page = 1, limit = 20)),
    list(function() get_ly_interpellations(term = 9, show_progress = FALSE),
         "interpellation", list(page = 1, limit = 20, term = 9))
  )

  for (request in requests) {
    expect_error(request[[1]](), "API request failed with status code: 503")
    expect_identical(url, paste0("https://ly.govapi.tw/v1/", request[[2]]))
    expect_equal(query, request[[3]])
  }
})

test_that("versioned IVOD requests preserve empty results and metadata", {
  skip_if_not(
    "local_mocked_bindings" %in% getNamespaceExports("testthat"),
    "testthat 3.1.7 or later is required for mocking"
  )

  testthat::local_mocked_bindings(
    GET = function(...) structure(list(
      status_code = 200L,
      content = charToRaw('{"total":{"value":0},"total_page":0,"page":2,"limit":5,"ivods":[]}'),
      headers = list(`Content-Type` = "application/json")
    ), class = "response"),
    .package = "httr"
  )

  result <- get_ly_ivod(page = 2, limit = 5, term = 9, show_progress = FALSE)
  expect_equal(nrow(result$ivods), 0)
  expect_equal(result$metadata$total, 0)
  expect_equal(result$metadata$current_page, 2)
  expect_equal(result$metadata$filters_used, list(page = 2, limit = 5, term = 9))
})

test_that("outage checks do not hide client errors", {
  skip_if_not(
    "local_mocked_bindings" %in% getNamespaceExports("testthat"),
    "testthat 3.1.7 or later is required for mocking"
  )

  status <- 200L
  testthat::local_mocked_bindings(
    GET = function(...) {
      if (is.na(status)) stop("connection failed")
      structure(list(status_code = status), class = "response")
    },
    .package = "httr"
  )

  expect_null(skip_if_legacy_api_unavailable("test-200"))
  status <- 404L
  expect_null(skip_if_legacy_api_unavailable("test-404"))
  status <- 503L
  expect_condition(skip_if_legacy_api_unavailable("test-503"), class = "skip")
  status <- NA_integer_
  expect_condition(skip_if_legacy_api_unavailable("test-offline"), class = "skip")
})
