# Data

## `extraction/`: data extraction forms

The forms hold the values taken from the reports of the 18 included studies. Each form is a CSV file, and `extraction_forms.xlsx` holds the same forms as sheets of one workbook. The column `study` (first author and year) links the forms. The template of the forms, with the meaning of every column, is `columns.csv` (sheet `Columns` of the workbook).

| Form | Rows | One row is | Content |
|---|---|---|---|
| `01_studies` | 18 | study | Reference, PubMed identifier, DOI, reports, how the study entered the review, design, centres, enrolment period, and reports that may share patients |
| `02_characteristics` | 18 | study | Participants, epicardial procedures, age, sex and heart disease |
| `03_access_prophylaxis_follow_up` | 18 | study | Access technique, routine prophylaxis, counting window and follow-up |
| `04_prophylaxis_groups` | 11 | study and group | Groups of patients or procedures by prophylaxis, in Mahapatra 2011, Dyrda 2014 and Romero 2025 |
| `05_outcome_counts` | 88 | outcome, study and record | Pericarditis, chest pain, ECG changes, effusion and new-onset atrial fibrillation: events and total, with the definition and the counting window of the report and the place where the count was read. **The analysis code reads this form** |
| `06_outcomes_added_december_2026` | 90 | outcome and study | The registered outcomes extracted last: tamponade requiring intervention, gastrointestinal events of colchicine, colchicine discontinuation, readmission for pericarditis and pain scores. **The analysis code reads this form** |
| `07_bleeding_and_access_events` | 39 | event, study and group | Bleeding, injury and other events of access or of the procedure, which are not counted as effusion |
| `08_risk_of_bias_jbi` | 18 | study | JBI checklist for prevalence studies: answers to the nine items |
| `09_risk_of_bias_robins_i` | 2 | comparison | ROBINS-I judgements for the comparisons within Dyrda 2014, with their reasons |
| `10_cohorts_not_in_the_review` | 25 | outcome, study and record | Counts of 15 cohorts that were held back by the screening rules and are not in the review. **The analysis code reads this form** for one check (Supplementary Table S17) |

### Rules of the forms

1. Values are given as the reports print them, unless the cell or its note says that they were calculated. Medians were not turned into means, and units were not converted.
2. `NR` means not reported. It is never zero. A zero is entered only when the report states it or when it follows from a statement of the report. In the forms with text, "not reported" and "not stated" have the same meaning.
3. When a report gives a percentage but no count, or a count without its total, the missing number was calculated. The column `how_obtained` gives the calculation. A total that had to be assumed is named as assumed, and such a count enters sensitivity analyses only.
4. One study can have more than one count of the same outcome, for example for a subgroup, another definition or another total. The column `record` names them. The analyses use the record `main`, unless `analysis_sets.csv` names another one.
5. The column `use` tells where a count is used: in the main analysis, in a sensitivity analysis, in a comparison within the study, in words only, or not at all.
6. Pages are those of the journal.

The forms hold the final values used in the article. How the data were extracted and checked, by whom and with which tools, is described in the article (Methods) and in Supplementary Table S13.

### Abbreviations

ACT, activated clotting time; AF, atrial fibrillation; ECG, electrocardiogram; HRS, Heart Rhythm Society; ICD, implantable cardioverter-defibrillator; IQR, interquartile range; JBI, Joanna Briggs Institute; NR, not reported; NSAID, non-steroidal anti-inflammatory drug; ROBINS-I, Risk Of Bias In Non-randomised Studies of Interventions; SD, standard deviation; SVT, supraventricular tachycardia; VT, ventricular tachycardia.

## `analysis_sets.csv`

The studies that enter each analysis (49 sets). `code/01_pooled_proportions.R` runs every row. Sets of fewer than 3 cohorts are not pooled.

| Column | Meaning |
|---|---|
| `set` | Name of the set, used in the output files |
| `outcome` | Outcome, as named in forms 05, 06 and 10 |
| `description` | What the set is |
| `studies` | Studies of the set |
| `other_records` | Records used instead of `main`. `Dyrda 2014 = ablation procedures only`: the count of Dyrda 2014 with that name in the column `record` |
| `k` | Number of cohorts |
| `leave_one_out` | `yes`: the analysis is repeated without each cohort in turn (`code/02_leave_one_out.R`) |
| `shown_in` | Where the result is printed in the article or its Supplement |

## `prisma_flow_counts.csv`

The counts of the PRISMA 2020 flow diagram (Figure 1): `item` (name used in the code), `description` and `n`. The script of the figure adds them up and stops when a step does not follow from the one before.

## License

These files are released under the Creative Commons Attribution 4.0 International License; see [`LICENSE-DATA.md`](../LICENSE-DATA.md).
