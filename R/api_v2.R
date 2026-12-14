# Internal helpers for the current Legislative Yuan API.
.ly_api_get <- function(path, query = list()) {
  query <- query[!vapply(query, is.null, logical(1))]
  response <- httr::GET(paste0("https://ly.govapi.tw/v2/", path),
                        query = query, httr::timeout(30))
  status <- httr::status_code(response)
  if (status != 200L) {
    stop("API request failed with status code: ", status, call. = FALSE)
  }
  data <- jsonlite::fromJSON(httr::content(response, "text", encoding = "UTF-8"),
                             simplifyVector = FALSE)
  .ly_api_check_data(data)
}

.ly_api_check_data <- function(data) {
  if (!is.list(data)) stop("Invalid API response", call. = FALSE)
  if ("error" %in% names(data) &&
      (!is.logical(data[["error"]]) || length(data[["error"]]) != 1L ||
       is.na(data[["error"]]))) {
    stop("Invalid API response: error must be a single logical value", call. = FALSE)
  }
  if (isTRUE(data[["error"]])) {
    stop("API request failed: ", data[["message"]], call. = FALSE)
  }
  data
}

.ly_api_records <- function(data, key, identifiers = list()) {
  records <- data[[key]]
  if (!(key %in% names(data)) || is.null(records) || !is.list(records) ||
      (length(records) > 0L && (!is.null(names(records)) ||
        !all(vapply(records, is.list, logical(1)))))) {
    stop("Invalid API response: expected a ", key, " array", call. = FALSE)
  }
  for (keys in identifiers) {
    missing_id <- vapply(records, function(record) {
      value <- .ly_api_field(record, keys)
      is.na(value) || !nzchar(value)
    }, logical(1))
    if (any(missing_id)) {
      stop("Invalid API response: missing ", keys[1L], " identifier", call. = FALSE)
    }
  }
  records
}

.ly_api_number <- function(x, name, optional = FALSE) {
  if (optional && is.null(x)) return(invisible(NULL))
  if (!is.numeric(x)) stop(name, " must be numeric", call. = FALSE)
  if (length(x) != 1L || is.na(x) || !is.finite(x) ||
      x < 1 || x != floor(x)) {
    stop(name, " must be a positive integer", call. = FALSE)
  }
  invisible(NULL)
}

.ly_api_string <- function(x, name, optional = FALSE) {
  if (optional && is.null(x)) return(invisible(NULL))
  if (!is.character(x)) stop(name, " must be character", call. = FALSE)
  if (length(x) != 1L || is.na(x) || !nzchar(trimws(x))) {
    stop(name, " must be a non-empty string", call. = FALSE)
  }
  invisible(NULL)
}

.ly_api_metadata <- function(data, query = NULL) {
  # Exact indexing avoids treating total_page as total through partial matching.
  total <- data[["total"]]
  if (is.list(total)) total <- total[["value"]]
  values <- list(total = total, total_page = data[["total_page"]],
                 current_page = data[["page"]], per_page = data[["limit"]])
  valid <- vapply(values, function(value) {
    is.numeric(value) && length(value) == 1L && !is.na(value) &&
      is.finite(value) && value >= 0 && value == floor(value)
  }, logical(1))
  if (!all(valid) || values$current_page < 1 || values$per_page < 1) {
    stop("Invalid API pagination metadata", call. = FALSE)
  }
  if (!is.null(query)) {
    values$filters_used <- query[!vapply(query, is.null, logical(1))]
  }
  values
}

.ly_api_field <- function(record, keys, type = "character") {
  value <- NULL
  for (key in keys) {
    if (!is.null(record[[key]]) && length(record[[key]]) > 0L) {
      value <- unlist(record[[key]], use.names = FALSE)
      break
    }
  }
  if (type == "integer") {
    if (length(value) == 0L) return(NA_integer_)
    return(as.integer(value[1L]))
  }
  if (length(value) == 0L) return(NA_character_)
  paste(as.character(value), collapse = ", ")
}

