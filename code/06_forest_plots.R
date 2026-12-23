# Forest plots: Figure 2 and Supplementary Figures S1 to S7 and S12. The estimates are read from the files that scripts 01 and 04 wrote.
# Boxes: observed proportion with its exact interval; size by the weight in the registered model (by the total when there is no pooled row).
# Diamond and red line: main model. Heterogeneity line: registered model.
if (!exists("pool_proportions")) source(file.path("code", "functions.R"))
if (!exists("save_figure")) source(file.path("code", "figure_functions.R"))

sets <- read_data("analysis_sets.csv")
counts <- all_counts()
pooled <- read.csv(file.path("output", "pooled_proportions.csv"), encoding = "UTF-8")

forest_data <- function(set) {
  d <- set_counts(sets[sets$set == set, ], counts)
  ci <- 100 * t(mapply(exact_interval, d$events, d$total))
  data.frame(study = d$study, events = d$events, total = d$total, est = 100 * d$events / d$total, lower = ci[, 1], upper = ci[, 2], weight = d$total)
}
forest_figure <- function(set, name, title = NULL) {
  d <- forest_data(set)
  main <- pooled[pooled$set == set & pooled$model == "main", ]; registered <- pooled[pooled$set == set & pooled$model == "registered", ]
  total_row <- prediction <- het <- NULL
  if (nrow(main) == 1) {
    d$weight <- as.numeric(weights(fit_double_arcsine(d)))
    total_row <- list(label = "Total (95% CI)", est = main$estimate, lower = main$ci_lower, upper = main$ci_upper, events = main$events, total = main$total)
    if (nrow(d) >= 5) prediction <- c(main$prediction_lower, main$prediction_upper)
    het <- heterogeneity_text(registered)
  }
  d <- d[order(-d$total), ]                 # largest cohort first
  height <- proportion_layout(nrow(d), !is.null(total_row), !is.null(prediction), !is.null(het), !is.null(title))$height
  save_figure(function() draw_proportions(d, total_row, prediction, het, title), name, 10, height)
}
forest_figure("pericarditis_investigator", "Figure_2_pericarditis_investigator_diagnosed")
forest_figure("pericarditis_widest", "Figure_S1_pericarditis_widest", "Pericarditis, widest definition")
forest_figure("pericarditis_strict", "Figure_S2_pericarditis_strict", "Pericarditis, strict definition (not pooled)")
forest_figure("chest_pain", "Figure_S3_chest_pain", "Pericarditic or post-access chest pain")
forest_figure("ecg_changes", "Figure_S4_ECG_changes", "Pericarditic ECG changes (not pooled)")
forest_figure("effusion", "Figure_S5_effusion", "New or worsening pericardial effusion not attributed to bleeding or injury")
forest_figure("new_onset_af", "Figure_S6_new_onset_AF", "New-onset atrial fibrillation (not pooled)")

# Supplementary Figure S7: comparisons within Dyrda 2014
w <- read.csv(file.path("output", "within_study_comparisons.csv"), encoding = "UTF-8")
titles <- c(pericarditis = "Pericarditis, strict definition", chest_pain = "Pericarditic or post-access chest pain", ecg_changes = "Pericarditic ECG changes")
g <- data.frame(group = titles[w$outcome], label = paste0("Dyrda 2014, ", sub("against none", "vs none", w$comparison)), events_1 = w$events_steroid, total_1 = w$total_steroid, events_2 = w$events_none, total_2 = w$total_none,
                or = w$odds_ratio, lower = w$ci_lower, upper = w$ci_upper)
save_figure(function() draw_odds_ratios(g), "Figure_S7_comparisons_within_Dyrda_2014", 12, odds_ratio_layout(g)$height)

# Supplementary Figure S12: pericarditis by counting window; the diamond pools the cohorts that counted in hospital only
window <- c("Dyrda 2014" = "In hospital, stated", "Darma 2026" = "In hospital, stated", "Conti 2023" = "In hospital, implied", "Zucchelli 2024" = "In hospital, implied",
            "Romero 2025" = "Beyond discharge", "Di Biase 2012" = "Beyond discharge", "Schmidt 2010" = "Not stated")
d <- forest_data("pericarditis_investigator")
d <- d[match(names(window), d$study), ]
main <- pooled[pooled$set == "window_in_hospital" & pooled$model == "main", ]; registered <- pooled[pooled$set == "window_in_hospital" & pooled$model == "registered", ]
total_row <- list(label = "Total in hospital (95% CI)", est = main$estimate, lower = main$ci_lower, upper = main$ci_upper, events = main$events, total = main$total)
save_figure(function() draw_proportions(d, total_row, NULL, heterogeneity_text(registered), "Investigator-diagnosed pericarditis, by counting window", list(header = "Counting window", values = unname(window))),
            "Figure_S12_pericarditis_by_counting_window", 10, proportion_layout(7, TRUE, FALSE, TRUE, TRUE)$height)
