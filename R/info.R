#' Check Each Function's Manual
#'
#'@author Yen-Chieh Liao (davidycliao@@gmail.com)
#'
#'@description `get_variable_info` generate each API's endpoint manual returned
#'from the website of Taiwan Legislative Yuan. The avalaible options is: `get_bills`,
#'`get_bills_2`, `get_meetings`, `get_caucus_meetings`, `get_speech_video` ,
#'`get_public_debates`, `get_parlquestions`, `get_executive_response` and
#'`get_committee_record`. Only supports legacy API parameters.
#'
#'@param param_ characters. Must be one of options below: \describe{
#'      \item{get_bills}{get_bills: the records of the bills, see \url{https://data.ly.gov.tw/getds.action?id=6}}
#'      \item{get_bills_2}{the records of legislators and the government proposals, see \url{https://data.ly.gov.tw/getds.action?id=6}}
#'      \item{get_meetings}{the spoken meeting records, see \url{https://www.ly.gov.tw/Pages/List.aspx?nodeid=154}}
#'      \item{get_caucus_meetings}{the meeting records of cross-caucus session, see \url{https://data.ly.gov.tw/getds.action?id=8}}
#'      \item{get_speech_video}{the current video information of meetings and committees, see \url{https://data.ly.gov.tw/getds.action?id=421}}
#'      \item{get_public_debates}{the records of national public debates, see \url{https://data.ly.gov.tw/getds.action?id=7}}
#'      \item{get_parlquestions}{the records of parliamentary questions, see \url{https://data.ly.gov.tw/getds.action?id=6}}
#'      \item{get_executive_response}{the records of the questions answered by the executives, see \url{https://data.ly.gov.tw/getds.action?id=2}}
#'}
#'
#'@return list \describe{
#'      \item{`page_info`}{information of the end point}
#'      \item{`reference_url`}{the url of the page}}
#'
#'@details `get_variable_info` produces a list, which contains `page_info` and `reference_url`.
#'
#'@importFrom attempt stop_if_all
#'@importFrom jsonlite fromJSON
#'@importFrom rvest html_text2 read_html
#'@importFrom tibble as_tibble
#'
#'
#' @seealso `review_session_info()`.
#'
#' @examples
#' \dontrun{
#'   # This example requires internet connection and is not run during package checks
#'   check_caucus <- get_variable_info("get_caucus_meetings")
#' }
#' @export
get_variable_info <- function(param_) {
  # Ensure internet and website availability
  check_internet()
  attempt::stop_if_not(website_availability(), msg = "the error from the API.")

  # Parameter checks
  attempt::stop_if(param_, is.numeric, msg = "use string format only.")
  attempt::stop_if(param_, is.null, msg = "use correct function names.")
  attempt::stop_if(param_, ~ length(.x) > 1, msg = "only allowed to query one function.")

  # Dictionary for URL mapping
  url_mapping <- list(
    get_parlquestions = "https://data.ly.gov.tw/getds.action?id=6",
    get_legislators = "https://data.ly.gov.tw/getds.action?id=16",
    get_committee_record = "https://data.ly.gov.tw/getds.action?id=46",
    get_executive_response = "https://data.ly.gov.tw/getds.action?id=2",
    get_caucus_meetings = "https://data.ly.gov.tw/getds.action?id=8",
    get_speech_video = "https://data.ly.gov.tw/getds.action?id=421",
    get_bills_2 = "https://data.ly.gov.tw/getds.action?id=20",
    get_public_debates = "https://data.ly.gov.tw/getds.action?id=7"
  )
  if (!(param_ %in% names(url_mapping) || param_ %in% c("get_bills", "get_meetings"))) {
    stop("Use correct function names below in character format:
          get_bills: the records of the bills
          get_bills_2: the records of legislators and the government proposals
          get_meetings: the spoken meeting records
          get_caucus_meetings: the meeting records of cross-caucus session
          get_speech_video: the full video information of meetings and committees
          get_public_debates: the records of national public debates
          get_parlquestions: the records of parliamentary questions
          get_executive_response: the records of the questions answered by the executives")
  }


  # Fetch URL from dictionary or process special cases
  if (param_ %in% names(url_mapping)) {
    url <- url_mapping[[param_]]
  } else if (param_ == "get_meetings") {
    url <- "https://www.ly.gov.tw/Pages/List.aspx?nodeid=154"
  } else if (param_ == "get_bills") {
    url <- "https://www.ly.gov.tw/Pages/List.aspx?nodeid=153"
  } else {
    stop("Use correct function names below in character format.")
  }

  if (param_ %in% c("get_bills", "get_meetings")) {
    html_info <- rvest::html_text2(rvest::html_nodes(rvest::html_nodes(rvest::read_html(url), "*[id='form_Query']"), "div"))
    page_info <- list(page_info = strsplit(html_info[14], split = "\n")[[1]], reference_url = url)
    return(page_info)
  }

  html <- rvest::html_nodes(rvest::read_html(url), "*[id='content']")
  title <- gsub("[[:space:]]", "", rvest::html_text2(rvest::html_nodes(html, "h2")))

  content <- gsub("[[:space:]]", "", rvest::html_text2(rvest::html_nodes(html, "span")))
  df <- data.frame(content[seq(1, length(content), 2)],
                   content[seq(1, length(content) + 1, 2) - 1])
  colnames(df) <- c(title[2], title[1])
  df <- tibble::as_tibble(df)
  page_info <- list(page_info = df, reference_url = url)

  return(page_info)
}


#' Check Session Periods in Each Year (Minguo Calendar)
#'
#' @title Check Session Periods in Each Year
#' @description Examines session periods in the Taiwan Minguo calendar
#'
#' @author David Liao (davidycliao@@gmail.com)
#'
#' @details
#' The review_session_info function produces a dataframe, displaying each session
#' period in year formatted in Minguo calendar. Downloads use the curl package
#' with TLS certificate verification, and sessions are returned in chronological order.
#'
#' @param term numeric The term number (1-11) of Legislative Yuan
#'
#' @return A dataframe containing session information
#'
#' @importFrom attempt stop_if
#' @importFrom stringr str_split_1
#' @importFrom tibble as_tibble
#' @importFrom xml2 read_html
#' @importFrom rvest html_nodes html_text2
#'
#' @seealso
#' Regarding Minguo calendar, please see \url{https://en.wikipedia.org/wiki/Republic_of_China_calendar}.
#'
#' @examples
#' \dontrun{
#' # Show the session information for the 7th Legislative Yuan term periods in ROC calendar year
#' review_session_info(7)
#' }
#' @export
review_session_info <- function(term) {
  if (missing(term)) stop("Term parameter is required")
  if (is.null(term)) {
    stop("Term cannot be NULL. Please provide a valid term number (1-11).")
  }
  if (!is.numeric(term) || length(term) != 1L || is.na(term) ||
      !(term %in% 1:11)) {
    stop("Please provide a term number between 1 and 11.")
  }

  url <- sprintf("https://npl.ly.gov.tw/do/www/appDate?status=0&expire=%02d&startYear=0", term)

  tryCatch({
    message("Downloading data from Legislative Yuan website...")
    response <- curl::curl_fetch_memory(url, handle = curl::new_handle(timeout = 30))
    if (response$status_code != 200L || length(response$content) == 0L) {
      stop("Failed to download the HTML content. The website might be down.")
    }

    html <- xml2::read_html(response$content, encoding = "UTF-8")
    xml2::xml_remove(rvest::html_nodes(html, "script, style"))
    headers <- rvest::html_text2(rvest::html_nodes(html, ".tt_titlebar2 th"))
    headers <- gsub("[[:space:]]", "", headers)
    if (length(headers) != 2L) stop("Session table headers were not found.")

    # Read actual cells rather than relying on the page's incidental whitespace.
    rows <- rvest::html_nodes(html, ".tt_listrow_odd, .tt_listrow_even")
    data <- lapply(rows, function(row) {
      cells <- rvest::html_nodes(row, "td")
      if (length(cells) != 2L) stop("Unexpected session table row format.")
      gsub("[[:space:]]", "", rvest::html_text2(cells))
    })
    df <- if (length(data) > 0L) {
      as.data.frame(do.call(rbind, data), stringsAsFactors = FALSE)
    } else {
      as.data.frame(matrix(character(), nrow = 0L, ncol = 2L))
    }
    names(df) <- headers

    session_col <- which(headers == "\u5c46\u671f\u6703\u671f")
    if (length(session_col) == 1L && nrow(df) > 0L) {
      titles <- df[[session_col]]
      extract_number <- function(pattern, missing = NA_real_) {
        matches <- regmatches(titles, regexec(pattern, titles))
        vapply(matches, function(match) {
          if (length(match) > 1L) as.numeric(match[2L]) else missing
        }, numeric(1))
      }
      session_numbers <- extract_number("\u7b2c([0-9]+)\u6703\u671f")
      special_numbers <- extract_number("\u7b2c([0-9]+)\u6b21\u81e8\u6642\u6703", missing = 0)
      df <- df[order(session_numbers, special_numbers, na.last = TRUE), , drop = FALSE]
    }

    message("Session information retrieved successfully.")
    tibble::as_tibble(df)
  }, error = function(e) {
    stop(paste("Error retrieving session information:", conditionMessage(e)))
  })
}
