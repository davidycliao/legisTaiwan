skip_if_legacy_api_unavailable <- local({
  statuses <- new.env(parent = emptyenv())

  function(path) {
    if (!exists(path, envir = statuses, inherits = FALSE)) {
      status <- tryCatch(
        httr::status_code(httr::GET(
          paste0("https://ly.govapi.tw/v1/", path),
          query = list(limit = 1),
          httr::timeout(10)
        )),
        error = function(e) NA_integer_
      )
      assign(path, status, envir = statuses)
    }

    status <- get(path, envir = statuses, inherits = FALSE)
    if (is.na(status) || status >= 500) {
      skip("Legacy API is unavailable")
    }
  }
})
