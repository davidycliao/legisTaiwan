#' Get Legislator's Cosigned Bills
#'
#' @title Fetch Bills Cosigned by a Legislator
#'
#' @description
#' Retrieves bills that were cosigned by a specific legislator by term and name from the Legislative Yuan API.
#'
#' @param term required integer. Legislative term number (e.g. 9)
#' @param name required string. Legislator name in Chinese (e.g. the legislator
#'   romanized as "Wang Jin-pyng")
#' @param page integer. Page number for pagination (default: 1)
#' @param limit integer. Number of records per page (default: 20)
#' @param show_progress logical. Whether to display progress info (default: TRUE)
#'
#' @return A list containing two components:
#' \describe{
#'   \item{metadata}{A list containing pagination information:
#'     \describe{
#'       \item{total}{Total number of cosigned bills}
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
#'       \item{billSource}{Source (raw column name is a Chinese label)}
#'       \item{meet_id}{Meeting ID}
#'       \item{session}{Session period (raw column name is a Chinese label)}
#'       \item{caseNo}{Case number (raw column name is a Chinese label)}
#'       \item{proposalNo}{Proposal number (raw column name is a Chinese label)}
#'       \item{term}{Term (raw column name is a Chinese label)}
#'       \item{mtime}{Last modified time}
#'     }
#'   }
#' }
#'
#' @examples
#' \dontrun{
#' # Get cosigned bills
#' bills <- get_ly_legislator_cosign_bills(
#'   term = 9,
#'   name = "Wang Jin-pyng",  # a legislator's Chinese name goes here
#'   limit = 5
#' )
#'
#' # Print results
#' print(paste("Total cosigned bills:", bills$metadata$total))
#' print("Latest cosigned bill:")
#' head(bills$bills)  # bill names and status columns are named in Chinese
#'
#' # Get second page of results
#' bills_page2 <- get_ly_legislator_cosign_bills(
#'   term = 9,
#'   name = "Wang Jin-pyng",  # a legislator's Chinese name goes here
#'   page = 2,
#'   limit = 20
#' )
#' }
#'
#' @seealso
#' \describe{
#'   \item{get_ly_legislator_bills}{\code{\link{get_ly_legislator_bills}} for retrieving bills proposed by a legislator}
#'   \item{get_ly_legislator_detail}{\code{\link{get_ly_legislator_detail}} for legislator's detailed information}
#' }
#'
#' @importFrom httr GET content status_code
#' @importFrom jsonlite fromJSON
#' @importFrom utils txtProgressBar setTxtProgressBar
#' @encoding UTF-8
#' @export
get_ly_legislator_cosign_bills <- function(term, name, page = 1, limit = 20,
                                           show_progress = TRUE) {
  if (missing(term)) stop("term parameter is required")
  if (missing(name)) stop("name parameter is required")
  .ly_api_legislator_bills(term, name, page, limit, "\u9023\u7f72\u4eba", show_progress)
}
