
# 02. NINTH CIRCUIT: DATA EXTRACTION (With LLM)
# Study period: 1 August – 31 December 2014





# 2.1 Load packages and existing dataset
library(tidyverse)
library(lubridate)
library(readxl)

DATA_DIR <- "data_raw"
PROCESSED_DIR <- "data_processed"
OUT_DIR <- "replication_output"

dir.create(OUT_DIR, showWarnings = FALSE)

ninth_circuit_pre_panel_clean <- readRDS(
  file.path(PROCESSED_DIR, "01_08_initial_study_sample.rds"))

stopifnot(nrow(ninth_circuit_pre_panel_clean) == 360)





# 2.2 Separate judicial panel names
# Split comma-separated names, retaining suffixes where present.
split_judges <- function(x) {
  if (is.na(x) || !nzchar(trimws(x))) return(character(0))
  x <- str_to_upper(str_squish(x))
  x <- str_replace_all(x,
                       ",\\s*(JR\\.?|SR\\.?|II|III|IV|V)(?=\\s*,|\\s*$)", " \\1")
  names <- str_trim(str_split(x, ",")[[1]])
  names[nzchar(names)]}

panel_data <- ninth_circuit_pre_panel_clean |>
  mutate(
    case_panel_original = case_panel,
    panel_names = map(case_panel, split_judges),
    n_panel_names_original = lengths(panel_names))

# Identify panels that do not contain exactly three names.
panel_exceptions <- panel_data |>
  filter(n_panel_names_original != 3L) |>
  select(-panel_names)

print(panel_exceptions |>
        select(hearing_id, case_num, case_name, case_panel,
               n_panel_names_original), n = Inf, width = Inf)





# 2.3 Manually correct the two four-name panels
# Identify the two investigated hearings by appeal number and date
vermaak <- str_detect(coalesce(panel_data$case_num, ""),
                      "\\b(13-50096|13-50097|13-50240|13-50241)\\b")
nathanson <- str_detect(coalesce(panel_data$case_num, ""),
                        "\\b13-56410\\b")

# Sources used to establish the deciding panels:
# https://law.justia.com/cases/federal/appellate-courts/ca9/13-50096/13-50096-2014-10-20.html
# https://law.justia.com/cases/federal/appellate-courts/ca9/13-56410/13-56410-2014-10-30.html

# Correct the two investigated panels
panel_data <- panel_data |>
  mutate(
    panel_corrected = (vermaak | nathanson) &
      hearing_date %in% as.Date("2014-10-07") &
      n_panel_names_original == 4L,
    case_panel = if_else(panel_corrected,
                         "TALLMAN, BEA, FRIEDLAND", case_panel),
    panel_names = map(case_panel, split_judges),
    n_panel_names_listed = lengths(panel_names))

stopifnot(sum(panel_data$panel_corrected) == 2L)

# Inspect the two corrected observations
panel_corrections <- panel_data |>
  filter(panel_corrected) |>
  select(-panel_names)

View(panel_corrections)





# 2.4 Retain three-judge panels and construct judge variables
# Record excluded hearings before restricting the sample.
excluded_panels <- panel_data |>
  filter(n_panel_names_listed != 3L) |>
  select(-panel_names)

# Calculate sample retention by treatment status.
panel_retention <- panel_data |>
  group_by(video) |>
  summarise(
    original_n = n(),
    retained_n = sum(n_panel_names_listed == 3L),
    excluded_n = original_n - retained_n,
    retention_rate = retained_n / original_n,
    .groups = "drop")
print(panel_retention)

# Retain only three-judge panels and extract individual names.
ninth_circuit_pre_llm <- panel_data |>
  filter(n_panel_names_listed == 3L) |>
  mutate(
    judge_1 = map_chr(panel_names, ~ .x[1]),
    judge_2 = map_chr(panel_names, ~ .x[2]),
    judge_3 = map_chr(panel_names, ~ .x[3])) |>
  select(-panel_names) |>
  relocate(judge_1, judge_2, judge_3, .after = case_panel)





# 2.5 Validate and save the pre-LLM dataset
# Validate the cleaned research sample
stopifnot(
  nrow(ninth_circuit_pre_llm) == 354,
  !anyDuplicated(ninth_circuit_pre_llm$hearing_id),
  all(ninth_circuit_pre_llm$n_panel_names_listed == 3),
  !anyNA(ninth_circuit_pre_llm[c("judge_1", "judge_2", "judge_3")]))
# Check the remaining treatment and control observations
table(ninth_circuit_pre_llm$video)

# Save the cleaned dataset
saveRDS(
  ninth_circuit_pre_llm,
  file.path(PROCESSED_DIR, "02_05_eligible_hearings.rds"))

