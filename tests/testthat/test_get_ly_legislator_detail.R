test_that("legislator detail uses v2 and normalizes the detail envelope", {
  calls <- local_ly_api_fixture("detail")
  result <- get_ly_legislator_detail(9, "\u738b\u91d1\u5e73", show_progress = FALSE)
  expect_equal(calls$requests[[1]]$url,
               paste0("https://ly.govapi.tw/v2/legislator/9/",
                      utils::URLencode("\u738b\u91d1\u5e73", reserved = TRUE)))
  expect_equal(result$term, 9L)
  expect_equal(result$name, "\u738b\u91d1\u5e73")
  expect_equal(result$party, "\u4e2d\u570b\u570b\u6c11\u9ee8")
  expect_equal(result$bioId, 22L)
  expect_length(result$committee, 8L)
  expect_length(result$experience, 3L)
})

test_that("legislator detail validates scalar inputs before HTTP", {
  testthat::local_mocked_bindings(GET = function(...) stop("Unexpected HTTP"), .package = "httr")
  expect_error(get_ly_legislator_detail(name = "\u738b\u91d1\u5e73"), "term parameter is required")
  expect_error(get_ly_legislator_detail(term = 9), "name parameter is required")
  expect_error(get_ly_legislator_detail("9", "\u738b\u91d1\u5e73"), "term must be numeric")
  expect_error(get_ly_legislator_detail(9, 123), "name must be character")
  expect_error(get_ly_legislator_detail(c(9, 10), "\u738b\u91d1\u5e73"), "positive integer")
  expect_error(get_ly_legislator_detail(NA_real_, "\u738b\u91d1\u5e73"), "positive integer")
  expect_error(get_ly_legislator_detail(9, ""), "non-empty string")
})

test_that("legislator detail surfaces HTTP and JSON error responses", {
  local_ly_api_fixture("detail", status = 404L)
  expect_error(get_ly_legislator_detail(999, "nobody", FALSE), "status code: 404")
})

test_that("legislator detail does not treat API errors as valid details", {
  local_ly_api_fixture("detail", transform = function(data, query) {
    list(error = TRUE, message = "No legislator found")
  })
  expect_error(get_ly_legislator_detail(999, "nobody", FALSE), "No legislator found")
})

test_that("legislator detail handles nullable optional fields", {
  local_ly_api_fixture("detail", transform = function(data, query) {
    data$data["\u7167\u7247\u4f4d\u5740"] <- list(NULL)
    data$data["\u7d93\u6b77"] <- list(NULL)
    data
  })
  result <- get_ly_legislator_detail(9, "\u738b\u91d1\u5e73", FALSE)
  expect_identical(result$picUrl, NA_character_)
  expect_identical(result$experience, character())
})

test_that("legislator detail rejects a missing detail envelope through the public API", {
  local_ly_api_fixture("detail", transform = function(data, query) {
    data$data <- NULL
    data
  })
  expect_error(get_ly_legislator_detail(9, "A", FALSE), "Invalid API legislator response", fixed = TRUE)
})

test_that("legislator detail handles absent optional fields separately from explicit nulls", {
  local_ly_api_fixture("detail", transform = function(data, query) {
    data$data[["\u7167\u7247\u4f4d\u5740"]] <- NULL
    data$data[["\u7d93\u6b77"]] <- NULL
    data
  })
  result <- get_ly_legislator_detail(9, "A", FALSE)
  expect_identical(result$picUrl, NA_character_)
  expect_identical(result$experience, character())
})

for (invalid in c("null envelope", "empty envelope", "primitive envelope", "missing name", "null name",
                  "blank name", "missing term", "null term")) {
  local({
    invalid_kind <- invalid
    test_that(paste("legislator detail rejects", invalid_kind, "through the public API"), {
      local_ly_api_fixture("detail", transform = function(data, query) {
        if (invalid_kind == "null envelope") {
          data["data"] <- list(NULL)
        } else if (invalid_kind == "empty envelope") {
          data$data <- list()
        } else if (invalid_kind == "primitive envelope") {
          data$data <- "not a detail record"
        } else if (invalid_kind == "missing name") {
          data$data[["\u59d4\u54e1\u59d3\u540d"]] <- NULL
        } else if (invalid_kind == "null name") {
          data$data["\u59d4\u54e1\u59d3\u540d"] <- list(NULL)
        } else if (invalid_kind == "blank name") {
          data$data[["\u59d4\u54e1\u59d3\u540d"]] <- " "
        } else if (invalid_kind == "missing term") {
          data$data[["\u5c46"]] <- NULL
        } else {
          data$data["\u5c46"] <- list(NULL)
        }
        data
      })
      expect_error(get_ly_legislator_detail(9, "A", FALSE),
                   "Invalid API legislator response", fixed = TRUE)
    })
  })
}
