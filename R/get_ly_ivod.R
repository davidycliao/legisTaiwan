#' Get Legislative Yuan IVOD Records
#'
#' @title Fetch Legislative Yuan IVOD (Video) Records
#'
#' @description
#' Retrieves IVOD (Internet Video on Demand) records from the Legislative Yuan API.
#' Returns video records sorted by date in descending order.
#'
#' @param page integer. Page number for pagination (default: 1)
#' @param limit integer. Number of records per page (default: 20)
#' @param term integer. Legislative term (e.g. 9)
#' @param session_period integer. Session period
#' @param show_progress logical. Whether to display progress information (default: TRUE)
#'
#' @return A list containing two components:
#' \describe{
#'   \item{metadata}{A list containing pagination and filter information:
#'     \describe{
#'       \item{total}{Total number of records found}
#'       \item{total_page}{Total number of available pages}
#'       \item{current_page}{Current page number}
#'       \item{per_page}{Number of records per page}
#'       \item{filters_used}{List of filters applied to the query}
#'     }
#'   }
#'   \item{ivods}{A data frame containing:
#'     \describe{
#'       \item{id}{IVOD record ID}
#'       \item{url}{URL to view video on IVOD website}
#'       \item{video_url}{Direct streaming URL for the video}
#'       \item{meeting_time}{Original meeting date and time}
#'       \item{meeting_name}{Name of the legislative meeting}
#'       \item{type}{Type of video record}
#'       \item{date}{Meeting date in YYYY-MM-DD format}
#'       \item{start_time}{Video start timestamp}
#'       \item{end_time}{Video end timestamp}
#'       \item{duration}{Video duration in seconds}
#'       \item{video_length}{Formatted video length (HH:MM:SS)}
#'     }
#'   }
#' }
#'
#' @examples
#' \dontrun{
#' # Get videos from term 9
#' videos <- get_ly_ivod(
#'   term = 9,
#'   limit = 5
#' )
#'
#' # Get videos from specific session
#' session_videos <- get_ly_ivod(
#'   term = 9,
#'   session_period = 1,
#'   page = 1,
#'   limit = 20
#' )
#'
#' # Access the results
#' print(paste("Total videos:", videos$metadata$total))
#' print("First video details:")
#' print(videos$ivods[1, c("meeting_name", "date", "video_length")])
#' }
#'
#' @importFrom httr GET content status_code
#' @importFrom jsonlite fromJSON
#' @importFrom utils txtProgressBar setTxtProgressBar
#'
#' @export
#' @encoding UTF-8
get_ly_ivod <- function(page = 1, limit = 20, term = NULL,
                        session_period = NULL, show_progress = TRUE) {
  .ly_api_number(page, "page")
  .ly_api_number(limit, "limit")
  .ly_api_number(term, "term", optional = TRUE)
  .ly_api_number(session_period, "session_period", optional = TRUE)
  query <- list(page = page, limit = limit, "\u5c46" = term, "\u6703\u671f" = session_period)
  if (show_progress) cat("Fetching IVOD records...\n")
  data <- .ly_api_get("ivods", query)
  duration <- function(record) {
    value <- record[["\u5f71\u7247\u9577\u5ea6"]]
    if (is.numeric(value)) return(as.integer(value))
    .ly_api_field(record, "duration", "integer")
  }
  video_length <- function(record) {
    seconds <- duration(record)
    if (is.na(seconds)) return(.ly_api_field(record, c("\u5f71\u7247\u9577\u5ea6", "video_length")))
    sprintf("%02d:%02d:%02d", seconds %/% 3600L,
            (seconds %% 3600L) %/% 60L, seconds %% 60L)
  }
  meeting <- function(record, key, legacy, type = "character") {
    value <- .ly_api_field(record[["\u6703\u8b70\u8cc7\u6599"]], key, type)
    if (is.na(value)) value <- .ly_api_field(record, legacy, type)
    value
  }
  records <- .ly_api_rows(.ly_api_records(data, "ivods", list(c("IVOD_ID", "id"))), list(
    id = c("IVOD_ID", "id"), url = c("IVOD_URL", "url"), video_url = "video_url",
    meeting_time = c("\u6703\u8b70\u6642\u9593", "meeting_time"), meeting_name = c("\u6703\u8b70\u540d\u7a31", "meeting_name"),
    type = c("\u5f71\u7247\u7a2e\u985e", "type"), date = c("\u65e5\u671f", "date"),
    start_time = c("\u958b\u59cb\u6642\u9593", "start_time"), end_time = c("\u7d50\u675f\u6642\u9593", "end_time"),
    duration = duration, video_length = video_length,
    meet_id = function(x) meeting(x, "\u6703\u8b70\u4ee3\u78bc", "meet.id"),
    meet_type = function(x) meeting(x, "\u7a2e\u985e", "meet.type"),
    term = function(x) meeting(x, "\u5c46", "meet.term", "integer"),
    session_period = function(x) meeting(x, "\u6703\u671f", "meet.sessionPeriod", "integer")))
  list(metadata = .ly_api_metadata(data, query), ivods = records)
}
