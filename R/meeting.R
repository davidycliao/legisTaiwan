#' The Spoken Meeting Records
#'
#' @author Yen-Chieh Liao (davidycliao@gmail.com)
#'
#' @description
#' Provides access to legislators' spoken meeting records through
#' the Legislative Yuan's V1 API interface.
#'
#'@param start_date numeric Must be formatted in Minguo (Taiwan) calendar, e.g. 1090101.
#'
#'@param end_date numeric Must be formatted in Minguo (Taiwan) calendar, e.g. 1090102.
#'
#'@param meeting_unit NULL The default is NULL, which includes all meeting types
#' between the starting date and the ending date.
#'
#'@param verbose logical, indicates whether `get_meetings` should print out
#'detailed output when retrieving the data.
#'
#'@return list, which contains: \describe{
#'      \item{`title`}{the spoken meeting records }
#'      \item{`query_time`}{the query time}
#'      \item{`retrieved_number`}{the number of the observation}
#'      \item{`meeting_unit`}{the meeting unit}
#'      \item{`start_date_ad`}{the start date in POSIXct}
#'      \item{`end_date_ad`}{the end date in POSIXct}
#'      \item{`start_date`}{the start date in ROC Taiwan calendar}
#'      \item{`url`}{the retrieved json url}
#'      \item{`variable_names`}{the variables of the tibble dataframe}
#'      \item{`manual_info`}{the offical manual, \url{https://www.ly.gov.tw/Pages/List.aspx?nodeid=154}; or use get_variable_info("get_meetings")}
#'      \item{`data`}{a tibble dataframe, whose variables include:
#'      \describe{\item{`smeeting_date`}{Meeting date}
#'                \item{`meeting_status`}{Meeting status}
#'                \item{`meeting_name`}{Meeting name}
#'                \item{`meeting_content`}{Meeting subject}
#'                \item{`speechers`}{List of speaking legislators}
#'                \item{`meeting_unit`}{Organizing unit}
#'                \item{`date_ad`}{Gregorian year}
#'                }
#'              }
#'      }
#'
#'@import utils
#'@importFrom attempt stop_if_all
#'@importFrom jsonlite fromJSON
#'@importFrom withr with_options
#'
#'@export
#'
#'@examples
#' \dontrun{
#' ## query meeting records by a period of the dates in Minguo (Taiwan) calendar
#'get_meetings(start_date = "1050120", end_date = "1050210")
#'
#' ## query meeting records by a period of the dates in Minguo (Taiwan) calendar format
#' ## and a meeting; meeting_unit is a Chinese committee name, e.g. "Interior Committee"
#' get_meetings(start_date = 1060120, end_date = 1070310, meeting_unit = "Interior Committee")
#' }
#'
#'@details `get_meetings` produces a list, which contains `title`, `query_time`,
#'`retrieved_number`, `meeting_unit`, `start_date_ad`, `end_date_ad`, `start_date`,
#'`end_date`, `url`, `variable_names`, `manual_info` and `data`.
#'
#'@note To retrieve the user manual and more information about variable of the data
#'frame, please use `get_variable_info("get_meetings")` or visit
#'the API manual at \url{https://www.ly.gov.tw/Pages/List.aspx?nodeid=154}.
#'The data appears inconsistent and needs verification; the earliest available
#'date for spoken meeting records is unclear and needs checking.
#'
#'@seealso
#'`get_variable_info("get_meetings")`
#'
#'@seealso
#' Regarding Minguo calendar, please see \url{https://en.wikipedia.org/wiki/Republic_of_China_calendar}.
#'
#'@encoding UTF-8
get_meetings <- function(start_date = NULL, end_date = NULL, meeting_unit = NULL,
                         verbose = TRUE) {
  # check required parameters first
  if(is.null(start_date) || is.null(end_date)) {
    stop("Both start_date and end_date must be provided")
  }
  check_internet()

  # initialize progress display
  if(isTRUE(verbose)) {
    cat("\nInput Format Information:\n")
    cat("------------------------\n")
    cat("Date Format: YYYMMDD (ROC calendar)\n")
    cat("Example: 1090101 for 2020/01/01\n")
    cat("------------------------\n\n")
    cat("Downloading meeting records data...\n")
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
  }

  # Update progress bar to 20%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 20)

  api_check(start_date = check_date(start_date), end_date = check_date(end_date))

  # Update progress bar to 40%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 40)

  set_api_url <- paste("https://www.ly.gov.tw/WebAPI/LegislativeSpeech.aspx?from=",
                       start_date, "&to=", end_date,
                       "&meeting_unit=", meeting_unit, "&mode=json", sep = "")

  tryCatch(
    {
      # Update progress bar to 60%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 60)

      with_options(list(timeout = max(1000, getOption("timeout"))),{
        json_df <- jsonlite::fromJSON(set_api_url)
      })

      # Update progress bar to 80%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 80)

      df <- tibble::as_tibble(json_df)
      attempt::stop_if_all(nrow(df) == 0, isTRUE, msg = "Query returned no data.")
      df["date_ad"] <- do.call("c", lapply(df$smeeting_date, transformed_date_meeting))

      # Update progress bar to 100% and show results
      if(isTRUE(verbose)) {
        setTxtProgressBar(pb, 100)
        close(pb)
        cat("\n\n")
        cat("====== Retrieved Information ======\n")
        cat("-----------------------------------\n")
        cat(" URL: \n", set_api_url, "\n")
        if(!is.null(meeting_unit)) {
          cat(" Meeting Unit: ", meeting_unit, "\n")
        }
        cat(" Date Range: ", as.character(check_date(start_date)),
            " to ", as.character(check_date(end_date)), "\n")
        cat(" Total Records: ", nrow(df), "\n")

        # Add meeting type distribution if available
        if("meeting_type" %in% colnames(df)) {
          meeting_counts <- table(df$meeting_type)
          cat("\nMeeting Type Distribution:\n")
          for(type in names(meeting_counts)) {
            cat(sprintf(" %s: %d\n", type, meeting_counts[type]))
          }
        }
        cat("===================================\n")
      }

      list_data <- list(
        "title" = "Meeting Records",
        "query_time" = Sys.time(),
        "retrieved_number" = nrow(df),
        "meeting_unit" = meeting_unit,
        "start_date_ad" = check_date(start_date),
        "end_date_ad" = check_date(end_date),
        "start_date" = start_date,
        "end_date" = end_date,
        "url" = set_api_url,
        "variable_names" = colnames(df),
        "manual_info" = "https://www.ly.gov.tw/Pages/List.aspx?nodeid=154",
        "data" = df
      )
      return(list_data)
    },
    error = function(error_message) {
      if(isTRUE(verbose)) {
        close(pb)
        cat("\nError occurred while fetching data:\n")
        cat(sprintf("Error: %s\n", error_message))
      }
      message(error_message)
    }
  )
}


