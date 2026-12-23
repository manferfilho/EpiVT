# Leave-one-out analyses of the pooled outcomes (the sets marked leave_one_out = yes in data/analysis_sets.csv)
if (!exists("pool_proportions")) source(file.path("code", "functions.R"))

sets <- read_data("analysis_sets.csv")
counts <- all_counts()
results <- lapply(which(sets$leave_one_out == "yes"), function(i) {
  d <- set_counts(sets[i, ], counts)
  do.call(rbind, lapply(seq_len(nrow(d)), function(j) {
    x <- pool_proportions(d[-j, ])
    cbind(set = sets$set[i], left_out = d$study[j], k = nrow(d) - 1, events = sum(d$events[-j]), total = sum(d$total[-j]), x[x$model %in% c("main", "registered"), ])
  }))
})
write_result(in_percent(do.call(rbind, results)), "leave_one_out.csv")