# Inspect the final dataset
View(ninth_circuit_pre_llm)





# 2.6 Judicial Demographics Lookup
# Load the Federal Judicial Center dataset
judges <- read.csv(file.path(DATA_DIR, "fjc_judges.csv"),check.names = FALSE, colClasses = "character", na.strings = c("", "NA"))

# Identify judicial appointment variables
appointments <- "^(Court Name|Party of Appointing President|Commission Date|Termination Date) \\([0-9]+\\)$"

# Construct the judicial reference dataset
judge_lookup <- judges |>
  select(nid, `First Name`, `Middle Name`, `Last Name`,
         Gender, `Race or Ethnicity`, matches(appointments)) |>
  pivot_longer(matches(appointments),
               names_to = c(".value", "appointment"),
               names_pattern = "^(.*) \\(([0-9]+)\\)$") |>
  transmute(
    judge_id = nid,
    first_name = `First Name`,
    middle_name = `Middle Name`,
    surname = `Last Name`,
    full_name = if_else(
      is.na(first_name) | is.na(surname), NA_character_,
      str_squish(paste(first_name, coalesce(middle_name, ""), surname))),
    gender = Gender,
    race_ethnicity = `Race or Ethnicity`,
    appointing_party = `Party of Appointing President`,
    court = `Court Name`,
    appointment,
    commission_date = coalesce(mdy(`Commission Date`, quiet = TRUE),
                               ymd(`Commission Date`, quiet = TRUE)),
    termination_date = coalesce(mdy(`Termination Date`, quiet = TRUE),
                                ymd(`Termination Date`, quiet = TRUE)),
    date_uncertain = is.na(commission_date) |
      (!is.na(`Termination Date`) & is.na(termination_date)) |
      coalesce(termination_date < commission_date, FALSE)) |>
  # Retain judges potentially serving during the study period
  filter(str_detect(court, regex("Court of Appeals|District Court",
                                 ignore_case = TRUE)),
         date_uncertain | commission_date <= as.Date("2014-12-31"),
         date_uncertain | is.na(termination_date) |
           termination_date >= as.Date("2014-08-01")) |>
  distinct() |>
  arrange(surname, first_name, commission_date)

# Save and inspect the judicial reference dataset
write_csv(judge_lookup, file.path(PROCESSED_DIR, "02_06_judicial_demographics_lookup.csv"))






# 2.7 Prepare LLM Inputs and Validation Reference
# Load the cleaned hearing dataset
hearings_pre_llm <- readRDS(
  file.path(PROCESSED_DIR, "02_05_eligible_hearings.rds"))

# Create folders for judicial demographic LLM extraction
dir.create(file.path(OUT_DIR, "02_07_llm_judicial_names_input"), showWarnings = FALSE)
dir.create(file.path(OUT_DIR, "02_08_llm_judicial_names_output"), showWarnings = FALSE)

# Select identifying information and divide into batches
# Withhold treatment status and existing answers
llm_batches <- hearings_pre_llm |>
  select(hearing_id, case_num, case_name,
         hearing_date, hearing_location) |>
  arrange(hearing_id) |>
  mutate(batch = ceiling(hearing_id / 30)) |>
  split(~ batch)

# Save each batch for manual submission to ChatGPT
for (i in names(llm_batches)) {
  write_csv(
    llm_batches[[i]] |> select(-batch),
    file.path(OUT_DIR, "02_07_llm_judicial_names_input",
              sprintf("ChatGPT_6.2_Demographics_Part_%02d.csv",
                      as.integer(i))))}

# Preserve existing answers for independent validation
llm_reference <- hearings_pre_llm |>
  select(hearing_id, case_num, hearing_date, video,
         judge_1, judge_2, judge_3,
         case_type, case_origin, precedent,
         outcome_status, source_url,
         any_of(c("case_panel_original", "panel_corrected",
                  "panel_correction_reason", "panel_correction_source")))

write_csv(llm_reference,
          file.path(OUT_DIR, "02_07_judicial_names_validation_reference.csv"))

# Confirm that all hearings have been exported
stopifnot(sum(sapply(llm_batches, nrow)) == 354)
print(sapply(llm_batches, nrow))





# 2.8 LLM Judicial Extraction and Validation
llm_folder <- file.path(OUT_DIR, "02_08_llm_judicial_names_output")
# Import and combine the 12 existing LLM outputs
llm_files <- file.path(llm_folder,
                       sprintf("ChatGPT_6.2_Dataset_Part_%02d_Outcome.csv", 1:12))
