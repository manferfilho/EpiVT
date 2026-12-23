# Functions that draw and save the figures. Nothing is run here.
# The forest plots are drawn with metafor::forest() and metafor::addpoly(); every number shown is passed as an argument.

ROW <- 0.11                             # distance between two rows, in y units
CEX <- 0.92; CEX_SMALL <- 0.85          # size of the text
TOP_AND_SIDES <- c(4, 1.8, 1.8)         # left, top and right margins, in lines
Y_RANGE <- 6 * ROW + 1.49               # y range of a plot with 7 cohorts; other plots keep its scale
INCH_PER_UNIT <- (6 - 5.8 * 0.2) / Y_RANGE

save_figure <- function(draw, name, width, height) {
  folder <- file.path("output", "figures")
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  png(file.path(folder, paste0(name, ".png")), width = width, height = height, units = "in", res = 300, type = "cairo", bg = "white"); draw(); dev.off()
  cairo_pdf(file.path(folder, paste0(name, ".pdf")), width = width, height = height, bg = "white"); draw(); dev.off()
  message("  drawn: output/figures/", name, " (.png, .pdf)")
}
left_text <- function(x, y, label, cex = CEX, font = 1) text(x, y, label, pos = 4, cex = cex, font = font)
number <- function(x, y, label, cex = CEX, font = 1) text(x, y, label, adj = c(0.5, 0.35), cex = cex, font = font)
with_interval <- function(est, lower, upper, digits = 1) sprintf(paste0("%.", digits, "f [%.", digits, "f; %.", digits, "f]"), est, lower, upper)
p_text <- function(p) if (p < 0.0001) "P < 0.0001" else sprintf("P = %.4f", p)
heterogeneity_text <- function(x) sprintf("Heterogeneity: Tau\u00b2 = %.4f; Chi\u00b2 = %.2f, df = %d (%s); I\u00b2 = %.1f%%", x$tau2, x$q, as.integer(x$q_df), p_text(x$q_p), x$i2)
box_size <- function(w) { s <- sqrt(w); 0.93 + 0.93 * if (max(s) > min(s)) (s - min(s)) / (max(s) - min(s)) else rep(0.5, length(s)) }

