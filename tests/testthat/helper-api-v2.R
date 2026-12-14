# Replay genuine one-record v2 responses; no test depends on a live API.
local_ly_api_fixture <- function(name, transform = function(data, query) data,
                                 status = 200L, body = NULL, .env = parent.frame()) {
  payload <- jsonlite::fromJSON(testthat::test_path("fixtures", "api-v2",
                                                   paste0(name, ".json")),
                                simplifyVector = FALSE)
  calls <- new.env(parent = emptyenv())
  calls$requests <- list()
  testthat::local_mocked_bindings(
    GET = function(url, query = list(), ...) {
      calls$requests[[length(calls$requests) + 1L]] <- list(url = url, query = query)
      data <- transform(payload, query)
      content <- if (is.null(body)) {
        charToRaw(jsonlite::toJSON(data, auto_unbox = TRUE, null = "null"))
      } else if (is.raw(body)) {
        body
      } else {
        charToRaw(enc2utf8(body))
      }
      structure(list(status_code = status, url = url,
                      headers = list(`Content-Type` = "application/json"),
                      content = content),
                class = "response")
    }, .package = "httr", .env = .env)
  calls
}