.ly_api_rows <- function(records, fields, integers = character()) {
  row <- function(record) {
    values <- lapply(names(fields), function(name) {
      if (is.function(fields[[name]])) return(fields[[name]](record))
      .ly_api_field(record, fields[[name]],
                    if (name %in% integers) "integer" else "character")
    })
    names(values) <- names(fields)
    as.data.frame(values, stringsAsFactors = FALSE, check.names = FALSE)
  }
  if (length(records) == 0L) return(row(list())[FALSE, , drop = FALSE])
  do.call(rbind, lapply(records, row))
}

.ly_api_legislator_fields <- function() {
  list(term = c("\u5c46", "term"), name = c("\u59d4\u54e1\u59d3\u540d", "name"),
       ename = c("\u59d4\u54e1\u82f1\u6587\u59d3\u540d", "ename"), sex = c("\u6027\u5225", "sex"),
       party = c("\u9ee8\u7c4d", "party"), partyGroup = c("\u9ee8\u5718", "partyGroup"),
       areaName = c("\u9078\u5340\u540d\u7a31", "areaName"), committee = c("\u59d4\u54e1\u6703", "committee"),
       onboardDate = c("\u5230\u8077\u65e5", "onboardDate"), degree = c("\u5b78\u6b77", "degree"),
       experience = c("\u7d93\u6b77", "experience"), picUrl = c("\u7167\u7247\u4f4d\u5740", "picUrl"),
       leaveFlag = c("\u662f\u5426\u96e2\u8077", "leaveFlag"), leaveDate = c("\u96e2\u8077\u65e5\u671f", "leaveDate"),
       leaveReason = c("\u96e2\u8077\u539f\u56e0", "leaveReason"), bioId = c("\u6b77\u5c46\u7acb\u6cd5\u59d4\u54e1\u7de8\u865f", "bioId"))
}

.ly_api_bill_rows <- function(records) {
  .ly_api_rows(records, list(
    billNo = c("\u8b70\u6848\u7de8\u865f", "billNo"), "\u8b70\u6848\u540d\u7a31" = "\u8b70\u6848\u540d\u7a31",
    "\u63d0\u6848\u55ae\u4f4d" = c("\u63d0\u6848\u55ae\u4f4d/\u63d0\u6848\u59d4\u54e1", "\u63d0\u6848\u55ae\u4f4d"),
    "\u8b70\u6848\u72c0\u614b" = "\u8b70\u6848\u72c0\u614b", "\u8b70\u6848\u985e\u5225" = "\u8b70\u6848\u985e\u5225", "\u63d0\u6848\u4f86\u6e90" = "\u63d0\u6848\u4f86\u6e90",
    meet_id = c("\u6703\u8b70\u4ee3\u78bc", "meet_id"), "\u6703\u671f" = "\u6703\u671f", "\u5b57\u865f" = "\u5b57\u865f",
    "\u63d0\u6848\u7de8\u865f" = "\u63d0\u6848\u7de8\u865f", "\u5c46\u671f" = c("\u5c46", "\u5c46\u671f"),
    mtime = c("\u8cc7\u6599\u6293\u53d6\u6642\u9593", "mtime")), integers = c("\u6703\u671f", "\u5c46\u671f"))
}

.ly_api_legislator_bills <- function(term, name, page, limit, role, show_progress) {
  .ly_api_number(term, "term")
  .ly_api_string(name, "name")
  .ly_api_number(page, "page")
  .ly_api_number(limit, "limit")
  query <- list(page = page, limit = limit, "\u5c46" = term)
  query[[role]] <- name
  if (show_progress) cat("Fetching legislator bills...\n")
  data <- .ly_api_get("bills", query)
  list(metadata = .ly_api_metadata(data), bills = .ly_api_bill_rows(
    .ly_api_records(data, "bills", list(c("\u8b70\u6848\u7de8\u865f", "billNo")))))
}
