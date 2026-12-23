# Pericarditis after percutaneous epicardial access for ventricular tachycardia ablation

Data and code for the systematic review

> **Pericarditis After Percutaneous Epicardial Access for Ventricular Tachycardia Ablation: A Systematic Review and Meta-Analysis**

The protocol is registered in PROSPERO (CRD420261345723). The reference of the article will be added here when it is published.

## What is here

| Path | Content |
|---|---|
| `data/extraction/` | The data extraction forms of the 18 included studies: from the design of the studies to the outcome counts and the risk-of-bias answers. A last form holds the counts of 15 cohorts that are not in the review and enter one check only. Each form is a CSV file; `extraction_forms.xlsx` holds all of them in one workbook. The forms with counts give the place in the report where each count was read. See [`data/README.md`](data/README.md). |
| `data/analysis_sets.csv` | The studies that enter each of the 49 analyses. |
| `data/prisma_flow_counts.csv` | The counts of the PRISMA flow diagram. |
| `code/` | The code of the analyses and of the figures: R, and Python for the flow diagram. |
| `output/` | The tables that the code writes. |
| `docs/reported_numbers.csv` | For 1,590 numbers printed in the article and its Supplement (version of December 2026): where the number is printed, and the output file, row and column it comes from. |
| `run_all.R` | Runs everything except the flow diagram, in order. |

Not in this repository: the figure files, which the code draws when it is run, and the record of study selection. The reports whose eligibility could not be confirmed and those not retrieved are listed in the spreadsheets that accompany the article; the rest of the record is available from the corresponding author on reasonable request. The full texts of the included studies and the files exported from the bibliographic databases are not redistributed.

## How to run

1. Install R and the packages `metafor`, `lme4` and `metasens`.
2. Open `EpiVT.Rproj` in RStudio, or start R in the folder that holds `run_all.R`.
3. Run `source("run_all.R", encoding = "UTF-8")`.

The run takes less than a minute. It writes the tables to `output/` and the figures to `output/figures/` (PNG and PDF). The files in `data/` are read and never changed.

The Bayesian model is not part of this run, because it takes several minutes. To fit it too, install `brms` and a C++ compiler (on Windows, Rtools), and run `run_bayesian <- TRUE` before step 3.

Figure 1 is drawn with Python 3 and matplotlib: `python code/07_prisma_flow.py`.

The analyses of the article were run in R 4.5.2 on Windows 11 with metafor 5.0-1, lme4 1.1-38 and metasens 1.5-3, and the Bayesian model with brms 2.23.0 and rstan 2.32.7. The files in `output/` come from a run of this repository's code on 22 December 2026, on Linux; the versions are in `output/versions.txt` and `output/versions_bayesian_model.txt`.

### What the code checks

The last script compares the 1,590 numbers listed in `docs/reported_numbers.csv` with the output files, after rounding each result to the printed number of decimals. The column `row` names a row of the output file by its key columns, separated by ` | `; the key columns are listed at the top of the script.

In the run of 22 December 2026, all 1,466 numbers of the main, sensitivity and other analyses were reproduced, and 112 of the 124 numbers of the Bayesian model. The other 12 differ from the printed number by less than 0.3 percentage points: the Bayesian model uses random draws, which can differ from one computer to another. With other versions of R or of the packages, other results can change in their last digit too. The script then lists the numbers that differ; the run does not stop.

## The scripts

| Script | What it does |
|---|---|
| `functions.R` | Functions used by the other scripts: reading the forms, exact intervals, the pooled models, the prediction interval and the population-average proportion |
| `01_pooled_proportions.R` | The 49 sets of `data/analysis_sets.csv` under every model: main analyses, sensitivity analyses, counting windows and the check with cohorts that are not in the review (Supplementary Tables S4, S16, S17 and S26). Proportions of single cohorts |
| `02_leave_one_out.R` | Each pooled outcome without one cohort at a time (Supplementary Tables S5 and S26) |
| `03_small_study_effects.R` | Doi plot, asymmetry (LFK) index and funnel plot (Supplementary Table S15; Supplementary Figures S8 to S11) |
| `04_within_study_comparisons.R` | Comparisons of prophylaxis within Dyrda 2014 (Supplementary Table S6) |
| `05_bayesian_model.R` | The Bayesian model with its priors (Supplementary Tables S4 and S14) |
| `06_forest_plots.R` | Figure 2 and Supplementary Figures S1 to S7 and S12 |
| `07_prisma_flow.py` | Figure 1 |
| `08_check_reported_numbers.R` | The check described above |
| `figure_functions.R` | Functions that draw and save the figures |

The models and the calculations are those of the scripts used for the article. For this repository the scripts were rewritten in fewer files that read the forms in `data/`, and file paths, internal working notes and superseded analyses were left out. The results were compared with the output files of the article's runs: 1,532 values of the pooled analyses, with a largest difference of 0.0002 percentage points. The cohorts are kept in the order of the article's runs, because the order changes the random draws of the Bayesian model.

## Terms used in the data and in the output files

| Term | Meaning |
|---|---|
| strict, investigator-diagnosed, widest | The three registered definitions of pericarditis, each adding to the one before. Strict: pericarditic chest pain plus pericarditic ECG changes. Investigator-diagnosed (the primary definition): any diagnosis by the investigators, with or without stated criteria. Widest: also reports limited to severe events or written as narrative |
| patients or procedures | In the main analyses every cohort is counted per patient except Dyrda 2014, which is counted per procedure (85 procedures in 76 patients). A few sensitivity analyses add other counts per procedure; the column `unit` of the forms tells which |
| `main` | Main model: random-intercept logistic model fitted by maximum likelihood (`metafor::rma.glmm`) with a t interval. It gives the proportion in a typical (median) cohort |
| `logistic_z` | The same model with a z interval |
| `registered` | Registered model: Freeman-Tukey double arcsine transformation, restricted maximum likelihood, z interval |
| `double_arcsine_hartung_knapp`, `double_arcsine_dersimonian_laird`, `double_arcsine_fixed_effect` | The same transformation with a Hartung-Knapp interval, the DerSimonian-Laird estimator or a fixed effect |
| `prediction_lower`, `prediction_upper` | 95% prediction interval, called "range expected for a new centre" in the article. It is not given for fewer than 5 cohorts, except in the table of the Bayesian model (as in Supplementary Table S14). An empty lower limit under the registered model means that the limit is below the range of the transformation ("not estimable" in the article) |
| population average | The mean proportion over cohorts under the main model, with an approximate interval |
| counting window | The period over which a report counted events |
| cohorts not in the review | Cohorts held back by the screening rules, because their counts also include other patients or procedures. They enter one check, chosen after the data were known |

In the output files, proportions, their limits and I² are percentages. Tau² is on the scale of the model: logit for the logistic and the Bayesian model, double arcsine for the others. In `output/bayesian_model.csv`, `median` is the proportion in a typical cohort and `average` the population average. An empty cell means that the value was not calculated or is not estimable.

## Authors

The contributions of each author are given in the article.

## License

The code is released under the MIT License ([`LICENSE`](LICENSE)). The files in `data/`, `output/` and `docs/` are released under the Creative Commons Attribution 4.0 International License ([`LICENSE-DATA.md`](LICENSE-DATA.md)).

## Questions

Please open an issue in this repository.
