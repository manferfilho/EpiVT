# Pooled proportions of every analysis set (data/analysis_sets.csv), under every model:
#   main analyses, sensitivity analyses, counting windows and the check with cohorts that are not in the review.
# Sets with fewer than 3 cohorts are not pooled; their observed proportions are in output/study_proportions.csv.
if (!exists("pool_proportions")) source(file.path("code", "functions.R"))

sets <- read_data("analysis_sets.csv")
counts <- all_counts()

results <- lapply(seq_len(nrow(sets)), function(i) {
  s <- sets[i, ]; d <- set_counts(s, counts)
  if (nrow(d) < 3) return(NULL)
  cbind(set = s$set, k = nrow(d), events = sum(d$events), total = sum(d$total), pool_proportions(d))
})
write_result(in_percent(do.call(rbind, results)), "pooled_proportions.csv")

# Observed proportion of each cohort with its exact 95% confidence interval, for the main analyses and the sets that are not pooled
shown <- sets[sets$leave_one_out == "yes" | sets$k < 3 | grepl("^window", sets$set) | sets$set == "tamponade_sensitivity", ]
study_rows <- lapply(seq_len(nrow(shown)), function(i) {
  d <- set_counts(shown[i, ], counts)
  ci <- t(mapply(exact_interval, d$events, d$total))
  data.frame(set = shown$set[i], study = d$study, events = d$events, total = d$total, unit = d$unit, percent = 100 * d$events / d$total, exact_lower = 100 * ci[, 1], exact_upper = 100 * ci[, 2])
})
write_result(do.call(rbind, study_rows), "study_proportions.csv")

# Population-average proportion under the main model, for the two definitions of pericarditis that are pooled
average <- lapply(c("pericarditis_investigator", "pericarditis_widest"), function(set) {
  data.frame(set = set, t(100 * population_average(set_counts(sets[sets$set == set, ], counts))))
})
write_result(do.call(rbind, average), "population_average.csv")
