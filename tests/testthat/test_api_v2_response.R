for (case in list(
  list(label = "legislators", fixture = "legislators", key = "legislators", id = "\u59d4\u54e1\u59d3\u540d",
       call = function(page = 1, limit = 20) get_ly_legislators_by_term(9, page, limit, show_progress = FALSE)),
  list(label = "proposed bills", fixture = "bills", key = "bills", id = "\u8b70\u6848\u7de8\u865f",
       call = function(page = 1, limit = 20) get_ly_legislator_bills(9, "\u738b\u91d1\u5e73", page, limit, show_progress = FALSE)),
  list(label = "cosigned bills", fixture = "cosign", key = "bills", id = "\u8b70\u6848\u7de8\u865f",
       call = function(page = 1, limit = 20) get_ly_legislator_cosign_bills(9, "\u738b\u91d1\u5e73", page, limit, show_progress = FALSE)),
  list(label = "interpellations", fixture = "interpellations", key = "interpellations", id = "\u8cea\u8a62\u7de8\u865f",
       call = function(page = 1, limit = 20) get_ly_interpellations(page, limit, show_progress = FALSE)),
  list(label = "IVOD", fixture = "ivods", key = "ivods", id = "IVOD_ID",
       call = function(page = 1, limit = 20) get_ly_ivod(page, limit, show_progress = FALSE))
)) {
  local({
    current <- case
    test_that(paste(current$label, "rejects missing collection keys through the public API"), {
      local_ly_api_fixture(current$fixture, transform = function(data, query) {
        data[[current$key]] <- NULL
        data
      })
      expect_error(current$call(), "Invalid API response: expected")
    })

    for (kind in c("null", "scalar", "object", "primitive array")) {
      local({
        invalid_kind <- kind
        test_that(paste(current$label, "rejects", invalid_kind, "collections through the public API"), {
          local_ly_api_fixture(current$fixture, transform = function(data, query) {
            value <- switch(invalid_kind,
              null = NULL,
              scalar = "not an array",
              object = list(unexpected = list(id = "not an array record")),
              "primitive array" = list("invalid record")
            )
            data[current$key] <- list(value)
            data
          })
          expect_error(current$call(), "Invalid API response: expected")
        })
      })
    }

    test_that(paste(current$label, "rejects records missing their identifier through the public API"), {
      local_ly_api_fixture(current$fixture, transform = function(data, query) {
        data[[current$key]][[1]][[current$id]] <- NULL
        data
      })
      expect_error(current$call(), paste0("missing ", current$id, " identifier"), fixed = TRUE)
    })

    test_that(paste(current$label, "uses server pagination instead of fabricating it from the request"), {
      calls <- local_ly_api_fixture(current$fixture, transform = function(data, query) {
        # Deliberately independent values distinguish response parsing from request echoing.
        data$total <- 21L
        data$total_page <- 5L
        data$page <- 2L
        data$limit <- 5L
        data
      })
      result <- current$call(page = 3, limit = 7)
      expect_equal(calls$requests[[1]]$query$page, 3)
      expect_equal(calls$requests[[1]]$query$limit, 7)
      expect_equal(
        result$metadata[c("total", "total_page", "current_page", "per_page")],
        list(total = 21L, total_page = 5L, current_page = 2L, per_page = 5L)
      )
      expect_equal(length(calls$requests), 1L)
    })
  })
}

test_that("API pagination metadata is required", {
  local_ly_api_fixture("ivods", transform = function(data, query) {
    data$total <- NULL
    data
  })
  expect_error(get_ly_ivod(show_progress = FALSE), "Invalid API pagination metadata")
})

test_that("HTTP failures propagate without being mistaken for empty records", {
  calls <- local_ly_api_fixture("ivods", status = 429L)
  expect_error(get_ly_ivod(show_progress = FALSE), "status code: 429")
  expect_length(calls$requests, 1L)
})

test_that("JSON error responses propagate their API message through a public list function", {
  local_ly_api_fixture("ivods", transform = function(data, query) {
    list(error = TRUE, message = "Fixture maintenance error")
  })
  expect_error(get_ly_ivod(show_progress = FALSE), "Fixture maintenance error", fixed = TRUE)
})

test_that("malformed JSON is rejected after the HTTP response is received", {
  calls <- local_ly_api_fixture("ivods", body = "{not valid JSON")
  expect_error(get_ly_ivod(show_progress = FALSE), "lexical error", fixed = TRUE)
  expect_length(calls$requests, 1L)
  expect_identical(calls$requests[[1]]$url, "https://ly.govapi.tw/v2/ivods")
})

test_that("API pagination metadata rejects malformed numeric fields", {
  local_ly_api_fixture("ivods", transform = function(data, query) {
    data$limit <- "one"
    data
  })
  expect_error(get_ly_ivod(show_progress = FALSE), "Invalid API pagination metadata")
})