stopifnot(all(file.exists(llm_files)))
llm_results <- map_dfr(llm_files, read_csv,
                       col_types = cols(hearing_id = col_integer(),
                                        review_required = col_integer(),
                                        .default = col_character()))

# Check for duplication and unexpected hearing IDs
stopifnot(
  !anyNA(llm_results$hearing_id),
  !anyDuplicated(llm_results$hearing_id),
  !anyDuplicated(llm_reference$hearing_id),
  all(llm_results$hearing_id %in% llm_reference$hearing_id))

# Construct order-independent surname keys
panel_key <- function(...) {
  names <- c(...) |>
    stringi::stri_trans_general("Latin-ASCII") |>
    str_to_upper() |>
    str_replace_all("[.,]", " ") |>
    str_squish() |>
    str_remove("\\s+(JR|SR|II|III|IV|V)$") |>
    str_extract("\\S+$")
  if (anyNA(names)) return(NA_character_)
  paste(sort(names), collapse = " | ")}

# Lock-and-key validation
llm_comparison <- llm_reference |>
  select(hearing_id, case_num, hearing_date, video,
         judge_1, judge_2, judge_3) |>
  rename(case_num_original = case_num) |>
  mutate(case_num_original = as.character(case_num_original)) |>
  left_join(
    llm_results |>
      select(hearing_id, case_num, review_required,
             judge_1_full_name, judge_2_full_name,
             judge_3_full_name) |>
      rename(case_num_llm = case_num) |>
      mutate(output_present = TRUE),
    by = "hearing_id") |>
  rowwise() |>
  mutate(
    original_panel = panel_key(judge_1, judge_2, judge_3),
    llm_panel = panel_key(judge_1_full_name,
                          judge_2_full_name,
                          judge_3_full_name),
    match_status = case_when(
      is.na(output_present) ~ "Missing output",
      is.na(case_num_llm) | is.na(case_num_original) |
        case_num_original != case_num_llm ~ "Case number mismatch",
      is.na(original_panel) ~ "Missing reference",
      is.na(llm_panel) ~ "Incomplete extraction",
      original_panel == llm_panel ~ "Surname match",
      TRUE ~ "Mismatch"),
    panel_match = case_when(
      match_status == "Surname match" ~ 1L,
      match_status == "Mismatch" ~ 0L,
      TRUE ~ NA_integer_)) |>
  ungroup()

# LLM validation statistics
llm_validation_stats <- llm_comparison |>
  summarise(
    total_hearings = n(),
    missing_outputs = sum(is.na(output_present)),
    complete_extractions = sum(!is.na(llm_panel)),
    incomplete_extractions = sum(is.na(llm_panel)),
    successful_matches = sum(panel_match == 1, na.rm = TRUE),
    mismatches = sum(panel_match == 0, na.rm = TRUE),
    case_number_mismatches = sum(match_status == "Case number mismatch"),
    missing_references = sum(match_status == "Missing reference"),
    extraction_coverage = complete_extractions / total_hearings,
    surname_agreement = mean(panel_match, na.rm = TRUE),
    overall_match_rate = successful_matches / total_hearings)

View(llm_validation_stats)

# Identify hearings requiring human verification
llm_problems <- llm_comparison |>
  filter(match_status != "Surname match" |
           is.na(review_required) | review_required != 0)

View(llm_problems)





# 2.9 Human Verification and Final Judicial Identities
# Import existing manually verified Excel spreadsheet
name_cols <- c("judge_1_full_name", "judge_2_full_name",
               "judge_3_full_name")
human_overrides <- read_excel(
  file.path(llm_folder, "02_09_human_verified_judicial_names.xlsx"),
  col_types = "text", na = c("", "NA")) |>
  select(hearing_id, all_of(name_cols)) |>
  mutate(hearing_id = as.integer(hearing_id))

# Validate human corrections
stopifnot(
  !anyNA(human_overrides$hearing_id),
  !anyDuplicated(human_overrides$hearing_id),
  all(human_overrides$hearing_id %in% llm_comparison$hearing_id),
  !anyNA(human_overrides[name_cols]),
  all(nzchar(trimws(as.matrix(human_overrides[name_cols])))))

# Replace LLM names with human-verified names where available
llm_corrected <- llm_comparison |>
  left_join(human_overrides, by = "hearing_id",
            suffix = c("", "_human")) |>
  mutate(
    human_override = hearing_id %in% human_overrides$hearing_id,
    judge_1_final = coalesce(judge_1_full_name_human, judge_1_full_name),
    judge_2_final = coalesce(judge_2_full_name_human, judge_2_full_name),
    judge_3_final = coalesce(judge_3_full_name_human, judge_3_full_name),
    identity_source = if_else(human_override,
                              "Human verification", "LLM extraction"))

