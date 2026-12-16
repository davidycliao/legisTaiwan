#' @title Fetch and Parse Legislative Yuan Committee Details, Jurisdiction and Codes
#'
#' @description
#' Retrieves detailed information about Legislative Yuan committees,
#' including their jurisdictions, responsibilities and assigned codes.
#' This function provides comprehensive access to committee structural data
#' and organizational details of Taiwan's Legislative Yuan.
#'
#' @details
#' This function fetches comprehensive committee information from the Legislative Yuan API,
#' providing committee codes, names, duties, jurisdictions and organizational structure.
#' The committees are categorized into three main types:
#' \itemize{
#'   \item Standing Committees: Permanent committees handling specific policy areas
#'   \item Special Committees: Committees formed for specific purposes or tasks
#'   \item Former Committee Names: Historical committee designations (used before
#'     Congressional reform)
#' }
#'
#' Committee codes and their corresponding names:
#' \itemize{
#'   \item 15: Interior Affairs Committee
#'   \item 16: Foreign and Overseas Chinese Affairs Committee
#'   \item 17: Science and Technology Committee
#'   \item 18: National Defense Committee
#'   \item 19: Economic Affairs Committee
#'   \item 20: Finance Committee
#'   \item 21: Budget and Final Accounts Committee
#'   \item 22: Education and Culture Committee
#'   \item 23: Transportation Committee
#'   \item 24: Judiciary Committee
#'   \item 25: Legal Affairs Committee
#'   \item 26: Social Welfare and Environmental Hygiene Committee
#'   \item 27: Procedure Committee
#'   \item 28: Discipline Committee
#'   \item 29: Constitutional Amendment Committee
#'   \item 30: Expenditure Review Committee
#'   \item 35: Foreign Affairs and National Defense Committee
#'   \item 36: Judiciary and Legal Affairs Committee
#' }
#'
#' @param page integer. Page number for pagination (default: 1)
#' @param per_page integer. Number of items per page (default: 20)
#' @param type NULL, a numeric category code, or a character category label.
#'   Codes are 1 (Standing Committee), 2 (Special Committee), and
#'   3 (Former Committee Names before Reform). The corresponding Chinese labels
#'   returned in the committee category column are also accepted. English labels
#'   are matched without regard to case; surrounding spaces are ignored.
#'   NULL retrieves all categories. Labels are converted to numeric API filters;
#'   returned committee category labels are unchanged.
#' @param code integer. Committee code number
#' @param show_progress logical. Whether to display progress bar (default: TRUE)
#'
#' @return A list containing:
#' \itemize{
#'   \item metadata - List of pagination info and applied filters, including:
#'     \itemize{
#'       \item total_records: Total number of committee records
#'       \item current_page: Current page number
#'       \item total_pages: Total number of pages
#'       \item per_page: Number of records per page
#'     }
#'   \item committees - Data frame of committee details including:
#'     \itemize{
#'       \item code: Committee identification number
#'       \item name: Committee name in Chinese
#'       \item type: Category of committee
#'       \item duties: Committee responsibilities and jurisdiction
#'       \item term_start: Starting legislative term of the committee
#'       \item term_end: Ending legislative term of the committee (if applicable)
#'     }
#' }
#'
#' @examples
#' \dontrun{
#' # Fetch all standing committees
#' committees <- get_ly_committees_type(type = "Standing Committee")
#'
#' # Get details for a specific committee by code
#' interior_committee <- get_ly_committees_type(code = 15)
#'
#' # Fetch multiple pages of committee data
#' all_committees <- get_ly_committees_type(page = 1, per_page = 50)
#' }
#'
#' @importFrom httr GET content status_code
#' @importFrom jsonlite fromJSON
#' @importFrom utils txtProgressBar setTxtProgressBar
#' @encoding UTF-8
#' @export
get_ly_committees_type <- function(
    page = 1,
    per_page = 20,
    type = NULL,          # Committee type
    code = NULL,          # Committee code
    show_progress = TRUE  # Show progress bar
) {

  if (!is.null(type)) {
    valid_type <- FALSE
    if (is.numeric(type) && !is.complex(type) && length(type) == 1L &&
        !is.na(type) && is.finite(type) && type %in% 1:3) {
      type <- as.integer(type)
      valid_type <- TRUE
    } else if (is.character(type) && length(type) == 1L && !is.na(type)) {
      labels <- c("\u5e38\u8a2d\u59d4\u54e1\u6703",
                  "\u7279\u7a2e\u59d4\u54e1\u6703",
                  "\u570b\u6703\u6539\u9769\u524d\u820a\u59d4\u54e1\u6703\u540d\u7a31",
                  "Standing Committee", "Standing Committees",
                  "Special Committee", "Special Committees",
                  "Former Committee Names", "Former Committee Names before Reform")
      codes <- c(1L, 2L, 3L, 1L, 1L, 2L, 2L, 3L, 3L)
      index <- match(tolower(trimws(type)), tolower(labels))
      if (!is.na(index)) {
        type <- codes[[index]]
        valid_type <- TRUE
      }
    }
    if (!valid_type) {
      stop("type must be NULL, a committee category label, or a numeric code 1, 2 or 3",
           call. = FALSE)
    }
  }

  # Initialize progress
  if(show_progress) {
    cat(sprintf("\nFetching committee data...\n"))
    pb <- txtProgressBar(min = 0, max = 100, style = 3)
    setTxtProgressBar(pb, 20)
  }

  # Base URL
  base_url <- "https://v2.ly.govapi.tw/committees"

  # Construct query parameters
  query_params <- list(
    page = page,
    limit = per_page,
    "\u59d4\u54e1\u6703\u985e\u5225" = type,
    "\u59d4\u54e1\u6703\u4ee3\u865f" = code
  )

  # Remove NULL values
  query_params <- query_params[!sapply(query_params, is.null)]

  # Update progress - API call
  if(show_progress) {
    setTxtProgressBar(pb, 40)
  }

  # Send GET request
  response <- httr::GET(
    base_url,
    query = query_params
  )

  # Check response status
  if (httr::status_code(response) != 200) {
    if(show_progress) close(pb)
    stop("API request failed with status code: ", httr::status_code(response))
  }

  # Update progress - parsing
  if(show_progress) {
    setTxtProgressBar(pb, 60)
  }

  # Parse response
  content <- httr::content(response, "text", encoding = "UTF-8")
  data <- tryCatch(
    .ly_api_check_data(jsonlite::fromJSON(content, simplifyVector = FALSE)),
    error = function(e) {
      if (show_progress) close(pb)
      stop(e)
    }
  )

  # Process metadata
  metadata <- list(
    total = data$total,
    total_page = data$total_page,
    current_page = data$page,
    per_page = data$limit,
    filters_used = query_params
  )

  # Update progress - data processing
  if(show_progress) {
    setTxtProgressBar(pb, 80)
  }

  # Process committees if available
  if (length(data$committees) > 0) {
    committees_df <- do.call(rbind, lapply(data$committees, function(committee) {
      data.frame(
        "\u4ee3\u865f" = committee[["\u59d4\u54e1\u6703\u4ee3\u865f"]],
        "\u540d\u7a31" = committee[["\u59d4\u54e1\u6703\u540d\u7a31"]],
        "\u8077\u638c" = committee[["\u59d4\u54e1\u6703\u8077\u638c"]],
        "\u985e\u5225" = committee[["\u59d4\u54e1\u6703\u985e\u5225:str"]],
        stringsAsFactors = FALSE
      )
    }))
  } else {
    committees_df <- data.frame(
      "\u4ee3\u865f" = integer(),
      "\u540d\u7a31" = character(),
      "\u8077\u638c" = character(),
      "\u985e\u5225" = character(),
      stringsAsFactors = FALSE
    )
  }

  # Update progress - complete
  if(show_progress) {
    setTxtProgressBar(pb, 100)
    close(pb)

    # Print summary
    cat("\n\n")
    cat("====== Retrieved Information ======\n")
    cat("-----------------------------------\n")
    cat(sprintf("Total Committees: %d\n", metadata$total))
    cat(sprintf("Page: %d of %d\n", metadata$current_page, metadata$total_page))
    cat(sprintf("Records per page: %d\n", metadata$per_page))

    if(nrow(committees_df) > 0) {
      # Add type distribution
      type_counts <- table(committees_df[["\u985e\u5225"]])
      cat("\nCommittee Type Distribution:\n")
      for(type_name in names(type_counts)) {
        cat(sprintf(" %s: %d\n", type_name, type_counts[type_name]))
      }

      # Add code distribution
      if(nrow(committees_df) > 0) {
        code_counts <- table(committees_df[["\u4ee3\u865f"]])
        cat("\nCommittee Code Distribution:\n")
        for(code in sort(as.numeric(names(code_counts)))) {
          committee_name <- committees_df[["\u540d\u7a31"]][committees_df[["\u4ee3\u865f"]] == code][1]
          cat(sprintf(" %d (%s): %d\n", code, committee_name, code_counts[as.character(code)]))
        }
      }
    }
    cat("===================================\n")
  }

  return(list(
    metadata = metadata,
    committees = committees_df
  ))
}