# Parse the compact ROC dates returned by ID8, including records containing
# several dates concatenated without a delimiter. Keep the source column intact.
.ly_caucus_meeting_dates <- function(value) {
  if (length(value) == 0L || is.na(value) || !nzchar(trimws(value))) {
    return(as.Date(character()))
  }
  value <- trimws(as.character(value))
  if (grepl("^\\d{3}/\\d{2}/\\d{2}$", value)) {
    value <- gsub("/", "", value, fixed = TRUE)
  }
  if (!grepl("^(\\d{7})+$", value)) {
    stop("Cannot validate caucus meetingDate: ", value, call. = FALSE)
  }
  starts <- seq.int(1L, nchar(value), by = 7L)
  parts <- substring(value, starts, starts + 6L)
  iso_dates <- sprintf("%04d-%s-%s", as.integer(substr(parts, 1L, 3L)) + 1911L,
                       substr(parts, 4L, 5L), substr(parts, 6L, 7L))
  dates <- as.Date(iso_dates, format = "%Y-%m-%d")
  if (anyNA(dates) || any(format(dates, "%Y-%m-%d") != iso_dates)) {
    stop("Cannot validate caucus meetingDate: ", value, call. = FALSE)
  }
  dates
}

#' The Meeting Records of Cross-caucus Session
#'
#' @author Yen-Chieh Liao (davidycliao@gmail.com)
#'
#' @description
#' Retrieves cross-caucus negotiation meeting records from the Legislative Yuan's
#' V1 API.
#'
#'@param start_date character Must be formatted in Minguo (ROC) calendar with three
#'forward slashes between year, month and day, e.g. "106/10/20".
#'
#'@param end_date character Must be formatted in Minguo (ROC) calendar with three
#'forward slashes between year, month and day, e.g. "109/01/10".
#'
#'@param verbose logical, indicates whether `get_caucus_meetings` should print out
#'detailed output when retrieving the data.
#'
#'@return list, which contains: \describe{
#'      \item{`title`}{the meeting records of cross-caucus session}
#'      \item{`query_time`}{the query time}
#'      \item{`retrieved_number`}{the number of observation}
#'      \item{`meeting_unit`}{the meeting unit}
#'      \item{`start_date_ad`}{the start date  in POSIXct}
#'      \item{`end_date_ad`}{the end date in POSIXct}
#'      \item{`start_date`}{the start date in ROC Taiwan calendar}
#'      \item{`url`}{the retrieved json url}
#'      \item{`variable_names`}{the variables of the tibble dataframe}
#'      \item{`manual_info`}{the official manual, \url{https://data.ly.gov.tw/getds.action?id=8}; or use get_variable_info("get_caucus_meetings")}
#'      \item{`data`}{a tibble dataframe, whose variables include:
#'      \describe{\item{`comYear`}{Volume}
#'                \item{`comVolume`}{Issue}
#'                \item{`comBookId`}{Book ID}
#'                \item{`term`}{Term number}
#'                \item{`sessionPeriod`}{Session period}
#'                \item{`meetingTimes`}{Extraordinary session times}
#'                \item{`meetingDate`}{Meeting date (Minguo calendar)}
#'                \item{`meetingName`}{Meeting name}
#'                \item{`subject`}{Subject}
#'                \item{`pageStart`}{Starting page}
#'                \item{`pageEnd`}{Ending page}
#'                \item{`docUrl`}{File download location}
#'                \item{`htmlUrl`}{HTML URL}
#'                \item{`selectTerm`}{Term/session filtering criteria}
#'                }
#'              }
#'      }
#'
#'@import utils
#'@importFrom attempt stop_if_all
#'@importFrom jsonlite fromJSON
#'@importFrom withr with_options
#'
#'@export
#'@examples
#' \dontrun{
#' ## query the meeting records of cross-caucus session using a period of
#' ## the dates in Taiwan ROC calender format with forward slash (/).
#'get_caucus_meetings(start_date = "106/10/20", end_date = "107/03/10")
#' }
#'
#'@details `get_caucus_meetings` produces a list, which contains `title`, `query_time`,
#'`retrieved_number`, `meeting_unit`, `start_date_ad`, `end_date_ad`, `start_date`,
#'`end_date`, `url`, `variable_names`, `manual_info` and `data.`
#' Records are filtered locally because the upstream date filter may include
#' unrelated records. A record containing several meeting dates is included when
#' at least one date is within the requested inclusive range. The original
#' `meetingDate` values are preserved; records without a date are excluded.
#'
#'@note To retrieve the user manual and more information about variable of the data
#' frame, please use `get_variable_info("get_caucus_meetings")`
#' or visit the API manual at \url{https://data.ly.gov.tw/getds.action?id=8}.
#' Category: Provides cross-caucus negotiation records from the gazette
#' (available from the 8th term, 1st session, onwards)
#'
#'@seealso
#'`get_variable_info("get_caucus_meetings")`  Regarding Minguo calendar, please see \url{https://en.wikipedia.org/wiki/Republic_of_China_calendar}.
#'
#'@encoding UTF-8
get_caucus_meetings <- function(start_date = NULL, end_date = NULL,
                                verbose = TRUE) {
  # check date format
  date_format_check <- function(date) {
    if (!is.null(date) && !grepl("^\\d{3}/\\d{2}/\\d{2}$", date)) {
      stop(paste("Invalid date format:", date, "\n",
                 "Please use the format 'YYY/MM/DD' (ROC calendar),\n",
                 "For example: '106/10/20'\n",
                 "Where YYY is the ROC (Minguo) calendar year"))
    }
  }

  check_internet()
  date_format_check(start_date)
  date_format_check(end_date)

  if(isTRUE(verbose)) {
    cat("Downloading caucus meetings data...\n")
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
  }

  # Update progress bar to 20%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 20)

  api_check(start_date = transformed_date_meeting(start_date),
            end_date = transformed_date_meeting(end_date))

  # Update progress bar to 40%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 40)

  set_api_url <- paste("https://data.ly.gov.tw/odw/ID8Action.action?comYear=&comVolume=&comBookId=&term=&sessionPeriod=&sessionTimes=&meetingTimes=&meetingDateS=",
                       start_date, "&meetingDateE=", end_date, "&fileType=json", sep = "")

  tryCatch(
    {
      # Update progress bar to 60%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 60)

      with_options(list(timeout = max(1000, getOption("timeout"))),{
        json_df <- jsonlite::fromJSON(set_api_url)
      })

      # Update progress bar to 80%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 80)

      df <- tibble::as_tibble(json_df$dataList)
      attempt::stop_if_all(nrow(df) == 0, isTRUE, msg = "The query is unavailable.")

      if (!"meetingDate" %in% names(df)) {
        stop("Cannot validate caucus response: meetingDate is missing.", call. = FALSE)
      }
      start_date_ad <- transformed_date_meeting(start_date)
      end_date_ad <- transformed_date_meeting(end_date)
      keep <- vapply(df$meetingDate, function(value) {
        dates <- .ly_caucus_meeting_dates(value)
        any(dates >= start_date_ad & dates <= end_date_ad)
      }, logical(1))
      df <- df[keep, , drop = FALSE]
      attempt::stop_if_all(nrow(df) == 0, isTRUE, msg = "The query is unavailable.")

      # Update progress bar to 100% and close it
      if(isTRUE(verbose)) {
        setTxtProgressBar(pb, 100)
        close(pb)
        cat("\n\n")  # Add newlines after progress bar
        cat("====== Retrieved Information ======\n")
        cat("-----------------------------------\n")
        cat(" URL: \n", set_api_url, "\n")
        cat(" Date Range: ", as.character(transformed_date_meeting(start_date)),
            " to ", as.character(transformed_date_meeting(end_date)), "\n")
        cat(" Total Meetings: ", nrow(df), "\n")
        cat("===================================\n")
      }

      list_data <- list("title" = "the meeting records of cross-caucus session",
                        "query_time" = Sys.time(),
                        "retrieved_number" = nrow(df),
                        "start_date_ad" = transformed_date_meeting(start_date),
                        "end_date_ad" = transformed_date_meeting(end_date),
                        "start_date" = start_date,
                        "end_date" = end_date,
                        "url" = set_api_url,
                        "variable_names" = colnames(df),
                        "manual_info" = "https://data.ly.gov.tw/getds.action?id=8",
                        "data" = df)
      return(list_data)
    },
    error = function(error_message) {
      if(isTRUE(verbose)) {
        close(pb)
        cat("\n")
      }
      message(error_message)
    }
  )
}