# Construct final judicial identities
llm_final_names <- llm_corrected |>
  select(hearing_id, case_num_original, hearing_date,
         judge_1_final, judge_2_final, judge_3_final,
         identity_source) |>
  arrange(hearing_id)

# Check remaining incomplete panels and uncorrected review flags
stopifnot(nrow(filter(llm_final_names, if_any(ends_with("_final"), ~ is.na(.x) | trimws(.x) == ""))) == 0)
stopifnot(all(llm_corrected$human_override | (llm_corrected$match_status %in% "Surname match" & llm_corrected$review_required %in% 0L)))
table(llm_final_names$identity_source)

# Save final judicial identities
saveRDS(llm_final_names, file.path(PROCESSED_DIR, "02_09_verified_judicial_names.rds"))
View(llm_final_names)






# 2.10 Judicial Demographics and Panel Composition

# Standardise judicial names
normalise_name <- function(x) {
  x |>
    stringi::stri_trans_general("Latin-ASCII") |>
    str_to_lower() |>
    str_replace_all("[^a-z ]", " ") |>
    str_squish() |>
    str_remove("\\s+(jr|sr|ii|iii|iv|v)$")
}

# Extract substantive first and middle name components
name_tokens <- function(x) {
  tokens <- unlist(str_split(normalise_name(x), "\\s+"))
  unique(tokens[!is.na(tokens) & nchar(tokens) > 1])
}

# Prepare existing judicial lookup
judge_lookup <- judge_lookup |>
  mutate(
    name_key = normalise_name(full_name),
    surname_key = normalise_name(surname),
    given_names = map(
      paste(coalesce(first_name, ""),
            coalesce(middle_name, "")),
      name_tokens)
  )

# Loose-coupling judicial identity matching
match_judge <- function(name, date) {
  
  key <- normalise_name(name)
  tokens <- unlist(str_split(key, "\\s+"))
  given <- tokens[-length(tokens)]
  last <- tail(tokens, 1)
  
  no_match <- tibble(
    judge_id = NA_character_,
    matched_name = NA_character_,
    gender = NA_character_,
    race_ethnicity = NA_character_,
    appointing_party = NA_character_,
    match_method = "Unresolved")
  if (is.na(key) || length(tokens) < 2)
    return(no_match)
  # Retain judges eligible on the hearing date
  eligible <- judge_lookup |>
    filter(
      !is.na(judge_id),
      !date_uncertain,
      commission_date <= date,
      is.na(termination_date) | termination_date >= date
    ) |>
    mutate(
      surname_match =
        str_extract(surname_key, "\\S+$") == last,
      given_matches = map_int(
        given_names,
        ~ length(intersect(.x, given))),
      full_match = name_key == key)
  
  # Accept matching surname and first OR middle name
  candidates <- eligible |>
    filter(full_match | (surname_match & given_matches >= 1))
  method <- "Surname + given name"
  # Use exact full name to resolve competing candidates
  if (any(candidates$full_match)) {
    candidates <- candidates |> filter(full_match)
    method <- "Full name"}
  # Consider first and middle names where surnames differ
  if (nrow(candidates) == 0) {
    candidates <- eligible |>
      filter(given_matches >= 2)
    method <- "First + middle only"}
  # Require one unique judicial identity
  if (n_distinct(candidates$judge_id) != 1)
    return(no_match)
  # Prefer Ninth Circuit appointment where applicable
  ninth <- candidates |>
    filter(str_detect(court, "Court of Appeals.*Ninth Circuit"))
  if (nrow(ninth) > 0)
    candidates <- ninth
  candidates <- candidates |>
    distinct(judge_id, gender, race_ethnicity,
             appointing_party, .keep_all = TRUE)
  if (nrow(candidates) != 1)
    return(no_match)
  candidates |>
    transmute(
      judge_id,
      matched_name = full_name,
      gender,
      race_ethnicity,
      appointing_party,
      match_method = method)}

# Match each judge against the judicial lookup
judge_panels <- llm_final_names |>
  select(hearing_id, hearing_date, ends_with("_final")) |>
  pivot_longer(
    ends_with("_final"),
    names_to = "judge_position",
    values_to = "judge_name"
  ) |>
  mutate(hearing_date = as.Date(hearing_date))

judge_panels <- bind_cols(
  judge_panels,
  map2_dfr(judge_panels$judge_name,
           judge_panels$hearing_date,
           match_judge))

# Summarise matching success
print(count(judge_panels, match_method))

# Manually approved surname discrepancies, if required
approved_matches <- character(0)

