# Bayesian random-intercept logistic model (Supplementary Tables S4 and S14), fitted with brms (Stan).
# Priors: normal(0, 2.5) on the intercept (logit scale) and half-normal(0, 1) on the between-cohort standard deviation (tau);
# other priors as sensitivity analyses. Four chains of 10,000 iterations, half of them warm-up; adapt_delta 0.99.
# The model is compiled again for each fit, so this script takes several minutes. It needs brms and a C++ compiler.
# The seed is fixed, but the draws can still differ from one computer to another, and the results with them, slightly.
if (!exists("pool_proportions")) source(file.path("code", "functions.R"))

sets <- read_data("analysis_sets.csv")
counts <- all_counts()
fits <- data.frame(
  set = c("pericarditis_investigator", "pericarditis_investigator", "pericarditis_investigator", "pericarditis_investigator", "investigator_per_patient", "pericarditis_widest",
          "chest_pain", "chest_pain", "effusion", "effusion_without_darma", "effusion_both_reversed"),
  intercept_prior = c("normal(0, 2.5)", "normal(0, 1.5)", "normal(0, 5)", "normal(0, 2.5)", "normal(0, 2.5)", "normal(0, 2.5)", "normal(0, 2.5)", "normal(0, 1.5)", "normal(0, 2.5)", "normal(0, 2.5)", "normal(0, 2.5)"),
  tau_prior = c("normal(0, 1)", "normal(0, 1)", "normal(0, 1)", "normal(0, 0.5)", "normal(0, 1)", "normal(0, 1)", "normal(0, 1)", "normal(0, 1)", "normal(0, 1)", "normal(0, 1)", "normal(0, 1)"))

# The rows keep the order of data/analysis_sets.csv, and the random intercepts follow the order below, as in the article's runs.
# The order changes the random draws and nothing else.
cohort_order <- c("Shi 2018", "Lin 2018", "Polańska-Skrzypczyk 2026", "Zucchelli 2024", "Schmidt 2010", "Darma 2026", "Dyrda 2014", "Bai 2011", "Di Biase 2012", "Mohanty 2022", "Romero 2025",
                  "Matos 2023", "Sawhney 2016", "Conti 2023")

fit_bayesian <- function(d, intercept_prior, tau_prior) {
  d$study <- factor(d$study, levels = intersect(cohort_order, d$study))
  stopifnot(!anyNA(d$study))
  m <- brms::brm(brms::bf(events | trials(total) ~ 1 + (1 | study)), data = d, family = binomial(),
                 prior = c(brms::set_prior(intercept_prior, class = "Intercept"), brms::set_prior(tau_prior, class = "sd")),
                 chains = 4, iter = 10000, warmup = 5000, seed = 20261010, control = list(adapt_delta = 0.99), refresh = 0)
  # diagnostics: the run stops when they are not met
  s <- summary(m); np <- brms::nuts_params(m)
  divergences <- sum(np$Value[np$Parameter == "divergent__"])
  rhat <- max(brms::rhat(m), na.rm = TRUE)
  ess <- min(s$fixed$Bulk_ESS, s$fixed$Tail_ESS, s$random$study$Bulk_ESS)
  if (rhat >= 1.01 || ess < 400 || divergences > 0) stop("The Bayesian model did not converge: R-hat ", round(rhat, 3), ", effective sample size ", round(ess), ", divergences ", divergences)
  draws <- brms::as_draws_df(m); a <- draws$b_Intercept; tau <- draws$sd_study__Intercept
  # 95% predictive interval for a new cohort: exact quantiles of the posterior predictive mixture
  predictive <- function(p) {
    f <- function(z) mean(pnorm((z - a) / tau)) - p
    plogis(uniroot(f, c(min(a) - 12 * max(tau), max(a) + 12 * max(tau)), tol = 1e-10)$root)
  }
  # population-average proportion: the random intercept is integrated out in each draw
  average <- vapply(seq_along(a), function(i) integrate(function(u) plogis(a[i] + u) * dnorm(u, 0, tau[i]), -Inf, Inf)$value, numeric(1))
  q <- function(x, p) unname(quantile(x, p))
  data.frame(median = 100 * median(plogis(a)), median_lower = 100 * q(plogis(a), 0.025), median_upper = 100 * q(plogis(a), 0.975),
             average = 100 * median(average), average_lower = 100 * q(average, 0.025), average_upper = 100 * q(average, 0.975), tau2 = median(tau^2),
             prediction_lower = 100 * predictive(0.025), prediction_upper = 100 * predictive(0.975), rhat = rhat, effective_sample_size = ess, divergences = divergences)
}
results <- lapply(seq_len(nrow(fits)), function(i) {
  message("  ", fits$set[i], ": intercept ", fits$intercept_prior[i], ", tau half-", fits$tau_prior[i])
  d <- set_counts(sets[sets$set == fits$set[i], ], counts)
  cbind(set = fits$set[i], intercept_prior = fits$intercept_prior[i], tau_prior = paste0("half-", fits$tau_prior[i]), k = nrow(d), events = sum(d$events), total = sum(d$total),
        fit_bayesian(d, fits$intercept_prior[i], fits$tau_prior[i]))
})
write_result(do.call(rbind, results), "bayesian_model.csv")