#' @title The Video Information of Meetings and Committees
#'
#' @description
#' Retrieves video records and information of legislative meetings and committee sessions,
#' including speech segments, meeting details, and video URLs. Data is available in both
#' JSON and CSV formats from the historical and current official datasets.
#'
#' @param term numeric or NULL. Legislative term number (e.g., 10).
#' Historical coverage varies by dataset. Default is NULL.
#'
#' @param session_period numeric or NULL. Session period number (1-8).
#' Default is NULL.
#'
#' @param start_date character. Must be formatted in ROC calendar with forward slashes
#' between year, month and day, e.g., "110/10/01".
#'
#' @param end_date character. Must be formatted in ROC calendar with forward slashes
#' between year, month and day, e.g., "110/10/30".
#'
#' @param verbose logical. Whether to display download progress and detailed information.
#' Default is TRUE.
#'
#' @param format character. Data format to retrieve, either "json" or "csv".
#' Default is "json".
#'
#' @return A list containing:
#' \describe{
#'   \item{`title`}{speech video records}
#'   \item{`query_time`}{query timestamp}
#'   \item{`retrieved_number`}{number of videos retrieved}
#'   \item{`term`}{queried legislative term}
#'   \item{`session_period`}{queried session period}
#'   \item{`start_date`}{start date in ROC calendar}
#'   \item{`end_date`}{end date in ROC calendar}
#'   \item{`format`}{requested API data format ("json" or "csv")}
#'   \item{`url`}{retrieved API or official CSV archive URL}
#'   \item{`api_url`}{original API URL, included only when an archive is used}
#'   \item{`variable_names`}{variables in the tibble dataframe}
#'   \item{`manual_info`}{official manual URL}
#'   \item{`data`}{a tibble dataframe containing:
#'     \describe{
#'       \item{`term`}{Term number}
#'       \item{`sessionPeriod`}{Session period}
#'       \item{`meetingDate`}{Meeting date (Gregorian year)}
#'       \item{`meetingTime`}{Meeting time}
#'       \item{`meetingTypeName`}{Organizing unit}
#'       \item{`meetingName`}{Meeting name}
#'       \item{`meetingContent`}{Meeting subject}
#'       \item{`legislatorName`}{Legislator's name}
#'       \item{`areaName`}{Represented area}
#'       \item{`speechStartTime`}{Speech start time}
#'       \item{`speechEndTime`}{Speech end time}
#'       \item{`speechRecordUrl`}{Speech record URL}
#'       \item{`videoLength`}{Video length}
#'       \item{`videoUrl`}{Video URL}
#'       \item{`selectTerm`}{Term/session filtering criteria}
#'     }
#'   }
#' }
#'
#' @importFrom attempt stop_if_all
#' @importFrom jsonlite fromJSON
#' @importFrom withr with_options
#' @importFrom readr read_csv
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Query video information in JSON format
#' videos <- get_speech_video(
#'   term = 11,
#'   session_period = 2,
#'   start_date = "113/10/01",
#'   end_date = "113/10/30"
#' )
#'
#' # Query in CSV format
#' videos_csv <- get_speech_video(
#'   term = 11,
#'   session_period = 2,
#'   start_date = "113/10/01",
#'   end_date = "113/10/30",
#'   format = "csv"
#' )
#'
#' # Query without specifying term/session
#' videos <- get_speech_video(
#'   start_date = "113/10/01",
#'   end_date = "113/10/30"
#' )
#' }
#'
#' @details
#' The function retrieves video information from legislative meetings and committee
#' sessions. Earlier queries use the historical dataset (ID 148); queries from
#' the 10th term, 5th session onwards use the current dataset (ID 421).
#' The date parameters must use the ROC calendar format with forward slashes.
#' Data can be retrieved in either JSON or CSV format.
#' Explicit term/session filters select the dataset when possible. Otherwise,
#' dates select the dataset using the start of the 10th term, 5th session
#' (111/02/25, or 2022-02-25). Ranges spanning that boundary without sufficient
#' term/session filters must be split into two calls at that date, so no archive
#' is silently omitted. Original date parameters and returned columns are preserved.
#' When the historical API returns a genuinely empty result and both term and
#' session are specified, the function checks the official index for that exact
#' term/session CSV archive. Archive rows are filtered to the requested inclusive
#' dates. The requested `format` is retained, `url` identifies the actual CSV,
#' and `api_url` identifies the empty API query. Archive download, schema, and
#' date errors are reported explicitly; API failures or malformed responses do not trigger
#' archive retrieval. Unscoped queries do not download all historical archives.
#'
#' @note
#' For more details about the data variables and API information,
#' use `get_variable_info("get_speech_video")` or visit:
#' \url{https://data.ly.gov.tw/getds.action?id=148} (historical) or
#' \url{https://data.ly.gov.tw/getds.action?id=421} (current).
#' The 10th term session dates are listed at
#' \url{https://npl.ly.gov.tw/do/www/appDate?status=0&expire=10&startYear=0}.
#'
#' @seealso
#' * `get_variable_info("get_speech_video")`
#' * Example API URL: \url{https://data.ly.gov.tw/odw/ID421Action.action?term=11&sessionPeriod=2&meetingDateS=113/10/01&meetingDateE=113/10/30&meetingTime=&legislatorName=&fileType=csv}
#'
#'@encoding UTF-8
get_speech_video <- function(term = NULL,
                             session_period = NULL,
                             start_date = NULL,
                             end_date = NULL,
                             verbose = TRUE,
                             format = "json") {
  format <- match.arg(format, c("json", "csv"))
  if (is.null(start_date) || is.null(end_date)) {
    stop("Both start_date and end_date must be provided", call. = FALSE)
  }
  .ly_api_number(term, "term", optional = TRUE)
  .ly_api_number(session_period, "session_period", optional = TRUE)
  if (!is.null(session_period) && session_period > 8) {
    stop("session_period must be between 1 and 8", call. = FALSE)
  }
  parse_date <- function(value, name) {
    if (!is.character(value) || length(value) != 1L || is.na(value) ||
        !grepl("^\\d{3}/\\d{2}/\\d{2}$", value)) {
      stop(name, " must be a valid ROC date in YYY/MM/DD format", call. = FALSE)
    }
    iso <- sprintf("%04d-%s", as.integer(substr(value, 1L, 3L)) + 1911L,
                   gsub("/", "-", substr(value, 5L, 10L), fixed = TRUE))
    date <- as.Date(iso, format = "%Y-%m-%d")
    if (is.na(date) || format(date, "%Y-%m-%d") != iso) {
      stop(name, " must be a valid ROC date in YYY/MM/DD format", call. = FALSE)
    }
    date
  }
  start_ad <- parse_date(start_date, "start_date")
  end_ad <- parse_date(end_date, "end_date")
  if (start_ad > end_ad) stop("start_date must not be later than end_date", call. = FALSE)

  # ID 421 replaces ID 148 from term 10/session 5. Choose one complete archive
  # rather than silently omitting records from an ambiguous cross-archive range.
  if (!is.null(term) && term > 10) {
    dataset <- 421L
  } else if (!is.null(term) && (term < 10 || !is.null(session_period))) {
    dataset <- if (term < 10 || session_period < 5) 148L else 421L
  } else {
    boundary <- as.Date("2022-02-25")
    if (end_ad < boundary) {
      dataset <- 148L
    } else if (start_ad >= boundary) {
      dataset <- 421L
    } else {
      stop("Date range spans both speech-video datasets. Split the query before/at ",
           "111/02/25 or supply an explicit term and session_period.", call. = FALSE)
    }
  }
  check_internet()

  if(isTRUE(verbose)) {
    cat("\nInput Format Information:\n")
    cat("------------------------\n")
    cat("Term: Must be numeric (e.g., 8, 9, 10)\n")
    cat("Session Period: Must be numeric (1-8)\n")
    cat("Date Format: YYY/MM/DD (ROC calendar)\n")
    cat("Example: 110/10/01\n")
    cat("------------------------\n\n")
    cat("Downloading speech video data...\n")
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
  }

  # Input data validation
  if(!is.null(term)) {
    term_str <- sprintf("%02d", as.numeric(term))
  } else {
    term_str <- ""
  }

  if(!is.null(session_period)) {
    session_str <- sprintf("%02d", as.numeric(session_period))
  } else {
    session_str <- ""
  }

  # The replacement dataset stores unpadded session values (e.g., 2, not 02).
  # Keep the public metadata format stable while using its actual query format.
  query_term <- if (dataset == 421L && !is.null(term)) as.character(term) else term_str
  query_session <- if (dataset == 421L && !is.null(session_period)) as.character(session_period) else session_str

  # Update progress bar to 20%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 20)

  # Construct API URL
  set_api_url <- paste0("https://data.ly.gov.tw/odw/ID", dataset, "Action.action?",
                        "term=", query_term,
                        "&sessionPeriod=", query_session,
                        "&meetingDateS=", start_date,
                        "&meetingDateE=", end_date,
                        "&meetingTime=&legislatorName=&fileType=", format)
  source_url <- set_api_url
  used_archive <- FALSE
  archive_fields <- c("term", "sessionPeriod", "meetingDate", "meetingTime",
                      "meetingTypeName", "meetingName", "meetingContent",
                      "legislatorName", "areaName", "speechStartTime",
                      "speechEndTime", "speechRecordUrl", "videoLength",
                      "videoUrl", "selectTerm")

  # Update progress bar to 40%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 40)

  tryCatch(
    {
      # Update progress bar to 60%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 60)

      primary_empty <- FALSE
      if(format == "json") {
        response <- try({
          json_df <- jsonlite::fromJSON(set_api_url)
          .ly_api_check_data(json_df)
          records <- json_df$dataList
          valid_array <- is.data.frame(records) ||
            (is.list(records) && is.null(names(records)) &&
               all(vapply(records, function(record) {
                 is.list(record) && !is.null(names(record))
               }, logical(1))))
          if (!is.null(records) && !valid_array) {
            stop("Invalid speech API dataList: expected an array of records.", call. = FALSE)
          }
          primary_empty <- is.list(records) && !is.data.frame(records) &&
            length(records) == 0L && is.null(names(records))
          if(!is.null(json_df$dataList)) {
            df <- tibble::as_tibble(json_df$dataList)
          } else {
            df <- tibble::tibble()
          }
        }, silent = TRUE)
      } else {
        response <- try({
          df <- readr::read_csv(set_api_url, show_col_types = FALSE)
          primary_empty <- is.data.frame(df) && nrow(df) == 0L &&
            all(archive_fields %in% names(df))
        }, silent = TRUE)
      }
      if (inherits(response, "try-error")) stop(attr(response, "condition"))

      if (dataset == 148L && primary_empty &&
          !is.null(term) && !is.null(session_period)) {
        archive <- .ly_official_archive(148L, term, session_period, archive_fields)
        if (!is.null(archive)) {
          df <- archive$data
          raw_dates <- as.character(df$meetingDate)
          dates <- as.Date(raw_dates, format = "%Y-%m-%d")
          if (anyNA(dates) || any(format(dates, "%Y-%m-%d") != raw_dates)) {
            .ly_archive_error("Speech archive contains invalid meetingDate values.")
          }
          keep <- as.numeric(df$term) == term &
            as.numeric(df$sessionPeriod) == session_period &
            dates >= start_ad & dates <= end_ad
          df <- df[keep, , drop = FALSE]
          source_url <- archive$url
          used_archive <- TRUE
        }
      }

      # Update progress bar to 80%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 80)

      # Data validation
      if(nrow(df) == 0) {
        if(isTRUE(verbose)) {
          setTxtProgressBar(pb, 100)
          close(pb)
          cat("\n\n")
          cat("====== Query Result ======\n")
          cat("-------------------------\n")
          cat("No records found. Please check:\n")
          cat("1. Date format (YYY/MM/DD)\n")
          cat("2. Term and session period\n")
          cat("3. Data availability\n")
          cat("-------------------------\n")
        }
        return(NULL)
      }

      # Update progress bar to 100%
      if(isTRUE(verbose)) {
        setTxtProgressBar(pb, 100)
        close(pb)
        cat("\n\n")
        cat("====== Retrieved Information ======\n")
        cat("-----------------------------------\n")
        cat(" Retrieved URL: \n", source_url, "\n")
        cat(" Term: ", term_str, "\n")
        if(!is.null(session_period)) {
          cat(" Session Period: ", session_period, "\n")
        }
        cat(" Date Range: ", start_date, " to ", end_date, "\n")
        cat(" Total Videos: ", nrow(df), "\n")
        cat(" Format: ", toupper(format), "\n")
        cat("===================================\n")
      }

      # Return data
      list_data <- list(
        "title" = "speech video records",
        "query_time" = Sys.time(),
        "retrieved_number" = nrow(df),
        "term" = term_str,
        "session_period" = session_str,
        "start_date" = start_date,
        "end_date" = end_date,
        "format" = format,
        "url" = source_url,
        "variable_names" = colnames(df),
        "manual_info" = paste0("https://data.ly.gov.tw/getds.action?id=", dataset),
        "data" = df
      )
      if (used_archive) list_data$api_url <- set_api_url
      return(list_data)
    },
    error = function(error_message) {
      if(isTRUE(verbose)) {
        close(pb)
        cat("\nError occurred:\n")
        cat(as.character(error_message), "\n")
      }
      if (inherits(error_message, "legisTaiwan_archive_error")) stop(error_message)
      return(NULL)
    }
  )
}