unmatched_judges <- judge_panels |>
  filter(
    is.na(judge_id) |
      (match_method == "First + middle only" &
         !paste(judge_name, judge_id, sep = " | ") %in%
         approved_matches)
  ) |>
  distinct(judge_name, matched_name, judge_id, match_method)

print(unmatched_judges, n = Inf)

# Construct demographic variables and save validated dataset
{stopifnot(nrow(unmatched_judges) == 0)
  judge_panels <- judge_panels |>
    mutate(
      female = case_when(
        gender == "Female" ~ 1L,
        gender == "Male" ~ 0L,
        TRUE ~ NA_integer_),
      minority = case_when(
        str_to_lower(str_squish(race_ethnicity)) == "white" ~ 0L,
        str_detect(str_to_lower(race_ethnicity),
                   "african american|black|asian|hispanic|latino|latina|american indian|alaska native|pacific islander|native hawaiian|multiracial") ~ 1L,
        TRUE ~ NA_integer_),
      democratic = case_when(
        appointing_party == "Democratic" ~ 1L,
        appointing_party == "Republican" ~ 0L,
        TRUE ~ NA_integer_))
  
  # Validate judicial identities and demographic coverage
  stopifnot(
    !anyNA(judge_panels[c("female", "minority", "democratic")]),
    all(count(judge_panels, hearing_id)$n == 3),
    !anyDuplicated(judge_panels[c("hearing_id", "judge_id")]))
  
  # Construct hearing-level demographic variables
  panel_demographics <- judge_panels |>
    group_by(hearing_id) |>
    summarise(
      panel_n_female = sum(female),
      panel_n_minority = sum(minority),
      panel_n_democratic = sum(democratic),
      panel_has_female = as.integer(any(female == 1)),
      panel_has_minority = as.integer(any(minority == 1)),
      .groups = "drop")
  
  # Merge into existing pre-LLM hearing dataset
  stopifnot(setequal(hearings_pre_llm$hearing_id,
                     panel_demographics$hearing_id))
  ninth_circuit_demographics <- hearings_pre_llm |>
    select(-any_of(c("panel_has_female", "panel_has_minority",
                     "panel_has_black", "panel_n_democratic"))) |>
    left_join(panel_demographics, by = "hearing_id",
              relationship = "one-to-one")
  stopifnot(nrow(ninth_circuit_demographics) == 354)
  saveRDS(ninth_circuit_demographics,
          file.path(PROCESSED_DIR, "02_10_hearings_with_demographics.rds"))}

View(ninth_circuit_demographics)





# 2.11 Prepare LLM Legal Extraction Inputs
# Select identifying information without revealing existing answers
legal_llm_input <- ninth_circuit_demographics |>
  select(hearing_id, case_num, case_name, hearing_date) |>
  arrange(hearing_id)

stopifnot(nrow(legal_llm_input) == 354,
          !anyNA(legal_llm_input$hearing_id),
          !anyDuplicated(legal_llm_input$hearing_id))

# Create folders for manual LLM extraction
legal_input_dir <- file.path(OUT_DIR, "02_11_llm_outcome_covariates_input")
legal_output_dir <- file.path(OUT_DIR, "02_12_llm_outcome_covariates_output")

dir.create(legal_input_dir, showWarnings = FALSE)
dir.create(legal_output_dir, showWarnings = FALSE)

# Divide hearings into batches of 20 original hearing IDs
legal_llm_batches <- legal_llm_input |>
  mutate(batch = ceiling(hearing_id / 20)) |>
  split(~ batch)

# Export batches for manual submission to ChatGPT
for (i in names(legal_llm_batches)) {
  write_csv(
    legal_llm_batches[[i]] |> select(-batch),
    file.path(legal_input_dir,
              sprintf("ChatGPT_6.2_Legal_Dataset_Part_%02d.csv",
                      as.integer(i))))}

# Preserve existing answers separately for validation
legal_llm_reference <- ninth_circuit_demographics |>
  select(hearing_id, case_num, hearing_date, video,
         precedent, case_type, case_origin,
         outcome_status, source_url)

write_csv(legal_llm_reference,
          file.path(OUT_DIR, "02_11_outcome_covariates_validation_reference.csv"))

# Confirm that all hearings have been exported
stopifnot(sum(map_int(legal_llm_batches, nrow)) == 354,
          length(legal_llm_batches) == 18)
print(map_int(legal_llm_batches, nrow))





# 2.12 LLM Legal Extraction and Validation
# Import and combine existing LLM outputs
legal_files <- file.path(
  legal_output_dir,
  sprintf("ChatGPT_6.2_Legal_Dataset_Part_%02d_Outcome.csv", 1:18))
