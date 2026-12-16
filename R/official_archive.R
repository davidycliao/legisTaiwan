.ly_archive_error <- function(message) {
  stop(structure(list(message = message, call = NULL),
                 class = c("legisTaiwan_archive_error", "error", "condition")))
}

.ly_official_archive <- function(dataset, term, session, required) {
  valid_number <- function(value) {
    is.numeric(value) && !is.complex(value) && length(value) == 1L &&
      !is.na(value) && is.finite(value) && value > 0 && value == floor(value)
  }
  if (!valid_number(dataset) || !valid_number(term) ||
      !valid_number(session) || session > 8) {
    .ly_archive_error("Official archives require a single positive dataset, term and session (1-8).")
  }
  if (!is.character(required) || anyNA(required) || any(!nzchar(required))) {
    .ly_archive_error("Official archive required columns must be non-empty names.")
  }
  required <- unique(c("term", "sessionPeriod", required))
  fetch <- function(url) {
    response <- tryCatch(httr::GET(url, httr::timeout(30)), error = function(error) {
      .ly_archive_error(paste0("Official archive request failed: ", conditionMessage(error)))
    })
    if (httr::status_code(response) != 200L) {
      .ly_archive_error(paste0("Official archive request failed with status code: ",
                               httr::status_code(response)))
    }
    tryCatch(httr::content(response, as = "raw"), error = function(error) {
      .ly_archive_error(paste0("Cannot read official archive response: ", conditionMessage(error)))
    })
  }

  index_url <- paste0("https://data.ly.gov.tw/usagelist.action?id=", dataset)
  index <- tryCatch(xml2::read_html(fetch(index_url),
                                  options = c("RECOVER", "NOERROR", "NOWARNING", "NONET")),
                    error = function(error) {
    if (inherits(error, "legisTaiwan_archive_error")) stop(error)
    .ly_archive_error(paste0("Cannot parse official archive index: ", conditionMessage(error)))
  })
  hrefs <- xml2::xml_attr(xml2::xml_find_all(index, "//a[@href]"), "href")
  hrefs <- unique(xml2::url_absolute(hrefs[!is.na(hrefs)], index_url))
  matches <- list()
  for (href in hrefs) {
    parsed <- tryCatch(httr::parse_url(href), error = function(error) NULL)
    if (is.null(parsed) || is.null(parsed$query$fname)) next
    filename <- parsed$query$fname
    if (length(filename) != 1L || !is.character(filename)) next
    parts <- regmatches(filename, regexec("^([0-9]+)_([0-9]+)CSV-([0-9]+)[.]csv$",
                                         filename, ignore.case = TRUE))[[1L]]
    if (length(parts) != 4L || nchar(parts[[3L]]) < 3L) next
    selector <- parts[[3L]]
    selected_term <- as.numeric(substr(selector, 1L, nchar(selector) - 2L))
    selected_session <- as.numeric(substr(selector, nchar(selector) - 1L, nchar(selector)))
    if (as.numeric(parts[[2L]]) != dataset || selected_term != term ||
        selected_session != session) next
    if (!identical(parsed$scheme, "https") ||
        !identical(tolower(parsed$hostname), "data.ly.gov.tw") ||
        !identical(sub("^/", "", parsed$path), "odw/usageFile.action") ||
        !identical(as.character(parsed$query$id), as.character(dataset)) ||
        !identical(toupper(parsed$query$type), "CSV")) {
      .ly_archive_error("Matching archive link is not an official HTTPS CSV download.")
    }
    matches[[filename]] <- list(url = href, part = as.numeric(parts[[4L]]))
  }
  if (length(matches) == 0L) return(NULL)
  if (length(matches) != 1L || matches[[1L]]$part != 1L) {
    .ly_archive_error("Official archive is multipart or ambiguous; refusing a partial result.")
  }
  archive_url <- matches[[1L]]$url
  bytes <- fetch(archive_url)
  if (length(bytes) == 0L) .ly_archive_error("Official archive CSV is empty or unavailable.")
  warnings <- character()
  data <- tryCatch(withCallingHandlers(
    readr::read_csv(I(rawToChar(bytes)),
      col_types = readr::cols(.default = readr::col_character()),
      name_repair = "minimal", trim_ws = FALSE, show_col_types = FALSE, progress = FALSE),
    warning = function(warning) {
      warnings <<- c(warnings, conditionMessage(warning))
      invokeRestart("muffleWarning")
    }), error = function(error) {
      .ly_archive_error(paste0("Cannot parse official archive CSV: ", conditionMessage(error)))
    })
  if (length(warnings) > 0L || nrow(readr::problems(data)) > 0L) {
    .ly_archive_error("Official archive CSV has parsing problems.")
  }
  columns <- names(data)
  unnamed <- which(is.na(columns) | !nzchar(trimws(columns)))
  if (length(unnamed) > 0L) {
    if (!identical(unnamed, seq.int(min(unnamed), ncol(data)))) {
      .ly_archive_error("Official archive CSV has an unnamed non-trailing column.")
    }
    blank <- vapply(data[unnamed], function(values) {
      all(is.na(values) | !nzchar(trimws(values)))
    }, logical(1))
    if (!all(blank)) .ly_archive_error("Official archive CSV has data in an unnamed column.")
    data <- data[, setdiff(seq_along(data), unnamed), drop = FALSE]
  }
  if (anyDuplicated(names(data))) .ly_archive_error("Official archive CSV has duplicate column names.")
  if (!all(required %in% names(data))) {
    .ly_archive_error(paste0("Official archive CSV is missing required columns: ",
                             paste(setdiff(required, names(data)), collapse = ", ")))
  }
  if (nrow(data) == 0L) return(NULL)
  matches_scope <- function(values, expected) {
    values <- trimws(values)
    all(!is.na(values) & grepl("^[0-9]+$", values)) &&
      all(as.numeric(values) == expected)
  }
  if (!matches_scope(data$term, term) || !matches_scope(data$sessionPeriod, session)) {
    .ly_archive_error("Official archive CSV contains records outside the requested term/session.")
  }
  list(data = tibble::as_tibble(data), url = archive_url)
}
