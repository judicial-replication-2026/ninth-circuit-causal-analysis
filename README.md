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

The following inventory identifies the data files used or generated during replication, their locations relative to the repository root and their role in constructing the final analytical dataset. Filenames and subpaths in the inventory are relative to the directory identified in each group heading.

Numbered filenames follow the format SS_NN_description.ext, where SS identifies the R script and NN identifies the section within that script. For example, `01_04_full_hearing_archive.rds` originates from Script 01, Section 1.4. This allows files to be traced directly to the relevant stage of the code.

<table>
  <thead>
    <tr>
      <th width="40%">File or folder</th>
      <th width="25%">Source / origin</th>
      <th width="35%">Contents / purpose</th>
    </tr>
  </thead>
  <tbody>
    <tr><td colspan="3"><strong>Raw data — <code>data_<wbr>raw/<wbr></code></strong></td></tr>
    <tr>
      <td><code>media-1.gz</code> to <code>media-4.gz</code></td>
      <td>Ninth Circuit Court Archives</td>
      <td>Hearing records and recording metadata.</td>
    </tr>
    <tr>
      <td><code>opinions-1.gz</code> to <code>opinions-4.gz</code></td>
      <td>Ninth Circuit Court Archives</td>
      <td>Published judicial opinions.</td>
    </tr>
    <tr>
      <td><code>memoranda-1.gz</code> to <code>memoranda-4.gz</code></td>
      <td>Ninth Circuit Court Archives</td>
      <td>Unpublished judicial memoranda.</td>
    </tr>
    <tr>
      <td><code>courtlistener_<wbr>decision_<wbr>search_<wbr>results.csv</code></td>
      <td>CourtListener API</td>
      <td>Supplementary judicial decision search results.</td>
    </tr>
    <tr>
      <td><code>fjc_<wbr>judges.csv</code></td>
      <td>Federal Judicial Center</td>
      <td>Judicial biographies and appointment information.</td>
    </tr>
    <tr><td colspan="3"><strong>Processed data — <code>data_<wbr>processed/<wbr></code></strong></td></tr>
    <tr>
      <td><code>01_<wbr>04_<wbr>full_<wbr>hearing_<wbr>archive.rds</code></td>
      <td>Script 01, Section 1.4</td>
      <td>Combined hearing archive.</td>
    </tr>
    <tr>
      <td><code>01_<wbr>05_<wbr>full_<wbr>decision_<wbr>archive.rds</code></td>
      <td>Script 01, Section 1.5</td>
      <td>Combined decision archive.</td>
    </tr>
    <tr>
      <td><code>01_<wbr>08_<wbr>initial_<wbr>study_<wbr>sample.csv</code></td>
      <td>Script 01, Section 1.8</td>
      <td>Initial hearing-level sample (360 hearings).</td>
    </tr>
    <tr>
      <td><code>01_<wbr>08_<wbr>initial_<wbr>study_<wbr>sample.rds</code></td>
      <td>Script 01, Section 1.8</td>
      <td>R version of the initial sample.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>05_<wbr>eligible_<wbr>hearings.rds</code></td>
      <td>Script 02, Section 2.5</td>
      <td>Eligible hearings after panel exclusions (354 expected).</td>
    </tr>
    <tr>
      <td><code>02_<wbr>06_<wbr>judicial_<wbr>demographics_<wbr>lookup.csv</code></td>
      <td>Script 02, Section 2.6</td>
      <td>Reference data for matching judges to FJC records.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>09_<wbr>verified_<wbr>judicial_<wbr>names.rds</code></td>
      <td>Script 02, Section 2.9</td>
      <td>Verified judicial identities.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>10_<wbr>hearings_<wbr>with_<wbr>demographics.rds</code></td>
      <td>Script 02, Section 2.10</td>
      <td>Hearing records merged with judicial demographics.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>12_<wbr>llm_<wbr>outcome_<wbr>covariates_<wbr>comparison.rds</code></td>
      <td>Script 02, Section 2.12</td>
      <td>Comparison of LLM legal extraction and reference data.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>13_<wbr>verified_<wbr>outcome_<wbr>covariates.rds</code></td>
      <td>Script 02, Section 2.13</td>
      <td>Verified judicial outcomes and legal covariates.</td>
    </tr>
    <tr><td colspan="3"><strong>LLM extraction inputs and outputs — <code>replication_<wbr>output/<wbr></code></strong></td></tr>
    <tr>
      <td><code>02_<wbr>07_<wbr>llm_<wbr>judicial_<wbr>names_<wbr>input/<wbr></code></td>
      <td>Script 02, Section 2.7</td>
      <td>12 expected CSV batches for full-name identification.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>08_<wbr>llm_<wbr>judicial_<wbr>names_<wbr>output/<wbr></code></td>
      <td>ChatGPT / Justia; Section 2.8</td>
      <td>12 expected CSV batches of extracted judicial names.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>11_<wbr>llm_<wbr>outcome_<wbr>covariates_<wbr>input/<wbr></code></td>
      <td>Script 02, Section 2.11</td>
      <td>18 expected CSV batches for outcome and covariate extraction.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>12_<wbr>llm_<wbr>outcome_<wbr>covariates_<wbr>output/<wbr></code></td>
      <td>ChatGPT / Justia; Section 2.12</td>
      <td>18 expected CSV batches of extracted legal data.</td>
    </tr>
    <tr><td colspan="3"><strong>Human verification and validation records — <code>replication_<wbr>output/<wbr></code></strong></td></tr>
    <tr>
      <td><code>02_<wbr>08_<wbr>llm_<wbr>judicial_<wbr>names_<wbr>output/<wbr></code><br><code>02_<wbr>09_<wbr>human_<wbr>verified_<wbr>judicial_<wbr>names.xlsx</code></td>
      <td>Manual verification; Section 2.9</td>
      <td>Human-verified judicial identities.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>12_<wbr>llm_<wbr>outcome_<wbr>covariates_<wbr>output/<wbr></code><br><code>02_<wbr>13_<wbr>human_<wbr>verified_<wbr>outcome_<wbr>covariates.xlsx</code></td>
      <td>Manual verification; Section 2.13</td>
      <td>Human-verified judicial outcomes and legal covariates.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>07_<wbr>judicial_<wbr>names_<wbr>validation_<wbr>reference.csv</code></td>
      <td>Script 02, Section 2.7</td>
      <td>Reference records for name-extraction validation.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>11_<wbr>outcome_<wbr>covariates_<wbr>validation_<wbr>reference.csv</code></td>
      <td>Script 02, Section 2.11</td>
      <td>Reference records for legal-extraction validation.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>12_<wbr>outcome_<wbr>covariates_<wbr>review_<wbr>flags.csv</code></td>
      <td>Script 02, Section 2.12</td>
      <td>Records flagged for manual review.</td>
    </tr>
    <tr>
      <td><code>02_<wbr>12_<wbr>outcome_<wbr>covariates_<wbr>validation_<wbr>stats.csv</code></td>
      <td>Script 02, Section 2.12</td>
      <td>Validation statistics for legal extraction.</td>
    </tr>
    <tr><td colspan="3"><strong>Final analytical datasets — <code>replication_<wbr>output/<wbr></code></strong></td></tr>
    <tr>
      <td><code>02_<wbr>13_<wbr>final_<wbr>analytical_<wbr>dataset.csv</code></td>
      <td>Script 02, Section 2.13</td>
      <td>Final analytical sample (348 expected hearings).</td>
    </tr>
    <tr>
      <td><code>02_<wbr>13_<wbr>hearings_<wbr>excluded_<wbr>missing_<wbr>outcomes.csv</code></td>
      <td>Script 02, Section 2.13</td>
      <td>Hearings excluded for unresolved outcomes (six expected).</td>
    </tr>
    <tr>
      <td><code>02_<wbr>13_<wbr>outcome_<wbr>attrition_<wbr>by_<wbr>treatment.csv</code></td>
      <td>Script 02, Section 2.13</td>
      <td>Outcome attrition summarised by treatment group.</td>
    </tr>
  </tbody>