# ---- proportions of single cohorts, in percent -----------------------------------------------------------------------
# d: study, events, total, est, lower, upper, weight. total_row: list(label, est, lower, upper, events, total) or NULL.
# prediction: c(lower, upper) or NULL. het: heterogeneity line or NULL. extra: list(header, values), one more column, or NULL.
proportion_layout <- function(k, total_row, prediction, het, title) {
  rows <- -ROW * (seq_len(k) - 1); y <- min(rows)
  y_total <- y_prediction <- y_het <- NA
  if (total_row) y <- y_total <- y - 0.20
  if (prediction) y <- y_prediction <- y - ROW
  if (het) y <- y_het <- y - 0.12
  y_header <- rows[1] + 0.20
  y_title <- if (title) rows[1] + 0.45 else NA
  ylim <- c(y - if (total_row) 0.12 else 0.14, (if (title) y_title else y_header) + 0.14)
  list(rows = rows, total = y_total, prediction = y_prediction, het = y_het, header = y_header, title = y_title, ylim = ylim, height = round(diff(ylim) * INCH_PER_UNIT + (4.4 + 0.8) * 0.2, 2))
}
draw_proportions <- function(d, total_row = NULL, prediction = NULL, het = NULL, title = NULL, extra = NULL) {
  y <- proportion_layout(nrow(d), !is.null(total_row), !is.null(prediction), !is.null(het), !is.null(title))
  highest <- max(d$upper, total_row$upper, prediction)
  axis_max <- c(8, 12, 16, 20, 28, 40, 60, 80, 100); axis_max <- axis_max[axis_max >= highest * 1.02][1]
  ticks <- seq(0, axis_max, length.out = 5)
  text_width <- 2.2 * axis_max
  xlim <- c(-text_width, 1.08 * axis_max)
  x0 <- xlim[1] + 0.02 * text_width
  x <- x0 + c(study = 0, extra = 0.19, events = 0.48, total = 0.58, est = 0.70) * text_width

  old <- par(mar = c(4.4, TOP_AND_SIDES), xpd = NA); on.exit(par(old))
  ef <- Y_RANGE / diff(y$ylim)
  metafor::forest(x = d$est, ci.lb = d$lower, ci.ub = d$upper, slab = d$study, rows = y$rows, ylim = y$ylim, xlim = xlim, alim = c(0, axis_max), annotate = FALSE, header = FALSE,
                  refline = NA, lty = c(1, 0, 0), ilab = cbind(with_interval(d$est, d$lower, d$upper)), ilab.xpos = x[["est"]], ilab.pos = 4, pch = 15, psize = box_size(d$weight),
                  cex = CEX, xaxt = "n", xlab = "", bty = "n", textpos = c(x[["study"]], xlim[2]), efac = ef)
  usr <- par("usr")
  axis(1, at = ticks, labels = format(round(ticks, 1), trim = TRUE), cex.axis = CEX, lwd = 0, lwd.ticks = 1, gap.axis = -1)
  segments(0, usr[3], axis_max, usr[3])
  if (!is.null(total_row) && is.null(extra)) segments(total_row$est, usr[3], total_row$est, y$rows[1] + 0.10, col = "red", lty = 2, lwd = 1.5)
  mtext("Proportion (%)", side = 1, at = axis_max / 2, line = 2.6, cex = CEX_SMALL)

  if (!is.null(extra)) left_text(x[["extra"]], y$rows, extra$values)
  number(x[["events"]], y$rows, d$events); number(x[["total"]], y$rows, d$total)
  left_text(x[["study"]], y$header, "Study", font = 2)
  if (!is.null(extra)) left_text(x[["extra"]], y$header, extra$header, font = 2)
  number(x[["events"]], y$header, "Events", cex = CEX_SMALL, font = 2); number(x[["total"]], y$header, "Total", cex = CEX_SMALL, font = 2)
  text(x[["est"]] + strwidth("m", cex = CEX) * 0.5, y$header, "Proportion, % [95% CI]", adj = c(0, 0.5), cex = CEX, font = 2)
  if (!is.null(title)) left_text(x[["study"]], y$title, title, cex = 1.05, font = 2)

  if (!is.null(total_row)) {
    par(xpd = FALSE); clip(0, axis_max, usr[3], usr[4])
    metafor::addpoly(x = total_row$est, ci.lb = total_row$lower, ci.ub = total_row$upper, rows = y$total, col = "#87CEEB", border = "#4682B4", mlab = "", annotate = FALSE, cex = CEX, efac = ef)
    do.call("clip", as.list(usr)); par(xpd = NA)
    left_text(x[["study"]], y$total, total_row$label, font = 2)
    number(x[["events"]], y$total, total_row$events, font = 2); number(x[["total"]], y$total, total_row$total, font = 2)
    left_text(x[["est"]], y$total, with_interval(total_row$est, total_row$lower, total_row$upper), font = 2)
  }
  if (!is.null(prediction)) {
    segments(prediction[1], y$prediction, prediction[2], y$prediction, lwd = 1.6)
    segments(prediction, y$prediction - 0.022, prediction, y$prediction + 0.022, lwd = 1.6)
    left_text(x[["study"]], y$prediction, "Range expected for a new centre")
    left_text(x[["est"]] + strwidth(sprintf("%.1f ", total_row$est), cex = CEX, font = 2), y$prediction, sprintf("[%.1f; %.1f]", prediction[1], prediction[2]))
  }
  if (!is.null(het)) left_text(x[["study"]], y$het, het, cex = 0.88)
}