#' The Records of National Public Debates
#'
#' @param term numeric or NULL. The default is set to 10. Legislative term number
#' (e.g., 10). Data is officially available from the 8th term onwards, but
#' testing shows data starts from the 10th term.
#'
#' @param session_period numeric or NULL. Session period number (1-8). Default is NULL.
#' Use `review_session_info()` to see available session periods in ROC calendar.
#'
#' @param verbose logical. Whether to display download progress and detailed information.
#' Default is TRUE.
#'
#' @return A list containing:
#' \describe{
#'   \item{`title`}{public debates records}
#'   \item{`query_time`}{query timestamp}
#'   \item{`retrieved_number`}{number of records retrieved}
#'   \item{`retrieved_term`}{queried legislative term}
#'   \item{`url`}{retrieved API URL}
#'   \item{`variable_names`}{variables in the tibble dataframe}
#'   \item{`manual_info`}{official manual URL or use get_variable_info("get_public_debates")}
#'   \item{`data`}{a tibble dataframe containing:
#'     \describe{
#'       \item{`term`}{Term number}
#'       \item{`sessionPeriod`}{Session period}
#'       \item{`sessionTimes`}{Session times}
#'       \item{`meetingTimes`}{Extraordinary session times}
#'       \item{`dateTimeDesc`}{Date/time description}
#'       \item{`meetingRoom`}{Meeting room}
#'       \item{`chairman`}{Chairperson}
#'       \item{`legislatorName`}{Legislator's name}
#'       \item{`speakType`}{Speech type (paper: written statement, speak: spoken)}
#'       \item{`content`}{Content}
#'       \item{`selectTerm`}{Term/session filtering criteria}
#'     }
#'   }
#' }
#'
#' @import utils
#' @importFrom attempt stop_if_all
#' @importFrom jsonlite fromJSON
#' @importFrom withr with_options
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Query public debates for term 10, session period 2
#' debates <- get_public_debates(term = 10, session_period = 2)
#'
#' # Query without specifying session period
#' debates <- get_public_debates(term = 10)
#' }
#' 
#' @details
#' The function retrieves records from the National Public Debates,
#' including both spoken and written opinions. While officially available from
#' the 8th legislative term, testing indicates data is only available from
#' the 10th term onwards.
#'
#' @note
#' For more details about the data variables and API information,
#' use `get_variable_info("get_public_debates")` or visit the API manual at
#' \url{https://data.ly.gov.tw/getds.action?id=7}.
#' Category: Provides National Public Debate records from the gazette,
#' including written opinions. Officially available from the 8th term, 1st
#' session, onwards, but testing shows data only starts from the 10th term.
#'
#' @seealso
#' * `get_variable_info("get_public_debates")`
#' * `review_session_info()`
#' * For ROC calendar information: \url{https://en.wikipedia.org/wiki/Republic_of_China_calendar}
#'
#' @encoding UTF-8
get_public_debates <- function(term = NULL, session_period = NULL, verbose = TRUE) {
  check_internet()

  if(isTRUE(verbose)) {
    cat("\nInput Format Information:\n")
    cat("------------------------\n")
    cat("Term: Must be numeric (e.g., 8, 9, 10)\n")
    cat("Session Period: Must be numeric (1-8)\n")
    cat("------------------------\n\n")
    cat("Downloading public debates data...\n")
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
  }

  # Update progress bar to 20%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 20)

  if (is.null(term)) {
    set_api_url <- paste("https://data.ly.gov.tw/odw/ID7Action.action?term=",
                         term, "&sessionPeriod=",
                         "&sessionTimes=&meetingTimes=&legislatorName=&speakType=&fileType=json",
                         sep = "")
    message(" term is not defined...\n You are now requesting full data from the API. Please make sure your connectivity is stable until its completion.\n")
  } else {
    attempt::stop_if_all(term, is.character, msg = "\nPlease use numeric format only.")
    if (length(term) == 1) {
      term <- sprintf("%02d", as.numeric(term))
    } else if (length(term) > 1) {
      if(isTRUE(verbose)) close(pb)
      term <- paste(sprintf("%02d", as.numeric(term)), collapse = "&")
      message("The API is unable to query multiple terms and the retrieved data might not be complete.")
    }
  }

  # Update progress bar to 40%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 40)

  set_api_url <- paste("https://data.ly.gov.tw/odw/ID7Action.action?term=",
                       term, "&sessionPeriod=",
                       sprintf("%02d", as.numeric(session_period)),
                       "&sessionTimes=&meetingTimes=&legislatorName=&speakType=&fileType=json",
                       sep = "")

  tryCatch(
    {
      # Update progress bar to 60%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 60)

      with_options(list(timeout = max(1000, getOption("timeout"))),{
        json_df <- jsonlite::fromJSON(set_api_url)
      })

      # Update progress bar to 80%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 80)

      df <- tibble::as_tibble(json_df$dataList)
      attempt::stop_if_all(nrow(df) == 0, isTRUE, msg = "The query is unavailable.")

      # Update progress bar to 100%
      if(isTRUE(verbose)) {
        setTxtProgressBar(pb, 100)
        close(pb)
        cat("\n\n")  # Add newlines after progress bar
        cat("====== Retrieved Information ======\n")
        cat("-----------------------------------\n")
        cat(" Retrieved URL: \n", set_api_url, "\n")
        cat(" Term: ", term, "\n")
        if(!is.null(session_period)) {
          cat(" Session Period: ", session_period, "\n")
        }
        cat(" Total Records: ", nrow(df), "\n")
        if("legislatorName" %in% colnames(df)) {
          unique_legislators <- length(unique(df$legislatorName))
          cat(" Unique Legislators: ", unique_legislators, "\n")
        }
        cat("===================================\n")
      }

      list_data <- list(
        "title" = "public debates records",
        "query_time" = Sys.time(),
        "retrieved_number" = nrow(df),
        "retrieved_term" = term,
        "url" = set_api_url,
        "variable_names" = colnames(df),
        "manual_info" = "https://data.ly.gov.tw/getds.action?id=7",
        "data" = df
      )
      return(list_data)
    },
    error = function(error_message) {
      if(isTRUE(verbose)) {
        close(pb)
        cat("\n")
      }
      message(error_message)
    }
  )
}