stopifnot(all(file.exists(legal_files)))
legal_llm_results <- map_dfr(legal_files, read_csv,
                             na = c("", "NA", "N/A"),
                             col_types = cols(hearing_id = col_integer(),
                                              .default = col_character())) |>
  arrange(hearing_id)

# Check missing observations and duplication
stopifnot(
  !anyNA(legal_llm_results$hearing_id),
  !anyDuplicated(legal_llm_results$hearing_id),
  setequal(legal_llm_results$hearing_id,
           legal_llm_reference$hearing_id))

# Standardise legal classifications
normalise_text <- function(x) {
  x <- str_to_lower(str_squish(as.character(x)))
  replace(x, x %in% c("", "na", "n/a", "unknown", "unresolved"),
          NA_character_)}

# Consolidate case origin into three categories
classify_origin <- function(x) {
  x <- normalise_text(x)
  case_when(
    is.na(x) ~ NA_character_,
    str_detect(x, "board of immigration appeals|^bia$") ~
      "Board of Immigration Appeals",
    str_detect(x, "district court") ~ "District Court",
    TRUE ~ "Other")}

# Define permitted case type classifications
valid_case_types <- normalise_text(c(
  "Agency", "Bankruptcy", "Civil", "Criminal",
  "Habeas", "Original proceeding", "Prisoner",
  "Prisoner death penalty", "Tax Court"))

# Compare original and LLM classifications
compare_values <- function(original, llm, valid_case) {
  case_when(
    !valid_case ~ "Case number mismatch",
    is.na(original) & is.na(llm) ~ "Both missing",
    is.na(llm) ~ "Incomplete extraction",
    is.na(original) ~ "No reference available",
    original == llm ~ "Match",
    TRUE ~ "Mismatch")}

#  Compare LLM outputs against existing observations
outcome_case_covariates_llm_comparison <- legal_llm_reference |>
  select(-outcome_status) |>
  mutate(case_num = as.character(case_num)) |>
  left_join(legal_llm_results,
            by = "hearing_id",
            suffix = c("_original", "_llm"),
            relationship = "one-to-one") |>
  mutate(
    # Validate case identification
    case_number_match =
      !is.na(case_num_original) & !is.na(case_num_llm) &
      str_trim(case_num_original) == str_trim(case_num_llm),
    # Standardise precedent
    precedent_original = as.character(precedent_original),
    precedent_llm_clean = if_else(
      precedent_llm %in% c("0", "1"),
      precedent_llm, NA_character_),
    # Standardise case type
    type_original = normalise_text(case_type_original),
    type_llm = normalise_text(case_type_llm),
    type_llm = if_else(type_llm %in% valid_case_types,
                       type_llm, NA_character_),
    # Standardise case origin
    origin_original = classify_origin(case_origin_original),
    origin_llm = classify_origin(case_origin_llm),
    # Check decision chronology
    decision_date = ymd(decision_date, quiet = TRUE),
    date_problem = is.na(decision_date) |
      decision_date < as.Date(hearing_date),
    # Compare the three legal variables
    precedent_match = compare_values(
      precedent_original, precedent_llm_clean, case_number_match),
    case_type_match = compare_values(
      type_original, type_llm, case_number_match),
    case_origin_match = compare_values(
      origin_original, origin_llm, case_number_match))

# Calculate LLM validation statistics
validation_stats <- function(variable, original, llm, status) {
  reference <- sum(!is.na(original))
  matches <- sum(status == "Match")
  mismatches <- sum(status == "Mismatch")
  comparable <- matches + mismatches
  tibble(
    variable = variable,
    total_hearings = length(llm),
    reference_available = reference,
    complete_extractions = sum(!is.na(llm)),
    missing_extractions = sum(is.na(llm)),
    comparable_observations = comparable,
    successful_matches = matches,
    mismatches = mismatches,
    extraction_coverage = mean(!is.na(llm)),
    conditional_agreement = ifelse(
      comparable > 0, matches / comparable, NA_real_),
    reference_match_rate = ifelse(
      reference > 0, matches / reference, NA_real_))}

# Produce a single validation table for all three variables
outcome_case_covariates_llm_validation_stats <- with(outcome_case_covariates_llm_comparison, bind_rows(
  validation_stats("Precedent",
                   precedent_original,
                   precedent_llm_clean,
                   precedent_match),
  validation_stats("Case type",
                   type_original,
                   type_llm,
                   case_type_match),
  validation_stats("Case origin (grouped)",
                   origin_original,
                   origin_llm,
                   case_origin_match)))

View(outcome_case_covariates_llm_validation_stats)

