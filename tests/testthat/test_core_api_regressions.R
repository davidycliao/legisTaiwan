test_that("v2 page size parameters are sent as limit", {
  queries <- list()
  response <- structure(list(status_code = 200L), class = "response")
  payload <- jsonlite::toJSON(list(
    total = 0L, total_page = 0L, page = 2L, limit = 7L,
    bills = list(), committees = list(), meets = list()
  ), auto_unbox = TRUE)
  local_mocked_bindings(
    GET = function(url, query, ...) {
      queries[[length(queries) + 1L]] <<- query
      response
    },
    content = function(...) payload,
    .package = "httr"
  )

  results <- list(
    get_ly_bills(page = 2, per_page = 7, show_progress = FALSE),
    get_ly_committees_type(page = 2, per_page = 7, show_progress = FALSE),
    get_ly_committee_meets(15, page = 2, per_page = 7, show_progress = FALSE)
  )
  for (i in seq_along(results)) {
    expect_equal(queries[[i]]$limit, 7)
    expect_false("per_page" %in% names(queries[[i]]))
    expect_equal(results[[i]]$metadata$current_page, 2)
    expect_equal(results[[i]]$metadata$per_page, 7)
  }
})

test_that("committee meetings retain rows with missing nested fields", {
  response <- structure(list(status_code = 200L), class = "response")
  payload <- jsonlite::toJSON(list(
    total = 3L, total_page = 1L, page = 1L, limit = 20L,
    meets = list(
      list(name = "Nullable venue", "\u6703\u8b70\u8cc7\u6599" = list(list(
        "\u6703\u8b70\u5730\u9ede" = NULL,
        "\u59d4\u54e1\u6703\u53ec\u96c6\u59d4\u54e1" = NULL
      ))),
      list(name = "Available venue", "\u6703\u8b70\u8cc7\u6599" = list(list(
        "\u6703\u8b70\u5730\u9ede" = "Room 1",
        "\u59d4\u54e1\u6703\u53ec\u96c6\u59d4\u54e1" = c("A", "B")
      ))),
      list(name = "No meeting data", "\u6703\u8b70\u8cc7\u6599" = list(NULL))
    )
  ), auto_unbox = TRUE, null = "null")
  local_mocked_bindings(
    GET = function(...) response,
    content = function(...) payload,
    .package = "httr"
  )

  result <- get_ly_committee_meets(15, show_progress = FALSE)
  expect_equal(nrow(result$meetings), 3L)
  expect_equal(result$meetings[["\u5730\u9ede"]], c(NA_character_, "Room 1", NA_character_))
  expect_equal(result$meetings[["\u53ec\u59d4"]], c(NA_character_, "A, B", NA_character_))
})

test_that("legacy bill session filtering applies across unspecified terms", {
  urls <- character()
  local_mocked_bindings(check_internet = function(...) invisible(TRUE), .package = "legisTaiwan")
  local_mocked_bindings(
    fromJSON = function(txt, ...) {
      urls <<- c(urls, txt)
      list(dataList = data.frame(billName = "Example bill", billOrg = "A"))
    },
    .package = "jsonlite"
  )

  expect_message(
    filtered <- get_bills_2(term = NULL, session_period = 3, verbose = FALSE),
    "term is not defined"
  )
  expect_message(
    all_terms <- get_bills_2(term = NULL, verbose = FALSE),
    "term is not defined"
  )
  specified <- get_bills_2(term = 10, session_period = 3, verbose = FALSE)
  expect_equal(httr::parse_url(filtered$url)$query$sessionPeriod, "03")
  expect_equal(httr::parse_url(all_terms$url)$query$sessionPeriod, "")
  expect_equal(httr::parse_url(specified$url)$query$sessionPeriod, "03")
  expect_equal(httr::parse_url(specified$url)$query$term, "10")
  expect_equal(length(urls), 3L)
})

test_that("session information uses table cells and sorts regular and special sessions", {
  html <- paste0(
    "<html><body><table>",
    "<tr class='tt_titlebar2'><th>\u5c46\u671f\u6703\u671f</th><th>\u6703\u8b70\u8d77\u8fc4\u65e5</th></tr>",
    "<tr class='tt_listrow_odd'><td>\u7b2c7\u5c46\u7b2c2\u6703\u671f\u7b2c2\u6b21\u81e8\u6642\u6703</td><td>97/12/20 ~ 97/12/21</td></tr>",
    "<tr class='tt_listrow_even'><td>\u7b2c7\u5c46\u7b2c2\u6703\u671f</td><td>97/09/01 ~ 97/12/01</td></tr>",
    "<tr class='tt_listrow_odd'><td>\u7b2c7\u5c46\u7b2c1\u6703\u671f</td><td>97/02/01 ~ 97/05/31</td></tr>",
    "<tr class='tt_listrow_even'><td>\u7b2c7\u5c46\u7b2c2\u6703\u671f\u7b2c1\u6b21\u81e8\u6642\u6703</td><td>97/12/10 ~ 97/12/11<script>unwanted()</script></td></tr>",
    "</table></body></html>"
  )
  requested_url <- NULL
  local_mocked_bindings(
    curl_fetch_memory = function(url, handle) {
      requested_url <<- url
      list(status_code = 200L, content = charToRaw(enc2utf8(html)))
    },
    .package = "curl"
  )

  expect_message(result <- review_session_info(7), "Downloading data")
  expect_s3_class(result, "tbl_df")
  expect_equal(result[["\u5c46\u671f\u6703\u671f"]], c(
    "\u7b2c7\u5c46\u7b2c1\u6703\u671f",
    "\u7b2c7\u5c46\u7b2c2\u6703\u671f",
    "\u7b2c7\u5c46\u7b2c2\u6703\u671f\u7b2c1\u6b21\u81e8\u6642\u6703",
    "\u7b2c7\u5c46\u7b2c2\u6703\u671f\u7b2c2\u6b21\u81e8\u6642\u6703"
  ))
  expect_equal(result[["\u6703\u8b70\u8d77\u8fc4\u65e5"]][3L], "97/12/10~97/12/11")
  expect_match(requested_url, "expire=07", fixed = TRUE)
})

test_that("session information validates inputs and HTTP response", {
  expect_error(review_session_info(), "Term parameter is required", fixed = TRUE)
  expect_error(review_session_info(NULL), "Term cannot be NULL", fixed = TRUE)
  for (term in list(12, NA_real_, c(7, 8), "7")) {
    expect_error(review_session_info(term), "between 1 and 11", fixed = TRUE)
  }
  local_mocked_bindings(
    curl_fetch_memory = function(...) list(status_code = 503L, content = raw()),
    .package = "curl"
  )
  expect_error(review_session_info(7), "Failed to download the HTML content", fixed = TRUE)
})
