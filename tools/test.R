# Run from the repository root: Rscript tools/test.R [output-directory] [seed]
args <- commandArgs(trailingOnly = TRUE)
output_dir <- if (length(args) >= 1L) args[[1L]] else "test-results"
seed <- if (length(args) >= 2L) suppressWarnings(as.numeric(args[[2L]])) else 20261214L
if (length(seed) != 1L || is.na(seed) || !is.finite(seed) ||
    seed < 0 || seed != floor(seed) || seed > .Machine$integer.max) {
  stop("Seed must be a non-negative integer.")
}
if (!file.exists("DESCRIPTION") || read.dcf("DESCRIPTION")[1L, "Package"] != "legisTaiwan") {
  stop("Run this script from the legisTaiwan repository root.", call. = FALSE)
}
if (!requireNamespace("testthat", quietly = TRUE)) stop("Install testthat before running tests.")
if (utils::packageVersion("testthat") < "3.2.0") stop("testthat >= 3.2.0 is required.")

contains_test <- function(expr) {
  if (missing(expr)) return(FALSE)
  if (!is.call(expr) && !is.expression(expr)) return(FALSE)
  if (is.call(expr) && paste(deparse(expr[[1L]]), collapse = "") %in%
      c("test_that", "testthat::test_that")) return(TRUE)
  any(vapply(as.list(expr), contains_test, logical(1)))
}
scripts <- list.files("tests/testthat", pattern = "[.][rR]$", full.names = TRUE)
declares_tests <- vapply(scripts, function(path) contains_test(parse(path)), logical(1))
collected <- grepl("^test.*[.][rR]$", basename(scripts))
if (any(declares_tests & !collected)) {
  stop("Uncollected test scripts: ", paste(scripts[declares_tests & !collected], collapse = ", "))
}
if (!any(declares_tests & collected)) stop("No test scripts were discovered.")

Sys.setenv(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "false")
options(legisTaiwan.startup.message = FALSE)
set.seed(seed)
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
output_dir <- normalizePath(output_dir, mustWork = TRUE)
reporter <- testthat::MultiReporter$new(list(
  testthat::SummaryReporter$new(),
  testthat::JunitReporter$new(file = file.path(output_dir, "junit.xml"))
))
run_args <- list(path = ".", reporter = reporter, stop_on_failure = FALSE, stop_on_warning = FALSE)
# Older supported testthat releases use the default file order.
shuffle_supported <- "shuffle" %in% names(formals(testthat::test_dir))
if (shuffle_supported) run_args$shuffle <- TRUE
boundaries <- function() list(
  GET = httr::GET, json = jsonlite::fromJSON, csv = readr::read_csv,
  xml = xml2::read_html, html = rvest::read_html,
  fetch = curl::curl_fetch_memory, internet = curl::has_internet
)
before_boundaries <- boundaries()
before_tz <- Sys.getenv("TZ", unset = NA_character_)
before_lc_all <- Sys.getenv("LC_ALL", unset = NA_character_)
before_locale <- Sys.getlocale()
before_lifecycle <- getOption("lifecycle_verbosity")
before_directory <- getwd()
results <- do.call(testthat::test_local, run_args)
table <- as.data.frame(results)
saveRDS(results, file.path(output_dir, "results.rds"))
utils::write.csv(table[, c("file", "test", "nb", "failed", "skipped", "error", "warning", "passed")],
                 file.path(output_dir, "results.csv"), row.names = FALSE)
summary <- c(
  paste("testthat:", utils::packageVersion("testthat")),
  paste("Discovered test scripts:", sum(collected)),
  paste("Seed:", seed, "| Shuffled test order:", shuffle_supported),
  sprintf("PASS=%d FAIL=%d ERROR_TESTS=%d WARN=%d SKIP=%d", sum(table$passed),
          sum(table$failed), sum(table$error), sum(table$warning), sum(table$skipped))
)
state_restored <- identical(boundaries(), before_boundaries) &&
  identical(Sys.getenv("TZ", unset = NA_character_), before_tz) &&
  identical(Sys.getenv("LC_ALL", unset = NA_character_), before_lc_all) &&
  identical(Sys.getlocale(), before_locale) &&
  identical(getOption("lifecycle_verbosity"), before_lifecycle) &&
  identical(getwd(), before_directory)
summary <- c(summary, paste("HTTP bindings, locale, timezone, options and working directory restored:", state_restored))
writeLines(summary, file.path(output_dir, "summary.txt"))
cat(paste(summary, collapse = "\n"), "\n")
if (!state_restored || nrow(table) == 0L || any(table$failed > 0 | table$error | table$warning > 0)) {
  stop("testthat validation failed; see the saved reports.", call. = FALSE)
}
