#' The Records of Parliamentary Questions
#'
#' @author Yen-Chieh Liao (davidycliao@@gmail.com)
#'
#' @description
#' Provides access to the records of parliamentary questions through
#' the Legislative Yuan's V1 API interface.
#'
#' @param term numeric or NULL. The default is set to NULL.
#'
#' @param session_period integer, numeric or NULL. Available
#' options for the session is: 1, 2, 3, 4, 5, 6, 7, and 8. The default is NULL.
#' `review_session_info()` generates each session period available option period
#' in Minguo (Taiwan) calendar.
#'
#' @param verbose logical, indicates whether `get_parlquestions` should print out
#' detailed output when retrieving the data. The default is TRUE.
#'
#' @return A list containing:
#'   \describe{
#'     \item{`title`}{the records of parliamentary questions}
#'     \item{`query_time`}{the queried time}
#'     \item{`retrieved_number`}{the total number of observations}
#'     \item{`retrieved_term`}{the queried term}
#'     \item{`url`}{the retrieved json url}
#'     \item{`variable_names`}{the variables of the tibble dataframe}
#'     \item{`manual_info`}{the offical manual from \url{https://data.ly.gov.tw/getds.action?id=6}, or use get_variable_info("get_parlquestions")}
#'     \item{`data`}{a tibble dataframe, whose variables include:
#'       \describe{
#'         \item{`term`}{Term number}
#'         \item{`sessionPeriod`}{Session period}
#'         \item{`sessionTimes`}{Session times}
#'         \item{`item`}{Item}
#'         \item{`selectTerm`}{Term/session filtering criteria}
#'       }
#'     }
#'   }
#'
#' @importFrom attempt stop_if_all
#' @importFrom jsonlite fromJSON
#' @importFrom withr with_options
#' @export
#'
#' @examples
#' \dontrun{
#' term10 <- get_parlquestions(term = 10, session_period = 1)
#' term10
#' }
#'
#' @details `get_parlquestions` produces a list, which contains `title`,
#' `query_time`, `retrieved_number`, `retrieved_term`, `url`, `variable_names`,
#' `manual_info`, and `data`.
#'
#' @note To retrieve the user manual and more information about variable of the data
#' frame, please use `get_variable_info("get_parlquestions")`
#' or visit the API manual at \url{https://data.ly.gov.tw/getds.action?id=6}.
#' Category: Provides records of legislators' questions from the meeting agenda
#' The current official dataset lists availability from the 10th term,
#' 1st session onwards.
#'
#' @seealso `get_variable_info("get_parlquestions")`
#'
#' @encoding UTF-8
get_parlquestions <- function(term = NULL, session_period = NULL, verbose = TRUE) {
  check_internet()

  # check term first and display a message
  if (is.null(term)) {
    message("\nTerm is not defined...\nRequesting full data from the API. Please ensure stable connectivity.\n")
  }

  # initialize progress display
  if(isTRUE(verbose)) {
    cat("\nInput Format Information:\n")
    cat("------------------------\n")
    cat("Term: Must be numeric (e.g., 8, 9, 10)\n")
    cat("Session Period: Must be numeric (1-8)\n")
    cat("------------------------\n\n")
    cat("Downloading parliamentary questions data...\n")
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
  }

  # Update progress bar to 20%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 20)

  # construct the API URL
  if (is.null(term)) {
    set_api_url <- paste("https://data.ly.gov.tw/odw/ID6Action.action?term=", term,
                         "&sessionPeriod=",
                         "&sessionTimes=&item=&fileType=json", sep = "")
  } else {
    attempt::stop_if_all(term, is.character, msg = "Please use numeric format only.")
    if (length(term) == 1) {
      term <- sprintf("%02d", as.numeric(term))
    } else if (length(term) > 1) {
      if(isTRUE(verbose)) close(pb)
      term <- paste(sprintf("%02d", as.numeric(term)), collapse = "&")
      stop("API does not support multiple terms.")
    }
  }

  # Update progress bar to 40%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 40)

  set_api_url <- paste("https://data.ly.gov.tw/odw/ID6Action.action?term=", term,
                       "&sessionPeriod=",
                       sprintf("%02d", as.numeric(session_period)),
                       "&sessionTimes=&item=&fileType=json", sep = "")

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
      attempt::stop_if_all(nrow(df) == 0, isTRUE, msg = "Query returned no data.")

      # Update progress bar to 100% and show results
      if(isTRUE(verbose)) {
        setTxtProgressBar(pb, 100)
        close(pb)
        cat("\n\n")
        cat("====== Retrieved Information ======\n")
        cat("-----------------------------------\n")
        cat(" URL: \n", set_api_url, "\n")
        cat(" Term: ", term, "\n")
        if(!is.null(session_period)) {
          cat(" Session Period: ", session_period, "\n")
        }
        cat(" Total Questions: ", nrow(df), "\n")

        # Add session period distribution if available
        if("sessionPeriod" %in% colnames(df)) {
          session_counts <- table(df$sessionPeriod)
          cat("\nSession Distribution:\n")
          for(session in names(session_counts)) {
            cat(sprintf(" Session %s: %d\n", session, session_counts[session]))
          }
        }
        cat("===================================\n")
      }

      # return the result
      list_data <- list(
        "title" = "Parliamentary Questions Records",
        "query_time" = Sys.time(),
        "retrieved_number" = nrow(df),
        "retrieved_term" = term,
        "url" = set_api_url,
        "variable_names" = colnames(df),
        "manual_info" = "https://data.ly.gov.tw/getds.action?id=6",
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

#'The Records of Response to the Questions by the Executives
#'
#' @author Yen-Chieh Liao (davidycliao@@gmail.com)
#'
#' @description
#' Provides access to the records of parliamentary questions through
#' the Legislative Yuan's V1 API interface.
#'
#' @param term integer, numeric or NULL. The default is NULL. The data is only
#'available from 8th term.
#'
#' @param session_period integer, numeric or NULL. Available
#'options for the session is: 1, 2, 3, 4, 5, 6, 7, and 8. The default is set to NULL.
#'`review_session_info()` generates each session period  available option period
#' in Minguo (Taiwan) calendar.
#'
#' @param verbose logical, indicates whether `get_executive_response` should
#'print out detailed output when retrieving the data. The default is set to TRUE
#'
#' @return list contains: \describe{
#'    \item{`title`}{the records of the questions answered by the executives}
#'    \item{`query_time`}{the queried time}
#'    \item{`retrieved_number`}{the total number of observations}
#'    \item{`retrieved_term`}{the queried term}
#'    \item{`url`}{the retrieved json url}
#'    \item{`variable_names`}{the variables of the tibble dataframe}
#'    \item{`manual_info`}{the offical manual}
#'    \item{`data`}{a tibble dataframe, whose variables include:
#'      \describe{\item{`term`}{Term number}
#'                \item{`sessionPeriod`}{Session period}
#'                \item{`sessionTimes`}{Session times}
#'                \item{`meetingTimes`}{Extraordinary session times}
#'                \item{`eyNumber`}{Executive Yuan document reference number}
#'                \item{`lyNumber`}{Legislative Yuan document reference number}
#'                \item{`subject`}{Subject}
#'                \item{`content`}{Content}
#'                \item{`docUrl`}{Subject}
#'                \item{`item`}{File download location}
#'                \item{`item`}{File download location}
#'                \item{`selectTerm`}{Term/session filtering criteria}
#'                }
#'              }
#'      }
#'
#'@importFrom attempt stop_if_all
#'@importFrom jsonlite fromJSON
#'@importFrom withr with_options
#'@export
#'
#'@examples
#' \dontrun{
#' ## query the Executives' answered response by term and the session period.
#' term8 <- get_executive_response(term = 8, session_period = 1)
#' term8
#' }
#'@details **`get_executive_response`** produces a list, which contains `title`,
#'`query_time`, `retrieved_number`, `retrieved_term`, `url`, `variable_names`,
#' `manual_info` and `data`. To retrieve the user manual and more information, please
#' use `get_variable_info("get_executive_response")`.
#'
#'
#'#'@note To retrieve the user manual and more information about variable of the data
#' frame, please use `get_variable_info("get_executive_response")`
#' or visit the API manual at \url{https://data.ly.gov.tw/getds.action?id=2}.
#' Category: Provides records of the Executive Yuan's responses to legislators'
#' questions in the gazette (available from the 8th term, 1st session, onwards).
#'
#'@seealso
#'`get_variable_info("get_executive_response")`, `review_session_info()`
#'
#' @encoding UTF-8
get_executive_response <- function(term = NULL, session_period = NULL, verbose = TRUE) {
  check_internet()

  # check term first and display a message
  if (is.null(term)) {
    message("\nTerm is not defined...\nRequesting full data from the API. Please ensure stable connectivity.\n")
  }

  # initialize progress display
  if(isTRUE(verbose)) {
    cat("\nInput Format Information:\n")
    cat("------------------------\n")
    cat("Term: Must be numeric (e.g., 8, 9, 10, 11)\n")
    cat("Session Period: Must be numeric (1-8)\n")
    cat("------------------------\n\n")
    cat("Downloading executive response data...\n")
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
  }

  # Update progress bar to 20%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 20)

  # construct the API URL
  if (is.null(term)) {
    set_api_url <- paste("https://data.ly.gov.tw/odw/ID2Action.action?term=",
                         term, "&sessionPeriod=",
                         "&sessionTimes=&item=&fileType=json", sep = "")
  } else {
    attempt::stop_if_all(term, is.character, msg = "\nPlease use numeric format only.")
    if (length(term) == 1) {
      term <- sprintf("%02d", as.numeric(term))
    } else if (length(term) > 1) {
      if(isTRUE(verbose)) close(pb)
      term <- paste(sprintf("%02d", as.numeric(term)), collapse = "&")
      stop("API does not support multiple terms.")
    }
  }

  # Update progress bar to 40%
  if(isTRUE(verbose)) setTxtProgressBar(pb, 40)

  set_api_url <- paste("https://data.ly.gov.tw/odw/ID2Action.action?term=",
                       term, "&sessionPeriod=",
                       sprintf("%02d", as.numeric(session_period)),
                       "&sessionTimes=&item=&fileType=json", sep = "")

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
      attempt::stop_if_all(nrow(df) == 0, isTRUE, msg = "Query returned no data.")

      # Update progress bar to 100% and show results
      if(isTRUE(verbose)) {
        setTxtProgressBar(pb, 100)
        close(pb)
        cat("\n\n")
        cat("====== Retrieved Information ======\n")
        cat("-----------------------------------\n")
        cat(" URL: \n", set_api_url, "\n")
        cat(" Term: ", term, "\n")
        if(!is.null(session_period)) {
          cat(" Session Period: ", session_period, "\n")
        }
        cat(" Total Responses: ", nrow(df), "\n")

        # Add session period distribution if available
        if("sessionPeriod" %in% colnames(df)) {
          session_counts <- table(df$sessionPeriod)
          cat("\nSession Distribution:\n")
          for(session in names(session_counts)) {
            cat(sprintf(" Session %s: %d\n", session, session_counts[session]))
          }
        }
        cat("===================================\n")
      }

      # return the result
      list_data <- list(
        "title" = "Executive Response Records",
        "query_time" = Sys.time(),
        "retrieved_number" = nrow(df),
        "retrieved_term" = term,
        "url" = set_api_url,
        "variable_names" = colnames(df),
        "manual_info" = "https://data.ly.gov.tw/getds.action?id=2",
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
