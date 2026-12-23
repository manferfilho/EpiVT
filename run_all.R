# Runs the whole analysis. Open EpiVT.Rproj in RStudio (or start R in the folder that holds this file) and run:
#   source("run_all.R", encoding = "UTF-8")
# It can also be started from another folder with the full path of this file.
# Tables are written to output/ and figures to output/figures/. See README.md.
started_in <- getwd()
if (!file.exists(file.path("code", "functions.R"))) {
  this_file <- unlist(lapply(rev(as.list(sys.frames())), function(f) f$ofile))
  if (length(this_file)) setwd(dirname(this_file[1]))
}
if (!file.exists(file.path("code", "functions.R"))) stop("Run this from the folder that holds run_all.R (current folder: ", getwd(), ").", call. = FALSE)
needed <- c("metafor", "lme4", "metasens")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Install these packages first: ", paste(missing, collapse = ", "), call. = FALSE)

# The Bayesian model takes several minutes and needs brms and a C++ compiler. It is run only when this is set to TRUE before run_all.R is started:
#   run_bayesian <- TRUE
# Otherwise the table that is already in output/ is kept.
if (!exists("run_bayesian")) run_bayesian <- FALSE
if (run_bayesian && !requireNamespace("brms", quietly = TRUE)) stop("Install the package brms first, or set run_bayesian <- FALSE.", call. = FALSE)

scripts <- c("functions.R", "figure_functions.R", "01_pooled_proportions.R", "02_leave_one_out.R", "03_small_study_effects.R", "04_within_study_comparisons.R",
             if (run_bayesian) "05_bayesian_model.R", "06_forest_plots.R", "08_check_reported_numbers.R")
for (script in scripts) {
  if (!grepl("functions.R", script, fixed = TRUE)) message(script)
  source(file.path("code", script), encoding = "UTF-8")
}
version_of <- function(packages) paste(packages, vapply(packages, function(p) as.character(packageVersion(p)), ""))
write_text(c(R.version.string, R.version$platform, version_of(needed)), "versions.txt")
if (run_bayesian) write_text(c(R.version.string, R.version$platform, version_of(c("brms", "rstan"))), "versions_bayesian_model.txt")
message("Figure 1 is drawn with Python: python code/07_prisma_flow.py")
setwd(started_in)
