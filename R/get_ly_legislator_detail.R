#' Get Legislative Yuan Legislator Detail
#'
#' @title Fetch Legislator Detail Information
#'
#' @description
#' Retrieves detailed information for a specific legislator by term and name from the Legislative Yuan API.
#'
#' @param term required integer. Legislative term number (e.g. 9)
#' @param name required string. Legislator name as used by the API, in Chinese (e.g. the legislator romanized as "Wang Jin-pyng")
#' @param show_progress logical. Whether to display progress info (default: TRUE)
#'
#' @return A list containing legislator details:
#' \describe{
#'   \item{term}{Legislative term number}
#'   \item{name}{Legislator's name in Chinese}
#'   \item{ename}{Legislator's name in English}
#'   \item{sex}{Gender}
#'   \item{party}{Political party affiliation}
#'   \item{partyGroup}{Legislative party group}
#'   \item{areaName}{Represented area}
#'   \item{committee}{Committee assignments by session}
#'   \item{onboardDate}{Date took office}
#'   \item{degree}{Education background}
#'   \item{experience}{Work experience}
#'   \item{picUrl}{URL of legislator's photo}
#'   \item{leaveFlag}{Whether has left office}
#'   \item{leaveDate}{Date left office if applicable}
#'   \item{leaveReason}{Reason for leaving if applicable}
#'   \item{bioId}{Biography ID}
#' }
#'
#' @examples
#' \dontrun{
#' # Get legislator detail
#' detail <- get_ly_legislator_detail(
#'   term = 9,
#'   name = "Wang Jin-pyng"  # a legislator's Chinese name goes here
#' )
#'
#' # Print basic info
#' cat(sprintf(
#'   "Name: %s (%s)\nParty: %s\nArea: %s\n",
#'   detail$name,
#'   detail$ename,
#'   detail$party,
#'   detail$areaName
#' ))
#' }
#'
#' @importFrom httr GET content status_code
#' @importFrom jsonlite fromJSON
#' @encoding UTF-8
#' @export
get_ly_legislator_detail <- function(term, name, show_progress = TRUE) {
  if (missing(term)) stop("term parameter is required")
  if (missing(name)) stop("name parameter is required")
  .ly_api_number(term, "term")
  .ly_api_string(name, "name")
  if (show_progress) cat("Fetching legislator details...\n")
  path <- paste0("legislator/", term, "/", utils::URLencode(name, reserved = TRUE))
  data <- .ly_api_get(path)
  record <- data[["data"]]
  if (!is.list(record)) stop("Invalid API legislator response", call. = FALSE)
  fields <- .ly_api_legislator_fields()
  for (field in c("term", "name")) {
    identifier <- .ly_api_field(record, fields[[field]])
    if (is.na(identifier) || !nzchar(trimws(identifier))) {
      stop("Invalid API legislator response: missing ", field, " identifier", call. = FALSE)
    }
  }
  result <- lapply(names(fields), function(field) {
    .ly_api_field(record, fields[[field]],
                  if (field %in% c("term", "bioId")) "integer" else "character")
  })
  names(result) <- names(fields)
  # Preserve multi-valued detail fields instead of expanding them into rows.
  for (field in c("committee", "degree", "experience")) {
    value <- record[[fields[[field]][1L]]]
    if (is.null(value)) value <- record[[field]]
    result[[field]] <- if (is.null(value)) character() else unlist(value, use.names = FALSE)
  }
  result
}
