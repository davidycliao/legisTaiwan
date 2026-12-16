#' @title Get Legislative Yuan Interpellation Records
#'
#' @description
#' Fetches and parses interpellation records from the Legislative Yuan API.
#' Supports filtering by legislator, term, session and keyword search.
#' Returns structured data including metadata and detailed interpellation records.
#'
#' @param page An integer specifying the page number (default: 1)
#' @param limit An integer specifying the number of records per page (default: 20)
#' @param legislator A string specifying the legislator's name
#' @param term An integer specifying the legislative term number
#' @param session_period An integer specifying the session period
#' @param session_times An integer specifying the meeting number within the session.
#'   This is sent directly to the API's meeting-number filter. Use `term` and
#'   `session_period` to narrow its scope when needed.
#' @param meet_id A string specifying the meeting ID, using the API's own
#'   meeting-type label (in Chinese) combined with term-session-times numbers
#'   (e.g., a plenary-session meeting in term 9, session 2, session-times 1)
#' @param query A string for full-text search. Wrap it in double quotes
#'   (e.g. `'"keyword"'`) for an exact phrase match.
#' @param show_progress A logical value indicating whether to show progress information (default: TRUE)
#'
#' @return A list with two components:
#' \describe{
#'   \item{metadata}{A list containing pagination and filter information:
#'     \describe{
#'       \item{total}{Total number of records found}
#'       \item{total_page}{Total number of pages}
#'       \item{current_page}{Current page number}
#'       \item{per_page}{Number of records per page}
#'       \item{filters_used}{List of filters applied}
#'     }
#'   }
#'   \item{interpellations}{A data frame containing interpellation records:
#'     \describe{
#'       \item{id}{Interpellation ID}
#'       \item{printed_at}{Date when printed}
#'       \item{reason}{Interpellation reason}
#'       \item{description}{Detailed content}
#'       \item{legislators}{Comma-separated list of legislators}
#'       \item{meet_id}{Meeting ID}
#'       \item{term}{Legislative term}
#'       \item{sessionPeriod}{Session period}
#'       \item{sessionTimes}{Session times}
#'       \item{ppg_url}{URL to the parliamentary record}
#'     }
#'   }
#' }
#'
#' @examples
#' \dontrun{
#' # Get interpellations by legislator
#' zhao_records <- get_ly_interpellations(
#'   legislator = "Chao Tien-lin",  # a legislator's Chinese name goes here
#'   limit = 5
#' )
#'
#' # Get interpellations for specific term and session
#' session_records <- get_ly_interpellations(
#'   term = 9,
#'   session_period = 2,
#'   session_times = 1
#' )
#'
#' # Search interpellations by keyword
#' search_results <- get_ly_interpellations(
#'   query = "hydrogen energy",  # a Chinese-language keyword goes here
#'   page = 1,
#'   limit = 20
#' )
#'
#' # View results
#' print(paste("Total records:", search_results$metadata$total))
#' head(search_results$interpellations)
#' }
#'
#' @importFrom httr GET content status_code
#' @importFrom jsonlite fromJSON
#' @importFrom utils txtProgressBar setTxtProgressBar
#'
#' @seealso
#' \url{https://github.com/openfunltd/ly.govapi.tw-v2} for API documentation
#'
#' @encoding UTF-8
#' @export
get_ly_interpellations <- function(page = 1, limit = 20, legislator = NULL,
                                   term = NULL, session_period = NULL,
                                   session_times = NULL, meet_id = NULL,
                                   query = NULL, show_progress = TRUE) {
  .ly_api_number(page, "page")
  .ly_api_number(limit, "limit")
  .ly_api_number(term, "term", optional = TRUE)
  .ly_api_number(session_period, "session_period", optional = TRUE)
  .ly_api_number(session_times, "session_times", optional = TRUE)
  .ly_api_string(legislator, "legislator", optional = TRUE)
  .ly_api_string(meet_id, "meet_id", optional = TRUE)
  .ly_api_string(query, "query", optional = TRUE)
  query_params <- list(page = page, limit = limit, "\u5c46" = term,
                       "\u6703\u671f" = session_period, "\u6703\u6b21" = session_times,
                       "\u8cea\u8a62\u59d4\u54e1" = legislator, "\u6703\u8b70\u4ee3\u78bc" = meet_id, q = query)
  if (show_progress) cat("Fetching interpellations...\n")
  data <- .ly_api_get("interpellations", query_params)
  records <- .ly_api_rows(.ly_api_records(data, "interpellations", list(c("\u8cea\u8a62\u7de8\u865f", "id"))), list(
    id = c("\u8cea\u8a62\u7de8\u865f", "id"), printed_at = c("\u520a\u767b\u65e5\u671f", "printed_at"),
    reason = c("\u4e8b\u7531", "reason"), description = c("\u8aaa\u660e", "description"),
    meet_id = c("\u6703\u8b70\u4ee3\u78bc\u5217\u8868", "\u6703\u8b70\u4ee3\u78bc", "meet_id"), term = c("\u5c46", "term"),
    sessionPeriod = c("\u6703\u671f", "sessionPeriod"), sessionTimes = c("\u6703\u6b21", "sessionTimes"),
    ppg_url = c("\u4f86\u6e90\u9801\u9762", "source_page", "ppg_url"), page_start = c("\u8cea\u8a62\u8d77\u59cb\u9801", "page_start"),
    page_end = c("\u8cea\u8a62\u7d50\u675f\u9801", "page_end"), legislators = c("\u8cea\u8a62\u59d4\u54e1", "legislators")),
    integers = c("term", "sessionPeriod", "sessionTimes", "page_start", "page_end"))
  list(metadata = .ly_api_metadata(data, query_params), interpellations = records)
}
