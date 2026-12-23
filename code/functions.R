# Functions shared by the other scripts. Nothing is run here.

# ---- reading the forms and writing the results -------------------------------------------------------------------
read_data <- function(...) {
  read.csv(file.path("data", ...), stringsAsFactors = FALSE, na.strings = "NR", encoding = "UTF-8", check.names = FALSE)
}
split_list <- function(x) if (is.na(x) || !nzchar(x)) character(0) else trimws(strsplit(x, ";", fixed = TRUE)[[1]])

# The counts of the three forms that enter the analyses, one row per outcome, study and record
all_counts <- function() {
  forms <- c("05_outcome_counts.csv", "06_outcomes_added_december_2026.csv", "10_cohorts_not_in_the_review.csv")
  do.call(rbind, lapply(forms, function(f) read_data("extraction", f)[c("outcome", "study", "record", "events", "total", "unit")]))
}

# The counts of one analysis set (one row of data/analysis_sets.csv). The record "main" of each study is used, unless the
# column other_records names another one, for example "Dyrda 2014 = ablation procedures only".
set_counts <- function(s, counts) {
  studies <- split_list(s$studies)
  record <- rep("main", length(studies))
  for (x in split_list(s$other_records)) {
    p <- strsplit(x, " = ", fixed = TRUE)[[1]]
    record[match(p[1], studies)] <- p[2]
  }
  i <- match(paste(s$outcome, studies, record, sep = " | "), paste(counts$outcome, counts$study, counts$record, sep = " | "))
  if (anyNA(i)) stop("No record for ", s$set, ": ", paste(studies[is.na(i)], collapse = ", "))
  d <- data.frame(study = studies, record = record, events = counts$events[i], total = counts$total[i], unit = counts$unit[i])
  if (anyNA(d$events) || anyNA(d$total)) stop("A count of ", s$set, " is not reported (NR)")
  if (any(d$events > d$total) || anyDuplicated(d$study) || nrow(d) != s$k) stop("Check the counts of ", s$set)
  d
}

# Files are written in binary mode, so that the line endings are the same on every system
write_result <- function(x, file) {
  dir.create("output", showWarnings = FALSE)
  con <- file(file.path("output", file), open = "wb", encoding = "UTF-8"); on.exit(close(con))
  write.csv(x, con, row.names = FALSE, na = "")
  message("  written: output/", file, " (", nrow(x), " rows)")
}
write_text <- function(lines, file) {
  con <- file(file.path("output", file), open = "wb"); on.exit(close(con))
  writeLines(lines, con)
}

# ---- one cohort: exact (Clopper-Pearson) 95% confidence interval ---------------------------------------------------
exact_interval <- function(events, total) as.numeric(binom.test(events, total)$conf.int)

# ---- main model: random-intercept logistic model, maximum likelihood ------------------------------------------------
# It gives the proportion in a typical (median) cohort. test = "t": t interval with k - 1 degrees of freedom.
fit_logistic <- function(d, test = "t") metafor::rma.glmm(measure = "PLO", xi = d$events, ni = d$total, method = "ML", test = test)

# ---- registered model: Freeman-Tukey double arcsine transformation -------------------------------------------------
fit_double_arcsine <- function(d, method = "REML", test = "z") {
  es <- metafor::escalc(measure = "PFT", xi = d$events, ni = d$total)
  metafor::rma(yi = es$yi, vi = es$vi, method = method, test = test)
}
# Back-transformation with the harmonic mean of the totals. Values below the range of the transformation give 0.
back_transform <- function(y, total) as.numeric(metafor::transf.ipft.hm(y, targs = list(ni = total)))
below_range <- function(y, total) y < metafor::transf.pft(0, 1 / mean(1 / total))

# ---- all models for one set, one row per model; proportions as fractions ---------------------------------------------
pool_proportions <- function(d) {
  k <- nrow(d)
  row <- function(model, est, lower, upper, tau2 = NA) {
    data.frame(model = model, estimate = est, ci_lower = lower, ci_upper = upper, tau2 = tau2, tau2_lower = NA, tau2_upper = NA, i2 = NA, q = NA, q_df = NA, q_p = NA,
               prediction_lower = NA, prediction_upper = NA)
  }
  q_t <- qt(0.975, k - 1)
  q_pred <- qt(0.975, k - 2)            # 95% prediction interval: t distribution with k - 2 degrees of freedom

  # logistic model
  gt <- fit_logistic(d, "t"); gz <- fit_logistic(d, "z")
  b <- as.numeric(gz$beta); se_pred <- sqrt(gz$tau2 + gz$se^2)
  main <- row("main", plogis(as.numeric(gt$beta)), plogis(gt$ci.lb), plogis(gt$ci.ub), gt$tau2)
  main[c("prediction_lower", "prediction_upper")] <- plogis(b + c(-1, 1) * q_pred * se_pred)
  logistic_z <- row("logistic_z", plogis(b), plogis(gz$ci.lb), plogis(gz$ci.ub), gz$tau2)

  # double arcsine models
  bt <- function(y) back_transform(y, d$total)
  r <- fit_double_arcsine(d); y <- as.numeric(r$beta)
  registered <- row("registered", bt(y), bt(r$ci.lb), bt(r$ci.ub), r$tau2)
  ci <- confint(r)$random               # Q-profile interval of tau-squared
  registered[c("tau2_lower", "tau2_upper")] <- ci["tau^2", c("ci.lb", "ci.ub")]
  registered[c("i2", "q", "q_df", "q_p")] <- c(r$I2, r$QE, k - 1, r$QEp)
  p <- y + c(-1, 1) * q_pred * sqrt(r$tau2 + r$se^2)
  registered[c("prediction_lower", "prediction_upper")] <- ifelse(below_range(p, d$total), NA, bt(p))
  # Hartung-Knapp interval, never narrower than the z interval
  se_hk <- max(fit_double_arcsine(d, test = "knha")$se, r$se)
  hk <- row("double_arcsine_hartung_knapp", bt(y), bt(y - q_t * se_hk), bt(y + q_t * se_hk), r$tau2)
  dl <- fit_double_arcsine(d, method = "DL")
  dl <- row("double_arcsine_dersimonian_laird", bt(as.numeric(dl$beta)), bt(dl$ci.lb), bt(dl$ci.ub), dl$tau2)
  fe <- fit_double_arcsine(d, method = "FE")
  fe <- row("double_arcsine_fixed_effect", bt(as.numeric(fe$beta)), bt(fe$ci.lb), bt(fe$ci.ub))
  rbind(main, logistic_z, registered, hk, dl, fe)
}

# Proportions, their limits and I-squared in percent; the prediction interval is not interpreted for fewer than 5 cohorts
in_percent <- function(x) {
  columns <- c("estimate", "ci_lower", "ci_upper", "prediction_lower", "prediction_upper")
  x[columns] <- 100 * x[columns]
  x[x$k < 5, c("prediction_lower", "prediction_upper")] <- NA
  x
}

# ---- population-average proportion of the main model ------------------------------------------------------------------
# The mean over cohorts, by integration over the random intercept. The interval moves the t interval through the same
# integral with tau-squared held at its estimate, so it is approximate.
population_average <- function(d) {
  g <- fit_logistic(d, "t")
  average <- function(b) integrate(function(u) plogis(b + u) * dnorm(u, 0, sqrt(g$tau2)), -Inf, Inf)$value
  c(estimate = average(as.numeric(g$beta)), ci_lower = average(g$ci.lb), ci_upper = average(g$ci.ub))
}