# Identify hearings requiring human verification
outcome_case_covariates_llm_review_flags <- outcome_case_covariates_llm_comparison |>
  mutate(
    missing_information = is.na(precedent_llm_clean) |
      is.na(type_llm) | is.na(origin_llm),
    classification_disagreement = if_any(
      c(precedent_match, case_type_match, case_origin_match),
      ~ .x == "Mismatch"),
    llm_flagged = is.na(review_required) |
      review_required != "0",
    evidence_missing = is.na(normalise_text(source_url_llm)) |
      is.na(normalise_text(evidence_quote))) |>
  filter(missing_information |
           classification_disagreement |
           llm_flagged |
           !case_number_match |
           date_problem |
           evidence_missing)

# Summarise reasons for human verification
outcome_case_covariates_llm_review_summary <- outcome_case_covariates_llm_review_flags |>
  summarise(
    total_flagged = n(),
    missing_information = sum(missing_information),
    classification_disagreement = sum(classification_disagreement),
    llm_flagged = sum(llm_flagged),
    case_number_problems = sum(!case_number_match),
    date_problems = sum(date_problem),
    evidence_missing = sum(evidence_missing))

View(outcome_case_covariates_llm_review_summary)
View(outcome_case_covariates_llm_review_flags)

# Confirm the original sample has been preserved
stopifnot(nrow(outcome_case_covariates_llm_comparison) == 354,
          !anyDuplicated(outcome_case_covariates_llm_comparison$hearing_id))
# Save the intermediate legal extraction dataset
saveRDS(outcome_case_covariates_llm_comparison,
        file.path(PROCESSED_DIR, "02_12_llm_outcome_covariates_comparison.rds"))

# Save hearings requiring human verification and pre-human-intervention validation statistics
write_csv(
  outcome_case_covariates_llm_review_flags,
  file.path(OUT_DIR, "02_12_outcome_covariates_review_flags.csv"))
write_csv(
  outcome_case_covariates_llm_validation_stats,
  file.path(OUT_DIR, "02_12_outcome_covariates_validation_stats.csv"))






# 2.13 Human Verification and Final Analytical Dataset
# Import human-verified outcome and case covariates
outcome_case_covariates_human_verified <- read_excel(
  file.path(legal_output_dir, "02_13_human_verified_outcome_covariates.xlsx"),
  col_types = "text",
  na = "") |>
  select(case_num, precedent_checked,
         case_type_checked, case_origin_checked) |>
  mutate(across(everything(), ~ na_if(str_squish(.x), "")))

# Validate human corrections
stopifnot(
  !anyNA(outcome_case_covariates_human_verified$case_num),
  !anyDuplicated(outcome_case_covariates_human_verified$case_num),
  all(outcome_case_covariates_human_verified$case_num %in%
        outcome_case_covariates_llm_comparison$case_num_original))

# Ensure case numbers uniquely identify corrected hearings
corrected_cases <- outcome_case_covariates_llm_comparison |>
  filter(case_num_original %in%
           outcome_case_covariates_human_verified$case_num)

stopifnot(!anyDuplicated(corrected_cases$case_num_original))

# Validate manually verified classifications
type_labels <- c(
  "Agency", "Bankruptcy", "Civil", "Criminal",
  "Habeas", "Original proceeding", "Prisoner",
  "Prisoner death penalty", "Tax Court")

stopifnot(
  all(na.omit(normalise_text(
    outcome_case_covariates_human_verified$precedent_checked
  )) %in% c("0", "1")),
  all(na.omit(normalise_text(
    outcome_case_covariates_human_verified$case_type_checked
  )) %in% valid_case_types))

# Apply human verification to LLM classifications
outcome_case_covariates_final <- outcome_case_covariates_llm_comparison |>
  left_join(outcome_case_covariates_human_verified,
            by = c("case_num_original" = "case_num"),
            relationship = "many-to-one") |>
  mutate(
    # Prioritise human-verified classifications
    precedent_final = if_else(
      !is.na(precedent_checked),
      normalise_text(precedent_checked),
      if_else(case_number_match,
              precedent_llm_clean, NA_character_)),
    case_type_final = if_else(
      !is.na(case_type_checked),
      normalise_text(case_type_checked),
      if_else(case_number_match,
              type_llm, NA_character_)),
    case_origin_final = if_else(
      !is.na(case_origin_checked),
      classify_origin(case_origin_checked),
      if_else(case_number_match,
              origin_llm, NA_character_)),
    # Standardise final classifications
    precedent_final = as.integer(precedent_final),
    case_type_final = type_labels[
      match(case_type_final, str_to_lower(type_labels))],
    human_override = !is.na(precedent_checked) |
      !is.na(case_type_checked) |
      !is.na(case_origin_checked))