# ---- odds ratios of single comparisons, in groups, without a pooled row -----------------------------------------------
# g: group, label, events_1, total_1, events_2, total_2, or, lower, upper
odds_ratio_layout <- function(g) {
  groups <- unique(g$group); y <- 0; rows <- numeric(nrow(g)); heads <- numeric(length(groups))
  for (i in seq_along(groups)) {
    heads[i] <- y; y <- y - ROW
    for (j in which(g$group == groups[i])) { rows[j] <- y; y <- y - ROW }
    y <- y - 0.03
  }
  ylim <- c(min(rows) - 0.14, 0.49)
  list(rows = rows, heads = heads, groups = groups, ylim = ylim, height = round(diff(ylim) * INCH_PER_UNIT + (7 + 0.8) * 0.2, 2))
}
draw_odds_ratios <- function(g) {
  y <- odds_ratio_layout(g)
  # symmetric logarithmic axis with five labelled ticks
  far <- max(g$upper, 1 / g$lower) * 1.05
  steps <- sort(as.numeric(outer(c(1, 1.25, 1.5, 2, 2.5, 3, 4, 5, 6, 8), c(1, 10, 100, 1000)))); far <- steps[steps >= far][1]
  nice <- c(0.001, 0.002, 0.005, 0.01, 0.02, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.1, 1.2, 1.3, 1.4, 1.5, 2, 3, 4, 5, 7, 10, 15, 20, 30, 50, 70, 100, 150, 200, 300, 500, 700, 1000)
  near <- function(from, target) from[which.min(abs(log(from) - log(target)))]
  ticks <- c(1 / far, near(nice[nice > 1 / far & nice < 1], sqrt(1 / far)), 1, near(nice[nice > 1 & nice < far], sqrt(far)), far)
  alim <- log(c(1 / far, far)); width <- diff(alim); text_width <- max(2.2 * width, 1.5)
  xlim <- c(alim[1] - text_width, alim[2] + 0.08 * width)
  x0 <- xlim[1] + 0.02 * text_width
  x <- x0 + c(head = 0, label = 0.03, e1 = 0.544, n1 = 0.612, e2 = 0.681, n2 = 0.750, or = 0.785) * text_width

  old <- par(mar = c(7, TOP_AND_SIDES), xpd = NA); on.exit(par(old))
  metafor::forest(x = log(g$or), ci.lb = log(g$lower), ci.ub = log(g$upper), slab = g$label, rows = y$rows, ylim = y$ylim, xlim = xlim, alim = alim, atransf = exp, annotate = FALSE, header = FALSE,
                  refline = NA, lty = c(1, 0, 0), ilab = cbind(with_interval(g$or, g$lower, g$upper, 2)), ilab.xpos = x[["or"]], ilab.pos = 4, pch = 15, psize = box_size(g$total_1 + g$total_2),
                  cex = CEX, xaxt = "n", xlab = "", bty = "n", textpos = c(x[["label"]], xlim[2]), efac = Y_RANGE / diff(y$ylim))
  usr <- par("usr")
  axis(1, at = log(ticks), labels = as.character(signif(ticks, 2)), cex.axis = CEX, lwd = 0, lwd.ticks = 1, gap.axis = -1)
  segments(alim[1], usr[3], alim[2], usr[3])
  segments(0, usr[3], 0, y$heads[1] + 0.10, col = "red", lty = 2, lwd = 1.5)
  mtext("Lower with\ntreatment", side = 1, at = -0.07 * width, adj = 1, line = 3.0, cex = CEX_SMALL)
  mtext("Higher with\ntreatment", side = 1, at = 0.07 * width, adj = 0, line = 3.0, cex = CEX_SMALL)
  mtext("Odds ratio (log scale)", side = 1, at = 0, line = 5.4, cex = CEX_SMALL)
  number(x[["e1"]], y$rows, g$events_1); number(x[["n1"]], y$rows, g$total_1); number(x[["e2"]], y$rows, g$events_2); number(x[["n2"]], y$rows, g$total_2)
  left_text(x[["head"]], y$heads, y$groups, font = 2)
  left_text(x[["head"]], 0.20, "Outcome / comparison", font = 2)
  number(mean(x[c("e1", "n1")]), 0.35, "Treated", cex = CEX_SMALL, font = 2); number(mean(x[c("e2", "n2")]), 0.35, "Control", cex = CEX_SMALL, font = 2)
  for (i in c("e1", "e2")) number(x[[i]], 0.20, "Events", cex = CEX_SMALL, font = 2)
  for (i in c("n1", "n2")) number(x[[i]], 0.20, "Total", cex = CEX_SMALL, font = 2)
  text(x[["or"]] + strwidth("m", cex = CEX) * 0.5, 0.20, "OR [95% CI]", adj = c(0, 0.5), cex = CEX, font = 2)
}
