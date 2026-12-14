#' Get Legislative Yuan Legislators by Term
#'
#' @title Fetch Legislators List for a Specific Term
#'
#' @description
#' Retrieves a paginated list of legislators for a specific Legislative Yuan term.
#' The function provides detailed information about legislators including their names,
#' parties, and represented areas. It also includes metadata about the total number
#' of legislators and pagination information.
#'
#' @param term required integer. Legislative term number (e.g., 9)
#' @param page integer. Page number for pagination (default: 1)
#' @param limit integer. Number of records per page (default: 20)
#' @param show_progress logical. Whether to display progress information (default: TRUE)
#'
#' @return A list with two components:
#' \describe{
#'   \item{metadata}{A list containing:
#'     \describe{
#'       \item{total}{Total number of legislators}
#'       \item{total_page}{Total number of pages}
#'       \item{current_page}{Current page number}
#'       \item{per_page}{Number of records per page}
#'     }
#'   }
#'   \item{legislators}{A data frame containing legislator information:
#'     \describe{
#'       \item{term}{Legislative term}
#'       \item{name}{Legislator's name}
#'       \item{party}{Political party affiliation}
#'       \item{areaName}{Represented area (if available)}
#'       \item{columns}{Additional columns as provided by the API}
#'     }
#'   }
#' }
#'
#' @details
#' Uses the v2 list endpoint and maps its fields to the package's existing
#' English column names. Multi-valued list columns are returned as comma-separated strings.
#'
#' @examples
#' \dontrun{
#' # Get first page of legislators for term 9
#' result <- get_ly_legislators_by_term(term = 9)
#'
#' # Get second page with 30 records per page
#' result <- get_ly_legislators_by_term(
#'   term = 9,
#'   page = 2,
#'   limit = 30
#' )
#'
#' # Access the results
#' metadata <- result$metadata
#' legislators_df <- result$legislators
#'
#' # Display total number of legislators
#' cat("Total legislators:", metadata$total, "\n")
#'
#' # Show first few rows of legislator data
#' head(legislators_df)
#' }
#'
#' @seealso
#' \describe{
#'   \item{get_ly_legislator_detail}{\code{\link{get_ly_legislator_detail}} for getting detailed information about a specific legislator}
#' }
#'
#' @importFrom httr GET content status_code
#' @importFrom jsonlite fromJSON
#' @importFrom utils setTxtProgressBar txtProgressBar
#' @encoding UTF-8
#' @export
get_ly_legislators_by_term <- function(term, page = 1, limit = 20,
                                       show_progress = TRUE) {
  if (missing(term)) stop("term parameter is required")
  .ly_api_number(term, "term")
  .ly_api_number(page, "page")
  .ly_api_number(limit, "limit")
  if (show_progress) cat("Fetching legislators...\n")
  data <- .ly_api_get("legislators", list(page = page, limit = limit, "\u5c46" = term))
  list(metadata = .ly_api_metadata(data),
       legislators = .ly_api_rows(.ly_api_records(data, "legislators",
         list(c("\u5c46", "term"), c("\u59d4\u54e1\u59d3\u540d", "name"))), .ly_api_legislator_fields(),
                                   integers = c("term", "bioId")))
}
