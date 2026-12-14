# Run from the repository root: Rscript tools/coverage.R [output-directory] [minimum-percent]
args <- commandArgs(trailingOnly = TRUE)
output_dir <- if (length(args) >= 1L) args[[1L]] else "coverage"
minimum <- if (length(args) >= 2L) suppressWarnings(as.numeric(args[[2L]])) else 90
if (length(minimum) != 1L || is.na(minimum) || !is.finite(minimum) || minimum < 0 || minimum > 100) {
  stop("Minimum coverage must be a percentage between 0 and 100.", call. = FALSE)
}
if (!file.exists("DESCRIPTION") || read.dcf("DESCRIPTION")[1L, "Package"] != "legisTaiwan") {
  stop("Run this script from the legisTaiwan repository root.", call. = FALSE)
}
for (package in c("covr", "DT")) {
  if (!requireNamespace(package, quietly = TRUE)) {
    stop("Install the '", package, "' package before measuring coverage.", call. = FALSE)
  }
}

Sys.setenv(NOT_CRAN = "true", LEGISTAIWAN_LIVE_TESTS = "false")
options(legisTaiwan.startup.message = FALSE)
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
install_path <- file.path(Sys.getenv("RUNNER_TEMP", tempdir()), "legisTaiwan-coverage-library")
coverage <- covr::package_coverage(
  path = ".", type = "tests", quiet = FALSE, clean = FALSE,
  install_path = install_path
)
saveRDS(coverage, file.path(output_dir, "coverage.rds"))

lines <- covr::tally_coverage(coverage, by = "line")
files <- do.call(rbind, lapply(split(lines, lines$filename), function(data) {
  data.frame(file = data$filename[[1L]], covered = sum(data$value > 0),
             lines = nrow(data), percent = round(mean(data$value > 0) * 100, 2))
}))
utils::write.csv(files, file.path(output_dir, "files.csv"), row.names = FALSE)
utils::write.csv(lines[lines$value == 0, ], file.path(output_dir, "uncovered-lines.csv"), row.names = FALSE)
covr::to_cobertura(coverage, filename = file.path(output_dir, "cobertura.xml"))
covr::report(coverage, file = file.path(output_dir, "index.html"), browse = FALSE)

percent <- covr::percent_coverage(coverage)
summary <- c(
  sprintf("Line coverage: %.2f%% (minimum %.2f%%)", percent, minimum),
  "Measured from offline tests over all package R code; no coverage exclusions.",
  "", "| File | Covered lines | Total lines | Coverage |",
  "|---|---:|---:|---:|",
  sprintf("| %s | %d | %d | %.2f%% |", files$file, files$covered, files$lines, files$percent)
)
writeLines(summary, file.path(output_dir, "summary.md"))
summary_path <- Sys.getenv("GITHUB_STEP_SUMMARY")
if (nzchar(summary_path)) cat(paste(summary, collapse = "\n"), "\n", file = summary_path, append = TRUE)
cat(summary[[1L]], "\n")
print(files, row.names = FALSE)
if (percent < minimum) {
  stop(sprintf("Coverage %.2f%% is below the %.2f%% minimum.", percent, minimum), call. = FALSE)
}