</table>

<table>
  <thead>
    <tr>
      <th width="40%">File or folder</th>
      <th width="25%">Source / origin</th>
      <th width="35%">Contents / purpose</th>
    </tr>
  </thead>
  <tbody>
    <tr><td colspan="3"><strong>Supporting provenance materials — <code>data_<wbr>provenance/<wbr></code></strong></td></tr>
    <tr>
      <td><code>courtlistener_<wbr>raw_<wbr>24.rds</code></td>
      <td>CourtListener API</td>
      <td>Original 24 API responses retained for provenance.</td>
    </tr>
    <tr>
      <td><code>courtlistener_<wbr>cache/<wbr></code></td>
      <td>CourtListener API</td>
      <td>Cached API responses retained for provenance.</td>
    </tr>
  </tbody>
</table>

These supporting provenance materials are retained for auditing the original extraction and are not required to run the replication scripts.

The original LLM prompts are stored in `llm_prompts/`: `01_Judicial_Names_Prompt.md` and `02_Legal_Classification_Prompt.md`.

## 3. Computational Requirements

### 3.1 Software Requirements

The replication scripts were run using R 4.5.2 (31 October 2025) on macOS Sonoma 14.7.6 (Apple Silicon, ARM64). The following package versions were recorded in the replication environment.

