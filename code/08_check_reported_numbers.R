# Compares every number listed in docs/reported_numbers.csv, as printed in the article and its Supplement, with the output files.
# A number passes when the value in the output file, rounded to the printed number of decimals, is the printed number.
# "not estimable" passes when the cell of the output file is empty.
# The numbers of the Bayesian model come from random draws, which can differ from one computer to another. They are counted apart, with the largest
# difference from a printed number.
key_columns <- list(pooled_proportions.csv = c("set", "model"), leave_one_out.csv = c("set", "left_out", "model"), study_proportions.csv = c("set", "study"), population_average.csv = "set",
                    small_study_effects.csv = "set", within_study_comparisons.csv = c("outcome", "comparison"), bayesian_model.csv = c("set", "intercept_prior", "tau_prior"))
tables <- lapply(names(key_columns), function(f) {
  if (!file.exists(file.path("output", f))) return(NULL)
  x <- read.csv(file.path("output", f), stringsAsFactors = FALSE, encoding = "UTF-8")
  x$key <- do.call(paste, c(unname(x[key_columns[[f]]]), sep = " | "))
  x
})
names(tables) <- names(key_columns)

printed <- read.csv(file.path("docs", "reported_numbers.csv"), stringsAsFactors = FALSE, encoding = "UTF-8", colClasses = "character")
value <- vapply(seq_len(nrow(printed)), function(i) {
  x <- tables[[printed$output_file[i]]]
  row <- which(x$key == printed$row[i])
  if (length(row) != 1 || !printed$column[i] %in% names(x)) stop("docs/reported_numbers.csv, line ", i + 1, ": row or column not found")
  as.numeric(x[row, printed$column[i]])
}, numeric(1))
none <- printed$printed_value == "not estimable"
decimals <- ifelse(grepl(".", printed$printed_value, fixed = TRUE), nchar(sub("^[^.]*\\.", "", printed$printed_value)), 0)
rounded <- mapply(function(v, d) formatC(v, format = "f", digits = d), value, decimals)
ok <- ifelse(none, is.na(value), !is.na(value) & rounded == printed$printed_value)
bayesian <- printed$output_file == "bayesian_model.csv"
message("  numbers printed in the article and the Supplement and reproduced here: ", sum(ok[!bayesian]), " of ", sum(!bayesian))
difference <- max(abs(value[bayesian] - as.numeric(printed$printed_value[bayesian])))
message("  numbers of the Bayesian model reproduced to the printed digit: ", sum(ok[bayesian]), " of ", sum(bayesian), "; largest difference: ", formatC(difference, format = "f", digits = 2), " percentage points")
if (!all(ok[!bayesian])) {
  missed <- !ok & !bayesian
  print(cbind(printed[missed, ], value = value[missed]))
  warning(sum(missed), " printed numbers were not reproduced; see the list above.", call. = FALSE)
}
