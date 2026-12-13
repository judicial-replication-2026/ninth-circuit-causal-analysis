# When the Cameras Roll: Estimating the Causal Effects of Video Recording on Precedent Creation in the Ninth Circuit

*Anonymous replication package*

## 1. Overview

This replication package accompanies a causal study examining the effect of video recording oral arguments on whether a judicial panel subsequently issues a precedential decision in the United States Court of Appeals for the Ninth Circuit.

The study period is 1 August to 31 December 2014, with individual hearings as the unit of analysis. The treatment is video recording of oral arguments, and the outcome is the creation of binding judicial precedent.

The analytical dataset is constructed from the Ninth Circuit's public archives of hearing media, published opinions and unpublished memoranda, the Federal Judicial Center's *Biographical Directory of Article III Federal Judges*, CourtListener API extracts and judicial documents accessed through Justia.

## 2. Data Sources and Documentation

### 2.1 Details on Each Data Source

All original data sources are publicly accessible. The table summarises their formats, contributions to the study and access routes. File-level availability within the replication package is documented in Section 2.2.

| **Data source** | **Format used** | **Contribution to study** | **Access and documentation** |
| --- | --- | --- | --- |
| **Ninth Circuit Court Archives** | JSON (.gz) | Hearing records, recording status, opinions and memoranda. Incomplete matching between hearings and decisions required supplementary extraction. | [Official data webpage](https://www.ca9.uscourts.gov/guides-resources/data/); [Download links and schema (PDF)](https://cdn.ca9.uscourts.gov/assets/Public-Data.pdf) |
| **CourtListener (Free Law Project)** | CSV (API extract) | Supplementary judicial outcomes. API limits prevented complete recovery, motivating LLM-assisted extraction. | [CourtListener](https://www.courtlistener.com/); [API documentation](https://wiki.free.law/c/courtlistener/help/api/rest/v4/rest-api-v47) |
| **Federal Judicial Center (FJC)** | CSV | Judicial demographics and appointment information from the Biographical Directory of Article III Federal Judges. LLM-assisted name identification facilitated matching. | [Directory export and field notes](https://www.fjc.gov/history/judges/biographical-directory-article-iii-federal-judges-export) |
| **Justia** | HTML / court documents | Source material for LLM-assisted identification of judges’ full names from surnames and extraction of precedential outcomes, case types and case origins, with human verification. | [Ninth Circuit decisions](https://law.justia.com/cases/federal/9th-cir/) |

All external data sources were last accessed on 13 December 2026.

### 2.2 Data Inventory

Variable definitions will be documented separately in `CODEBOOK.md`.

The following inventory identifies the data files used or generated during replication, their locations relative to the repository root and their role in constructing the final analytical dataset.

Numbered filenames follow the format SS_NN_description.ext, where SS identifies the R script and NN identifies the section within that script. For example, `01_04_full_hearing_archive.rds` originates from Script 01, Section 1.4. This allows files to be traced directly to the relevant stage of the code.

| **File or folder (relative to section directory)** | **Source / origin** | **Contents / purpose** |
| --- | --- | --- |
| **Raw data — `data_raw/`** |  |  |
| `media-1.gz` to `media-4.gz` | Ninth Circuit Court Archives | Hearing records and recording metadata. |
| `opinions-1.gz` to `opinions-4.gz` | Ninth Circuit Court Archives | Published judicial opinions. |
| `memoranda-1.gz` to `memoranda-4.gz` | Ninth Circuit Court Archives | Unpublished judicial memoranda. |
| `courtlistener_decision_search_results.csv` | CourtListener API | Supplementary judicial decision search results. |
| `fjc_judges.csv` | Federal Judicial Center | Judicial biographies and appointment information. |
| **Processed data — `data_processed/`** |  |  |
| `01_04_full_hearing_archive.rds` | Script 01, Section 1.4 | Combined hearing archive. |
| `01_05_full_decision_archive.rds` | Script 01, Section 1.5 | Combined decision archive. |
| `01_08_initial_study_sample.csv` | Script 01, Section 1.8 | Initial hearing-level sample (360 hearings). |
| `01_08_initial_study_sample.rds` | Script 01, Section 1.8 | R version of the initial sample. |
| `02_05_eligible_hearings.rds` | Script 02, Section 2.5 | Eligible hearings after panel exclusions (354 expected). |
| `02_06_judicial_demographics_lookup.csv` | Script 02, Section 2.6 | Reference data for matching judges to FJC records. |
| `02_09_verified_judicial_names.rds` | Script 02, Section 2.9 | Verified judicial identities. |
| `02_10_hearings_with_demographics.rds` | Script 02, Section 2.10 | Hearing records merged with judicial demographics. |
| `02_12_llm_outcome_covariates_comparison.rds` | Script 02, Section 2.12 | Comparison of LLM legal extraction and reference data. |
| `02_13_verified_outcome_covariates.rds` | Script 02, Section 2.13 | Verified judicial outcomes and legal covariates. |
| **LLM extraction inputs and outputs — `replication_output/`** |  |  |
| `02_07_llm_judicial_names_input/` | Script 02, Section 2.7 | 12 expected CSV batches for full-name identification. |
| `02_08_llm_judicial_names_output/` | ChatGPT / Justia; Section 2.8 | 12 expected CSV batches of extracted judicial names. |
| `02_11_llm_outcome_covariates_input/` | Script 02, Section 2.11 | 18 expected CSV batches for outcome and covariate extraction. |
| `02_12_llm_outcome_covariates_output/` | ChatGPT / Justia; Section 2.12 | 18 expected CSV batches of extracted legal data. |
| **Human verification and validation records — `replication_output/`** |  |  |
| `02_08_llm_judicial_names_output/02_09_human_verified_judicial_names.xlsx` | Manual verification; Section 2.9 | Human-verified judicial identities. |
| `02_12_llm_outcome_covariates_output/02_13_human_verified_outcome_covariates.xlsx` | Manual verification; Section 2.13 | Human-verified judicial outcomes and legal covariates. |
| `02_07_judicial_names_validation_reference.csv` | Script 02, Section 2.7 | Reference records for name-extraction validation. |
| `02_11_outcome_covariates_validation_reference.csv` | Script 02, Section 2.11 | Reference records for legal-extraction validation. |
| `02_12_outcome_covariates_review_flags.csv` | Script 02, Section 2.12 | Records flagged for manual review. |
| `02_12_outcome_covariates_validation_stats.csv` | Script 02, Section 2.12 | Validation statistics for legal extraction. |
| **Final analytical datasets — `replication_output/`** |  |  |
| `02_13_final_analytical_dataset.csv` | Script 02, Section 2.13 | Final analytical sample (348 expected hearings). |
| `02_13_hearings_excluded_missing_outcomes.csv` | Script 02, Section 2.13 | Hearings excluded for unresolved outcomes (six expected). |
| `02_13_outcome_attrition_by_treatment.csv` | Script 02, Section 2.13 | Outcome attrition summarised by treatment group. |

| **File or folder (relative to section directory)** | **Source / origin** | **Contents / purpose** |
| --- | --- | --- |
| **Supporting provenance materials — `data_provenance/`** |  |  |
| `courtlistener_raw_24.rds` | CourtListener API | Original 24 API responses retained for provenance. |
| `courtlistener_cache/` | CourtListener API | Cached API responses retained for provenance. |

These supporting provenance materials are retained for auditing the original extraction and are not required to run the replication scripts.

The original LLM prompts are stored in `llm_prompts/`: `01_Judicial_Names_Prompt.md` and `02_Legal_Classification_Prompt.md`.

## 3. Computational Requirements

### 3.1 Software Requirements

The replication scripts were run using R 4.5.2 (31 October 2025) on macOS Sonoma 14.7.6 (Apple Silicon, ARM64). The following package versions were recorded in the replication environment.

| **Package** | **Version** | **Package** | **Version** |
| --- | --- | --- | --- |
| tidyverse | 2.0.0 | sandwich | 3.1-1 |
| lubridate | 1.9.4 | car | 3.1-3 |
| jsonlite | 2.0.0 | MASS | 7.3-65 |
| curl | 8.1.0 | broom | 1.0.13 |
| readxl | 1.6.0 | marginaleffects | 0.32.0 |
| stringi | 1.8.7 | pROC | 1.19.0.1 |
| lmtest | 0.9-40 |  |  |

### 3.2 LLM Requirements

The original LLM-assisted extraction used OpenAI’s ChatGPT (GPT-6.2), with High thinking effort, in separate runs for judicial names and legal classifications. Exact regeneration of LLM responses is not guaranteed. Replication using the supplied LLM outputs and human-verified records requires no new LLM queries or ChatGPT access.

LLM-assisted judicial name extraction was conducted on 25 November 2026, followed by legal classification extraction on 11 December 2026.

### 3.3 Controlled Randomness

| **Script / section** | **Randomised procedure** | **Seed** |
| --- | --- | --- |
| 3.7 | 5,000 multivariate normal coefficient draws using HC3 covariance. | 1 |
| 5.3 | Random 50:50 training and testing split. | 1 |

The R seeds do not control the original LLM extraction.

### 3.4 Memory, Runtime and Storage Requirements

All five R scripts were executed on an ARM64 system with 8 GB of RAM, running macOS Sonoma 14.7.6. Total execution time was approximately 39 seconds using the supplied data and previously generated LLM outputs. The replication package occupies approximately 13 MB of disk space, excluding software dependencies.

| **Script** | **Elapsed time (seconds)** |
| --- | --- |
| 01 – Initial data extraction | 5.275 |
| 02 – LLM-assisted data reconstruction | 31.280 |
| 03 – Causal analysis | 1.372 |
| 04 – Causal robustness and validity | 0.795 |
| 05 – Predictive modelling | 0.381 |
| Total | 39.103 |

## 4. Description of Programs/Code

The five R scripts are located in the `R Code/` directory. Script numbers in the table correspond to the following filenames:

- `01_Ninth_Circuit_Data_Extraction_No_LLM.R`
- `02_Ninth_Circuit_Data_Extraction_LLM.R`
- `03_Ninth_Circuit_Causal_Analysis.R`
- `04_Ninth_Circuit_Causal_Robustness_Validity.R`
- `05_Ninth_Circuit_Predictive_Modelling.R`

| **Script** | **Purpose** | **Input** | **Output** |
| --- | --- | --- | --- |
| **01** | Reads and standardises the Ninth Circuit hearing and decision archives (optional download). Constructs the video indicator and matches subsequent decisions by appeal number and chronology. Incomplete outcome coverage motivates supplementary CourtListener searches; API request limits prevented exhaustive extraction. The script imports previously extracted API results, rather than calling the API, and assesses remaining missingness. | 12 compressed court archives, `courtlistener_decision_search_results.csv`. | Combined hearing and decision archives, initial study sample (360 hearings; CSV and RDS). |
| **02** | Corrects two panel records and retains eligible three-judge hearings. Prepares batches for LLM identification of full judicial names from Justia court documents. Validates names, applies human corrections and matches identities to FJC appointment records to construct panel characteristics. A second Justia-only LLM extraction obtains precedent status, case type and case origin. Checks classifications, prioritises human-verified non-missing entries, and assesses missingness and outcome attrition. Imports saved LLM outputs. No live LLM calls are made. | Initial sample RDS, `fjc_judges.csv`, saved judicial-name and legal LLM results, two human-verification workbooks. | Eligible hearing dataset, FJC lookup, LLM input batches and validation records, verified judicial and legal data, final analytical CSV (348 hearings), excluded-outcome CSV and attrition summary. |
| **03** | Produces descriptive statistics and covariate balance tests on the eligible sample. Estimates three logistic models: unadjusted, judicial controls, and judicial and legal controls. Uses 5,000 coefficient simulations for reference-profile probability changes, and average probability comparisons for unadjusted and adjusted effects. | Final analytical CSV, excluded-outcome CSV. | Descriptive and balance tables, log-odds regression table, probability changes and plot, unadjusted and adjusted effect estimates. |
| **04** | Examines potential non-compliance through longitudinal analysis of monthly non-recording rates, extrapolating a quasi-binomial 2015 trend back to the study period. Assesses outcome attrition by treatment, Fisher’s exact test and extreme-bound analysis. | Full hearing archive RDS, final analytical CSV, excluded-outcome CSV. | Backward-extrapolation table and plot, attrition rates, extreme bounds, Fisher’s exact test results (console). |
| **05** | Provides supplementary predictive analysis for the appendix, focusing on Model 3 relative to the simpler specifications. Uses a random 50:50 training/test split and training-derived Youden thresholds to evaluate held-out performance. | Final analytical CSV. | Predictive performance table (error rate, sensitivity, specificity and AUC), ROC curves. |

The scripts are numbered in their intended execution order and should be run sequentially. Running scripts out of sequence may result in execution errors or inconsistent outputs. File paths in the scripts are relative to the repository root.

## 5. Instructions to Replicators

1.  Download the repository, preserving its directory structure.

2.  Open R or RStudio and set the working directory to the repository root. Ensure the packages listed in Section 3.1 are installed. Each script loads its required packages independently.

3.  Run Script 01 with the default settings `DOWNLOAD_ARCHIVES <- FALSE` and `PARSE_RAW_ARCHIVES <- TRUE` to process the supplied local archives. Previously extracted CourtListener API results are provided; no API access is required.

4.  Run Script 02 using the supplied LLM outputs and human-verification workbooks. Independent LLM extraction is not required to reproduce the analytical dataset.

5.  (Optional) To repeat the LLM-assisted extraction, submit the relevant prompts provided in `llm_prompts/` and the corresponding CSV input batches to GPT-6.2 using High thinking effort. Save the resulting CSV files in their respective output directories, preserving the filename conventions specified in Script 02. Repeat the human-verification procedures before rerunning Script 02. Independently generated LLM outputs may differ from those supplied.

6.  Run Script 03 to reproduce the principal causal analysis.

7.  Run Script 04 to reproduce the non-compliance and attrition checks, and Script 05 to reproduce the supplementary predictive analysis. These scripts are not required to generate the principal causal estimates.

8.  Generated tables, figures and analytical outputs are saved in `replication_output/`, with intermediate datasets saved in `data_processed/`.

## 6. List of Tables and Figures

The following table identifies the results generated by each script section, with exported files saved in `replication_output/` and other results displayed in R.

| **Result** | **Section** | **Output file or location** | **Manuscript reference** |
| --- | --- | --- | --- |
| Descriptive statistics | 3.2 | `03_02_summary_statistics_table.csv` | TBD |
| Covariate balance | 3.3 | `03_03_covariate_balance_table.csv` | TBD |
| Regression balance tests and VIF | 3.4 | Console (VIF, N) | TBD |
| Logistic models and diagnostics | 3.5 | Console (summaries, pseudo-R², VIF) | TBD |
| Log odds | 3.6 | `03_06_log_odds_regression_table.csv` | TBD |
| Changes in predicted probability | 3.7 | `03_07_changes_in_predicted_probability.csv` | TBD |
| Probability change figure | 3.7 | `03_07_predicted_probability_plot.png` | TBD |
| SDO and adjusted ATE | 3.8 | `03_08_causal_analysis_results.csv` | TBD |
| Monthly recording summary | 4.2 | R object monthly_recordings (View) | TBD |
| Backward extrapolation | 4.3 | `04_03_backward_extrapolation.csv` | TBD |
| Non-recording trend figure | 4.3 | `04_03_backward_extrapolation.png` | TBD |
| Outcome attrition | 4.4 | `04_04_attrition_rates.csv` | TBD |
| Differential attrition test | 4.4 | Console (Fisher’s exact test) | TBD |
| Extreme bounds | 4.4 | `04_04_extreme_bounds.csv` | TBD |
| Predictive performance | 5.6 | `05_06_predictive_performance.csv` | TBD |
| ROC curves | 5.7 | `05_07_ROC_curves.png` | TBD |

All numerical results, tables and figures reported in the manuscript and its appendix can be reproduced using the supplied replication materials.

## 7. Data, Software and Code References

Arel-Bundock, Vincent, Noah Greifer, and Andrew Heiss. 2024. “How to Interpret Statistical Models Using marginaleffects for R and Python.” *Journal of Statistical Software* 111 (9): 1–32. <https://doi.org/10.18637/jss.v111.i09>.

Faraway, Julian J. 2016. *Extending the Linear Model with R: Generalized Linear, Mixed Effects and Nonparametric Regression Models*. 2nd ed. CRC Press. <https://doi.org/10.1201/9781315382722>.

Federal Judicial Center. n.d. “Biographical Directory of Article III Federal Judges: Export.” Accessed December 13, 2026. <https://www.fjc.gov/history/judges/biographical-directory-article-iii-federal-judges-export>.

Fox, John, and Sanford Weisberg. 2019. *An R Companion to Applied Regression*. 3rd ed. Sage. <https://www.john-fox.ca/Companion/>.

Free Law Project. n.d. “CourtListener.” Legal database and REST API. Accessed December 13, 2026. <https://www.courtlistener.com/>.

Gagolewski, Marek. 2022. “stringi: Fast and Portable Character String Processing in R.” *Journal of Statistical Software* 103 (2): 1–59. <https://doi.org/10.18637/jss.v103.i02>.

Grolemund, Garrett, and Hadley Wickham. 2011. “Dates and Times Made Easy with lubridate.” *Journal of Statistical Software* 40 (3): 1–25. <https://www.jstatsoft.org/v40/i03/>.

Hyndman, Rob J., and George Athanasopoulos. 2021. *Forecasting: Principles and Practice*. 3rd ed. OTexts. <https://otexts.com/fpp3/>.

Justia. n.d. “Ninth Circuit U.S. Court of Appeals Case Law.” Accessed December 13, 2026. <https://law.justia.com/cases/federal/appellate-courts/ca9/>.

Ooms, Jeroen. 2014. “The jsonlite Package: A Practical and Consistent Mapping Between JSON Data and R Objects.” arXiv. <https://arxiv.org/abs/1403.2805>.

Ooms, Jeroen. 2026. *curl: A Modern and Flexible Web Client for R*. R package version 8.1.0. <https://doi.org/10.32614/CRAN.package.curl>.

OpenAI. 2026. *ChatGPT*. GPT-6.2, High thinking effort. Large language model. <https://chatgpt.com/>.

R Core Team. 2025. *R: A Language and Environment for Statistical Computing*. Version 4.5.2. R Foundation for Statistical Computing. <https://www.R-project.org/>.

Robin, Xavier, Natacha Turck, Alexandre Hainard, et al. 2011. “pROC: An Open-Source Package for R and S+ to Analyze and Compare ROC Curves.” *BMC Bioinformatics* 12: 77. <https://doi.org/10.1186/1471-2105-12-77>.

Robinson, David, Alex Hayes, Simon Couch, and Emil Hvitfeldt. 2026. *broom: Convert Statistical Objects into Tidy Tibbles*. R package version 1.0.13. <https://doi.org/10.32614/CRAN.package.broom>.

United States Court of Appeals for the Ninth Circuit. n.d. “Data and RSS Feeds.” Public archives of opinions, memoranda and media. Accessed December 13, 2026. <https://www.ca9.uscourts.gov/guides-resources/data/>.

Venables, W. N., and B. D. Ripley. 2002. *Modern Applied Statistics with S*. 4th ed. Springer. <https://www.stats.ox.ac.uk/pub/MASS4/>.

Wickham, Hadley, Mara Averick, Jennifer Bryan, et al. 2019. “Welcome to the tidyverse.” *Journal of Open Source Software* 4 (43): 1686. <https://doi.org/10.21105/joss.01686>.

Wickham, Hadley, and Jennifer Bryan. 2026. *readxl: Read Excel Files*. R package version 1.6.0. <https://doi.org/10.32614/CRAN.package.readxl>.

Zeileis, Achim. 2004. “Econometric Computing with HC and HAC Covariance Matrix Estimators.” *Journal of Statistical Software* 11 (10): 1–17. <https://doi.org/10.18637/jss.v011.i10>.

Zeileis, Achim. 2006. “Object-Oriented Computation of Sandwich Estimators.” *Journal of Statistical Software* 16 (9): 1–16. <https://doi.org/10.18637/jss.v016.i09>.

Zeileis, Achim, and Torsten Hothorn. 2002. “Diagnostic Checking in Regression Relationships.” *R News* 2 (3): 7–10. <https://CRAN.R-project.org/doc/Rnews/>.

Zeileis, Achim, Susanne Köll, and Nathaniel Graham. 2020. “Various Versatile Variances: An Object-Oriented Implementation of Clustered Covariances in R.” *Journal of Statistical Software* 95 (1): 1–36. <https://doi.org/10.18637/jss.v095.i01>.
