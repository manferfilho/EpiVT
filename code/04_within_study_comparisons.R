# Comparisons of prophylaxis within Dyrda 2014 (Supplementary Table S6), counted per procedure and not pooled:
# conditional exact odds ratio with its 95% confidence interval, and Fisher's exact P value.
if (!exists("pool_proportions")) source(file.path("code", "functions.R"))

counts <- all_counts()
get <- function(outcome, record) {
  x <- counts[counts$outcome == outcome & counts$study == "Dyrda 2014" & counts$record == record, ]
  stopifnot(nrow(x) == 1)
  c(x$events, x$total)
}
results <- list()
for (outcome in c("pericarditis", "chest_pain", "ecg_changes")) for (steroid in c("intrapericardial steroid", "systemic steroid")) {
  a <- get(outcome, steroid); b <- get(outcome, "no steroid")
  f <- fisher.test(matrix(c(a[1], a[2] - a[1], b[1], b[2] - b[1]), 2, byrow = TRUE))
  results[[length(results) + 1]] <- data.frame(outcome = outcome, comparison = paste(steroid, "against none"), events_steroid = a[1], total_steroid = a[2], events_none = b[1], total_none = b[2],
                                               odds_ratio = unname(f$estimate), ci_lower = f$conf.int[1], ci_upper = f$conf.int[2], fisher_p = f$p.value)
}
write_result(do.call(rbind, results), "within_study_comparisons.csv")