<table>
  <thead>
    <tr>
      <th width="32%">Package</th>
      <th width="18%" align="center">Version</th>
      <th width="32%">Package</th>
      <th width="18%" align="center">Version</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td>tidyverse</td>
      <td align="center">2.0.0</td>
      <td>sandwich</td>
      <td align="center">3.1-1</td>
    </tr>
    <tr>
      <td>lubridate</td>
      <td align="center">1.9.4</td>
      <td>car</td>
      <td align="center">3.1-3</td>
    </tr>
    <tr>
      <td>jsonlite</td>
      <td align="center">2.0.0</td>
      <td>MASS</td>
      <td align="center">7.3-65</td>
    </tr>
    <tr>
      <td>curl</td>
      <td align="center">8.1.0</td>
      <td>broom</td>
      <td align="center">1.0.13</td>
    </tr>
    <tr>
      <td>readxl</td>
      <td align="center">1.6.0</td>
      <td>marginaleffects</td>
      <td align="center">0.32.0</td>
    </tr>
    <tr>
      <td>stringi</td>
      <td align="center">1.8.7</td>
      <td>pROC</td>
      <td align="center">1.19.0.1</td>
    </tr>
    <tr>
      <td>lmtest</td>
      <td align="center">0.9-40</td>
      <td></td>
      <td align="center"></td>
    </tr>
  </tbody>
</table>

### 3.2 LLM Requirements

The original LLM-assisted extraction used OpenAI’s ChatGPT (GPT-6.2), with High thinking effort, in separate runs for judicial names and legal classifications. Exact regeneration of LLM responses is not guaranteed. Replication using the supplied LLM outputs and human-verified records requires no new LLM queries or ChatGPT access.

LLM-assisted judicial name extraction was conducted on 25 November 2026, followed by legal classification extraction on 11 December 2026.

### 3.3 Controlled Randomness

| **Script / section** | **Randomised procedure** | **Seed** |
| --- | --- | --- |
| 3.7 | 5,000 multivariate normal coefficient draws using a heteroskedasticity-consistent (HC3) covariance matrix. | 1 |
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

<table>
  <thead>
    <tr>
      <th width="8%">Script</th>
      <th width="48%">Purpose</th>
      <th width="22%">Input</th>
      <th width="22%">Output</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center"><strong>01</strong></td>
      <td>Reads and standardises the Ninth Circuit hearing and decision archives (optional download). Constructs the video indicator and matches subsequent decisions by appeal number and chronology. Incomplete outcome coverage motivates supplementary CourtListener searches; API request limits prevented exhaustive extraction. The script imports previously extracted API results, rather than calling the API, and assesses remaining missingness.</td>
      <td>12 compressed court archives, <code>courtlistener_<wbr>decision_<wbr>search_<wbr>results.csv</code>.</td>
      <td>Combined hearing and decision archives, initial study sample (360 hearings; CSV and RDS).</td>
    </tr>
    <tr>
      <td align="center"><strong>02</strong></td>
      <td>Corrects two panel records and retains eligible three-judge hearings. Prepares batches for LLM identification of full judicial names from Justia court documents. Validates names, applies human corrections and matches identities to FJC appointment records to construct panel characteristics. A second Justia-only LLM extraction obtains precedent status, case type and case origin. Checks classifications, prioritises human-verified non-missing entries, and assesses missingness and outcome attrition. Imports saved LLM outputs. No live LLM calls are made.</td>
      <td>Initial sample RDS, <code>fjc_<wbr>judges.csv</code>, saved judicial-name and legal LLM results, two human-verification workbooks.</td>
      <td>Eligible hearing dataset, FJC lookup, LLM input batches and validation records, verified judicial and legal data, final analytical CSV (348 hearings), excluded-outcome CSV and attrition summary.</td>
    </tr>
    <tr>
      <td align="center"><strong>03</strong></td>
      <td>Produces descriptive statistics and covariate balance tests on the eligible sample. Estimates three logistic models: unadjusted, judicial controls, and judicial and legal controls. Uses 5,000 coefficient simulations for reference-profile probability changes, and average probability comparisons for unadjusted and adjusted effects.</td>
      <td>Final analytical CSV, excluded-outcome CSV.</td>
      <td>Descriptive and balance tables, log-odds regression table, probability changes and plot, unadjusted and adjusted effect estimates.</td>
    </tr>
    <tr>
      <td align="center"><strong>04</strong></td>
      <td>Examines potential non-compliance through longitudinal analysis of monthly non-recording rates, extrapolating a quasi-binomial 2015 trend back to the study period. Assesses outcome attrition by treatment, Fisher’s exact test and extreme-bound analysis.</td>
      <td>Full hearing archive RDS, final analytical CSV, excluded-outcome CSV.</td>
      <td>Backward-extrapolation table and plot, attrition rates, extreme bounds, Fisher’s exact test results (console).</td>
    </tr>
    <tr>
      <td align="center"><strong>05</strong></td>
      <td>Provides supplementary predictive analysis for the appendix, focusing on Model 3 relative to the simpler specifications. Uses a random 50:50 training/test split and training-derived Youden thresholds to evaluate held-out performance.</td>
      <td>Final analytical CSV.</td>
      <td>Predictive performance table (error rate, sensitivity, specificity and AUC), ROC curves.</td>
    </tr>
  </tbody>
</table>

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
| Average marginal effects | 3.6 | `03_06_average_marginal_effects.csv` | TBD |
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
