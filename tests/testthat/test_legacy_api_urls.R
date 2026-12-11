test_that("legacy API clients use the v1 routes", {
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