#' The Records of Reviewed Items in the Committees
#'
#'@author David Yen-Chieh Liao
#'
#'@param term numeric or NULL. Data is available from the 10th term.
#'The default is set to 10. Provides agenda items reviewed in committee meetings
#'(from the 10th term, 1st session onwards).
#'
#'@param session_period integer, numeric or NULL.
#'`review_session_info()` provides each session period's available options based on the
#' Minguo (Taiwan) calendar.
#'
#'@param verbose logical. This indicates whether `get_committee_record` should
#'print a detailed output during data retrieval. Default is TRUE.
#'
#'@return A list containing:
#'    \item{`title`}{Records of agenda items reviewed in committees}
#'    \item{`query_time`}{Time of query}
#'    \item{`retrieved_number`}{Total number of observations}
#'    \item{`retrieved_term`}{Queried term}
#'    \item{`url`}{Actual JSON or official CSV data source}
#'    \item{`api_url`}{Original JSON query, included only when an archive was used}
#'    \item{`variable_names`}{Variables of the tibble dataframe}
#'    \item{`manual_info`}{Official manual, \url{https://data.ly.gov.tw/getds.action?id=46}; or use get_variable_info("get_committee_record")}
#'    \item{`data`}{A tibble dataframe with variables:
#'      \describe{
#'                \item{`term`}{Term number}
#'                \item{`sessionPeriod`}{Session}
#'                \item{`meetingNo`}{Meeting number}
#'                \item{`billNo`}{Bill number}
#'                \item{`billName`}{Bill name}
#'                \item{`docUrl`}{Related document URL}
#'                \item{`selectTerm`}{Term selection filter}
#'                }
#'              }
#'
#'@import utils
#'@importFrom attempt stop_if_all
#'@importFrom jsonlite fromJSON
#'@importFrom withr with_options
#'
#'@export
#'
#'@examples
#' \dontrun{
#' ## Query the committee record by term and session period.
#'get_committee_record(term = 10, session_period = 1)
#' }
#'
#'@details `get_committee_record` provides a list which includes `title`,
#'`query_time`, `retrieved_number`, `retrieved_term`, `url`, `variable_names`,
#' `manual_info`, and `data`.
#' When the JSON endpoint returns an empty array and one term and session are
#' explicitly specified, the function checks the official dataset's usage page
#' for that exact CSV archive. It does not guess download URLs or combine
#' multipart archives. The archive is checked for schema, parsing and scope
#' errors. `url` identifies the actual data source; `api_url` is included only
#' when an archive was used, preserving the original JSON query as provenance.
#'
#'@note
#' To access the user manual and more information about the data frame's variables,
#' please refer to `get_variable_info("get_committee_record")` or check the API manual at
#' \url{https://data.ly.gov.tw/getds.action?id=46}.
#' This provides agenda items reviewed in committee meetings (from the 10th term, 1st session onwards).
#'
#'@seealso
#'`get_variable_info("get_committee_record")`, `review_session_info()`
#'
#' @encoding UTF-8
get_committee_record <- function(term = 10, session_period = NULL, verbose = TRUE) {
  archive_term <- term
  archive_session <- session_period
  single_number <- function(value) {
    is.numeric(value) && !is.complex(value) && length(value) == 1L &&
      !is.na(value) && is.finite(value) && value > 0 && value == floor(value)
  }
  can_use_archive <- single_number(term) && single_number(session_period) && session_period <= 8
  check_internet()

  if(isTRUE(verbose)) {
    cat("\nInput Format Information:\n")
    cat("------------------------\n")
    cat("Term: Must be numeric (e.g., 8, 9, 10)\n")
    cat("Session Period: Must be numeric (1-8)\n")
    cat("------------------------\n\n")
    cat("Downloading committee records data...\n")
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
  }

  # Update progress bar to 20%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 20)

  if (is.null(term)) {
    set_api_url <- paste("https://data.ly.gov.tw/odw/ID46Action.action?term=",
                         term, "&sessionPeriod=",
                         "&sessionTimes=01&meetingTimes=&fileType=json", sep = "")
    message(" term is not defined...\n You are now requesting full data from the API. Please make sure your connectivity is stable until its completion.\n")
  } else {
    attempt::stop_if_all(term, is.character, msg = "use numeric format only.")
    if (length(term) == 1) {
      term <- sprintf("%02d", as.numeric(term))
    } else if (length(term) > 1) {
      if(isTRUE(verbose)) close(pb)
      term <- paste(sprintf("%02d", as.numeric(term)), collapse = "&")
      message("The API is unable to query multiple terms and the retrieved data might not be complete.")
    }
  }

  # Update progress bar to 40%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 40)

  set_api_url <- paste("https://data.ly.gov.tw/odw/ID46Action.action?term=",
                       term,
                       "&sessionPeriod=", sprintf("%02d", as.numeric(session_period)),
                       "&sessionTimes=01&meetingTimes=&fileType=json", sep = "")

  tryCatch(
    {
      # Update progress bar to 60%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 60)

      with_options(list(timeout = max(1000, getOption("timeout"))),{
        json_df <- jsonlite::fromJSON(set_api_url)
      })

      # Update progress bar to 80%
      if(isTRUE(verbose)) setTxtProgressBar(pb, 80)

      if (!is.list(json_df) || !"dataList" %in% names(json_df) ||
          is.null(json_df$dataList) ||
          !(is.data.frame(json_df$dataList) ||
            (is.list(json_df$dataList) && length(json_df$dataList) == 0L &&
             is.null(names(json_df$dataList))))) {
        stop("Invalid committee response: expected dataList array.", call. = FALSE)
      }
      .ly_api_check_data(json_df)
      df <- tibble::as_tibble(json_df$dataList)
      source_url <- set_api_url
      api_url <- NULL
      if (nrow(df) == 0L && can_use_archive) {
        archive <- .ly_official_archive(46, archive_term, archive_session,
          c("term", "sessionPeriod", "meetingNo", "billNo", "billName", "docUrl", "selectTerm"))
        if (!is.null(archive)) {
          df <- archive$data
          source_url <- archive$url
          api_url <- set_api_url
        }
      }
      attempt::stop_if_all(nrow(df) == 0, isTRUE, msg = "The query is unavailable.")

      # Update progress bar to 100%
      if(isTRUE(verbose)) {
        setTxtProgressBar(pb, 100)
        close(pb)
        cat("\n\n")  # Add newlines after progress bar
        cat("====== Retrieved Information ======\n")
        cat("-----------------------------------\n")
        cat(" Retrieved URL: \n", source_url, "\n")
        cat(" Term: ", term, "\n")
        if(!is.null(session_period)) {
          cat(" Session Period: ", session_period, "\n")
        }
        cat(" Total Records: ", nrow(df), "\n")

        if("committee" %in% colnames(df)) {
          committee_counts <- table(df$committee)
          cat("\nCommittee Distribution:\n")
          for(comm in names(committee_counts)) {
            cat(sprintf(" %s: %d\n", comm, committee_counts[comm]))
          }
        }
        cat("===================================\n")
      }

      list_data <- list(
        "title" = "the records of reviewed items in the committees",
        "query_time" = Sys.time(),
        "retrieved_number" = nrow(df),
        "retrieved_term" = term,
        "url" = source_url,
        "variable_names" = colnames(df),
        "manual_info" = "https://data.ly.gov.tw/getds.action?id=46",
        "data" = df
      )
      if (!is.null(api_url)) list_data$api_url <- api_url
      return(list_data)
    },
    error = function(error_message) {
      if(isTRUE(verbose)) {
        close(pb)
        cat("\n")
      }
      if (inherits(error_message, "legisTaiwan_archive_error")) stop(error_message)
      message(error_message)
    }
  )
}