# Identify flagged hearings absent from human verification
outcome_case_covariates_unreviewed <- outcome_case_covariates_llm_review_flags |>
  filter(!case_num_original %in%
           outcome_case_covariates_human_verified$case_num)

if (nrow(outcome_case_covariates_unreviewed) > 0L) {
  warning("Some flagged hearings are absent from human verification.")}

# Confirm the original sample has been preserved
stopifnot(
  nrow(outcome_case_covariates_final) == 354,
  !anyDuplicated(outcome_case_covariates_final$hearing_id),
  setequal(outcome_case_covariates_final$hearing_id,
           ninth_circuit_demographics$hearing_id))

# Combine final outcome and case covariates with judicial demographics
ninth_circuit_complete <- ninth_circuit_demographics |>
  left_join(
    llm_final_names |>
      select(hearing_id, judge_1_final, judge_2_final, judge_3_final),
    by = "hearing_id",
    relationship = "one-to-one") |>
  select(hearing_id, case_num, case_name,
         hearing_date, hearing_location, video,
         judge_1_final, judge_2_final, judge_3_final,
         panel_n_female, panel_n_minority,
         panel_has_female, panel_has_minority,
         panel_n_democratic) |>
  left_join(
    outcome_case_covariates_final |>
      transmute(hearing_id,
                precedent = precedent_final,
                case_type = case_type_final,
                case_origin = case_origin_final),
    by = "hearing_id",
    relationship = "one-to-one") |>
  relocate(precedent, case_type, case_origin, .after = video) |>
  arrange(hearing_id)

# Confirm the original sample has been preserved
stopifnot(nrow(ninth_circuit_complete) == 354,
          !anyDuplicated(ninth_circuit_complete$hearing_id))

# Identify hearings with missing outcomes
excluded_missing_outcomes <- ninth_circuit_complete |>
  filter(is.na(precedent))
View(excluded_missing_outcomes)

if (nrow(excluded_missing_outcomes) != 6L) {
  warning("Expected six missing outcomes. Check exclusions.")}

# Examine attrition by treatment group
final_attrition_summary <- ninth_circuit_complete |>
  group_by(video) |>
  summarise(
    original_hearings = n(),
    missing_outcome = sum(is.na(precedent)),
    retained_hearings = sum(!is.na(precedent)),
    attrition_rate = missing_outcome / original_hearings,
    retention_rate = retained_hearings / original_hearings,
    .groups = "drop")
View(final_attrition_summary)

# Construct final analytical dataset
ninth_circuit_final_analytical_dataset <- ninth_circuit_complete |>
  filter(!is.na(precedent)) |>
  arrange(hearing_id)

# Check final missing observations
final_missing_values <- ninth_circuit_final_analytical_dataset |>
  summarise(across(everything(), ~ sum(is.na(.x)))) |>
  pivot_longer(everything(),
               names_to = "variable",
               values_to = "missing_values")
View(final_missing_values)

# Validate final analytical dataset
stopifnot(
  !anyDuplicated(ninth_circuit_final_analytical_dataset$hearing_id),
  all(ninth_circuit_final_analytical_dataset$precedent %in% c(0, 1)),
  nrow(ninth_circuit_final_analytical_dataset) +
    nrow(excluded_missing_outcomes) == 354,
  !anyNA(ninth_circuit_final_analytical_dataset |>
           select(video, precedent, case_type, case_origin,
                  panel_has_female, panel_has_minority,
                  panel_n_democratic)))

# Summarise final sample construction
cat("Original sample:", nrow(ninth_circuit_pre_panel_clean), "\n")
cat("Excluded non-three-judge panels:", nrow(excluded_panels), "\n")
cat("Eligible sample:", nrow(ninth_circuit_complete), "\n")
cat("Excluded missing outcomes:", nrow(excluded_missing_outcomes), "\n")
cat("Final analytical sample:", nrow(ninth_circuit_final_analytical_dataset), "\n")

# Save final outcome and case covariates with verification audit
saveRDS(
  outcome_case_covariates_final,
  file.path(PROCESSED_DIR, "02_13_verified_outcome_covariates.rds"))
# Save excluded hearings and attrition statistics
write_csv(
  excluded_missing_outcomes,
  file.path(OUT_DIR, "02_13_hearings_excluded_missing_outcomes.csv"))
write_csv(
  final_attrition_summary,
  file.path(OUT_DIR, "02_13_outcome_attrition_by_treatment.csv"))
# Save final analytical dataset
write_csv(
  ninth_circuit_final_analytical_dataset,
  file.path(OUT_DIR, "02_13_final_analytical_dataset.csv"))

View(ninth_circuit_final_analytical_dataset)
