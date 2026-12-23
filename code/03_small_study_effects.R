# Small-study effects in the two pooled definitions of pericarditis: Doi plot with its asymmetry index (LFK index) and funnel plot,
# on the double arcsine scale. Egger's test is not run (fewer than 10 cohorts, as registered).
# Figures: Supplementary Figures S8 to S11.
if (!exists("pool_proportions")) source(file.path("code", "functions.R"))
if (!exists("save_figure")) source(file.path("code", "figure_functions.R"))

sets <- read_data("analysis_sets.csv")
counts <- all_counts()
x_title <- "Freeman-Tukey double-arcsine transformed proportion"
index <- list()
for (set in c("pericarditis_investigator", "pericarditis_widest")) {
  d <- set_counts(sets[sets$set == set, ], counts)
  es <- metafor::escalc(measure = "PFT", xi = d$events, ni = d$total)
  lfk <- metasens::lfkindex(TE = as.numeric(es$yi), seTE = sqrt(as.numeric(es$vi)))
  value <- as.numeric(lfk$lfkindex)
  index[[set]] <- data.frame(set = set, k = nrow(d), events = sum(d$events), total = sum(d$total), asymmetry_index = value,
                             reading = if (abs(value) <= 1) "no asymmetry" else if (abs(value) <= 2) "minor asymmetry" else "major asymmetry")
  first <- set == "pericarditis_investigator"
  save_figure(function() {
    par(mar = c(4.5, 4.5, 1.5, 1.5))
    metasens::doiplot(lfk, xlab = x_title, pch = 15, cex = 1.1, lfkindex = FALSE)
    legend("topleft", legend = sprintf("LFK index = %.3f", value), bty = "n", cex = 1)
  }, if (first) "Figure_S8_Doi_plot_investigator" else "Figure_S10_Doi_plot_widest", 7, 6)
  fit <- fit_double_arcsine(d)
  save_figure(function() {
    par(mar = c(4.5, 4.5, 1.5, 1.5))
    metafor::funnel(fit, yaxis = "sei", xlab = x_title, ylab = "Standard error", pch = 15, col = "black", back = "white", shade = "white", hlines = NA, refline = as.numeric(fit$beta), lwd = 1)
  }, if (first) "Figure_S9_funnel_plot_investigator" else "Figure_S11_funnel_plot_widest", 7, 6)
}
write_result(do.call(rbind, index), "small_study_effects.csv")
