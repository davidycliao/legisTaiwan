#' Get Bill by legislator
#'
#' @title Get Bill by legislator
#' @description
#' Retrieves bills proposed by a specific legislator from the Legislative Yuan v2 API.
#' Results are filtered by the legislative term and proposer name.
#'
#' @param term integer. Required. The legislative term number (e.g., 9)
#' @param name string. Required. The legislator's name in Chinese (e.g., the
#'   legislator romanized as "Wang Jin-pyng")
#' @param page integer. Page number for pagination (default: 1)
#' @param limit integer. Number of records per page (default: 20)
#' @param show_progress logical. Whether to display progress information (default: TRUE)
#'
#' @return A list containing two components:
#' \describe{
#'   \item{metadata}{A list containing pagination information:
#'     \describe{
#'       \item{total}{Total number of bills}
#'       \item{total_page}{Total number of pages}
#'       \item{current_page}{Current page number}
#'       \item{per_page}{Number of records per page}
#'     }
#'   }
#'   \item{bills}{A data frame containing bill information:
#'     \describe{
#'       \item{billNo}{Bill number}
#'       \item{billName}{Bill name (raw column name is a Chinese label)}
#'       \item{billOrg}{Proposing unit/legislator (raw column name is a Chinese label)}
#'       \item{billStatus}{Bill status (raw column name is a Chinese label)}
#'       \item{billType}{Bill type (raw column name is a Chinese label)}
#'       \item{billSource}{Bill source (raw column name is a Chinese label)}
#'       \item{meet_id}{Meeting ID}
#'       \item{session}{Session number (raw column name is a Chinese label)}
#'       \item{referenceNo}{Reference number (raw column name is a Chinese label)}
#'       \item{proposalNo}{Proposal number (raw column name is a Chinese label)}
#'       \item{term}{Legislative term (raw column name is a Chinese label)}
#'       \item{mtime}{Last modified time}
#'     }
#'   }
#' }
#'
#' @section API Details:
#' The function accesses the Legislative Yuan's open data API. The API endpoint
#' format is: \code{https://ly.govapi.tw/v2/bills}
#'
#' @section Data Usage:
#' The returned data can be used for:
#' \describe{
#'   \item{Analysis}{Analyzing legislator's bill proposal patterns}
#'   \item{Tracking}{Tracking bill status and progress}
#'   \item{Research}{Studying legislative priorities}
#'   \item{Policy}{Conducting policy research}
#' }
#'
#' @examples
#' \dontrun{
#' # Get bills for a specific legislator
#' bills <- get_ly_legislator_bills(
#'   term = 9,
#'   name = "Wang Jin-pyng",  # a legislator's Chinese name goes here
#'   limit = 10
#' )
#'
#' # Get second page of bills
#' bills_page2 <- get_ly_legislator_bills(
#'   term = 9,
#'   name = "Wang Jin-pyng",  # a legislator's Chinese name goes here
#'   page = 2,
#'   limit = 20
#' )
#'
#' # Display summary statistics
#' cat(sprintf(
#'   "Total Bills: %d\nCurrent Page: %d\nBills per page: %d\n",
#'   bills$metadata$total,
#'   bills$metadata$current_page,
#'   bills$metadata$per_page
#' ))
#' }
#'
#' @seealso
#' \describe{
#'   \item{get_ly_legislators_by_term}{\code{\link{get_ly_legislators_by_term}} for listing all legislators in a term}
#'   \item{get_ly_legislator_detail}{\code{\link{get_ly_legislator_detail}} for detailed legislator information}
#' }
#'
#' @importFrom httr GET content status_code
#' @importFrom jsonlite fromJSON
#'
#' @export
#'
#' @encoding UTF-8
get_ly_legislator_bills <- function(term, name, page = 1, limit = 20,
                                    show_progress = TRUE) {
  if (missing(term)) stop("term parameter is required")
  if (missing(name)) stop("name parameter is required")
  .ly_api_legislator_bills(term, name, page, limit, "\u63d0\u6848\u4eba", show_progress)
}
