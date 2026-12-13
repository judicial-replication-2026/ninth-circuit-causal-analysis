
# 01. NINTH CIRCUIT: DATA EXTRACTION (Without LLM)
# Study period: 1 August – 31 December 2014





# 1.1 Install and load packages

library(tidyverse)  
library(lubridate)  
library(jsonlite)   
library(curl)       

DATA_DIR <- "data_raw"
PROCESSED_DIR <- "data_processed"
OUT_DIR <- "replication_output"

dir.create(DATA_DIR, showWarnings = FALSE)
dir.create(PROCESSED_DIR, showWarnings = FALSE)
dir.create(OUT_DIR, showWarnings = FALSE)

# Logical on-off switches to control data download and extraction
DOWNLOAD_ARCHIVES <- FALSE  # Use locally supplied archives
PARSE_RAW_ARCHIVES <- TRUE  # Reconstruct decisions from original archives




# 1.2 Download original Ninth Circuit archives
# Download the original 9th Circuit archives containing hearing media, published opinions and unpublished memoranda
# This is the primary data source for the analysis

# Website hosting the original court datasets
court_url <- "https://circ9-export-public.s3.us-west-2.amazonaws.com"

# Names of the 12 original data files
archive_names <- c(
  paste0("media-", 1:4, ".gz"),       
  paste0("opinions-", 1:4, ".gz"),    
  paste0("memoranda-", 1:4, ".gz"))


# Download each file if it is not already available
if (DOWNLOAD_ARCHIVES) {
  for (file in archive_names) {
    destination <- file.path(DATA_DIR, file)
    if (!file.exists(destination) || file.size(destination) == 0) {
      temporary <- paste0(destination, ".part")
      curl::curl_download(
        url = paste0(court_url, "/", file),
        destfile = temporary)
      stopifnot(file.rename(temporary, destination))}}}

# Check that all 12 files have been downloaded
stopifnot(all(file.exists(file.path(DATA_DIR, archive_names))))





# 1.3 Functions for reading court data 
# These functions convert the original compressed JSON files into R data frames.
# By default, the datasets are reconstructed from the original archives.
# Previously processed decisions can alternatively be loaded from an RDS file.

# Extract a field from the court's JSON structure (Defining the function for Extraction)
extract_field <- function(item, field) {
  value <- item[[field]]  # Locate the requested field
  if (is.null(value)) return(NA_character_)  # Missing field
  if (!is.null(value$S)) return(as.character(value$S))  # Text
  if (!is.null(value$N)) return(as.character(value$N))  # Number
  return(NA_character_)}

# Convert a compressed JSON file into an R data frame (Helps create a data frame)
read_court_file <- function(path, fields) {
  connection <- gzfile(path, "rt")  # Open compressed file
  on.exit(close(connection))  # Close file when finished
  chunks <- list()  # Store processed records
  repeat {
    lines <- readLines(connection, n = 2000, warn = FALSE)  # Read batch
    if (length(lines) == 0) break  # Stop at end of file
    rows <- map_dfr(lines, function(line) {
      record <- fromJSON(line, simplifyVector = FALSE)  # Read JSON
      item <- record$Item  # Extract the court record
      if (is.null(item)) item <- record  # Alternative JSON structure
      values <- map(fields, ~ extract_field(item, .x))  # Extract fields
      names(values) <- fields  # Assign column names
      as_tibble_row(values)  # Convert record into one row
    })
    chunks[[length(chunks) + 1]] <- rows  # Store processed batch
  }
  bind_rows(chunks)  # Combine batches into one dataset
}


# Standardise text and convert blank entries to NA
clean_text <- function(x) {
  na_if(str_squish(as.character(x)), "")}
# Standardise court dates
clean_date <- function(x) {
  coalesce(ymd(x, quiet = TRUE), mdy(x, quiet = TRUE))}





# 1.4 Construction of the Hearing-Level sample and Treatment Variable
# This constructs the initial research sample by extracting hearing records for the relevant study period

# Select the variables required from the media archives
media_fields <- c("case_num", "case_name", "hearing_date", "hearing_location", "case_panel", "audio_file_name", "youtube_code", "description")

# Identify the four media files
media_files <- file.path(DATA_DIR, paste0("media-", 1:4, ".gz"))

# Read and combine all four media files
media <- map_dfr(
  media_files,
  read_court_file,
  fields = media_fields)

# Convert hearing dates into R date format
media <- media |>
  mutate(hearing_date = clean_date(hearing_date))

# Preserve the full media dataset for longitudinal and non-compliance analysis
saveRDS(media, file.path(PROCESSED_DIR, "01_04_full_hearing_archive.rds"))

# Contruct the research sample (data frame)
# Construct the five-month research sample
hearings <- media |>
  mutate(
    case_num = clean_text(case_num),  # Standardise appeal numbers
    case_name = clean_text(case_name),  # Standardise case names
    hearing_location = clean_text(hearing_location),  # Clean locations
    case_panel = clean_text(case_panel),  # Clean panel names
    audio = as.integer(!is.na(clean_text(audio_file_name))),  # Audio
    video = as.integer(!is.na(clean_text(youtube_code)))  # Treatment
  ) |>
  filter(
    hearing_date >= as.Date("2014-08-01"),  # Beginning of study
    hearing_date < as.Date("2015-01-01")   # End of study
  ) |>
  select(
    case_num, case_name, hearing_date, hearing_location,
    case_panel, audio, video, audio_file_name,
    youtube_code, description
  ) |>
  arrange(hearing_date, hearing_location, case_num) |>  # Sort hearings
  mutate(hearing_id = row_number(), .before = 1)  # Unique hearing ID

# Confirm that the sample contains the expected 360 observations
stopifnot(nrow(hearings) == 360)

# Confirm that every hearing has a unique identifier
stopifnot(!anyDuplicated(hearings$hearing_id))

# Examine the initial treatment allocation
table(hearings$video)

View(hearings)  





# 1.5 Match official decisions to hearings
# This section matches the hearings to the subsequent judicial decisions using appeal numbers and chronological restrictions

# Extract individual appeal numbers, including consolidated appeals
# This is a standardised case number key to connect hearings to their corresponding decisions
case_keys <- function(x) {
  x <- coalesce(as.character(x), "")  # Replace missing text
  x <- str_replace_all(x, "[–—]", "-")  # Standardise hyphens
  str_extract_all(x, "\\b[0-9]{2}-[0-9]{4,6}\\b")  # Appeal numbers
}

# Return a value only when non-missing records agree
unique_or_na <- function(x) {
  x <- unique(clean_text(x))  # Identify distinct values
  x <- x[!is.na(x)]  # Remove missing values
  if (length(x) == 1) return(x[1])  # Return agreed value
  NA_character_  # Otherwise leave unresolved
}

# Select information from the opinion and memorandum archives
decision_fields <- c(
  "case_num", "short_date", "case_type",
  "case_origin", "file_name", "case_name", "judge")

# Identify the eight decision files
decision_files <- file.path(
  DATA_DIR, c(
    paste0("opinions-", 1:4, ".gz"),
    paste0("memoranda-", 1:4, ".gz")))

# Read and combine published and unpublished decisions
# Load the existing processed dataset if available

if (!PARSE_RAW_ARCHIVES && file.exists(file.path(PROCESSED_DIR, "01_05_full_decision_archive.rds"))) {
  decisions <- readRDS(file.path(PROCESSED_DIR, "01_05_full_decision_archive.rds"))
} else {
  decisions <- map_dfr(decision_files, function(file) {
    read_court_file(file, decision_fields) |>
      mutate(
        record_type = if_else(
          str_starts(basename(file), "opinions"),
          "opinion",
          "memorandum"))})
  saveRDS(decisions, file.path(PROCESSED_DIR, "01_05_full_decision_archive.rds"))}


# Now prepare the hearing for the merge
# Create one matching row for each appeal number within a hearing

# Step 1: Standardise appeal numbers for matching
hearing_keys <- hearings |>
  transmute(
    hearing_id,
    hearing_date,
    case_key = case_keys(case_num)  # Extract individual appeal numbers
  ) |>
  unnest_longer(case_key) |>  # Separate consolidated appeal numbers
  filter(!is.na(case_key)) |>  # Remove missing appeal numbers
  distinct()  # Remove duplicate matching rows

# Check 1: Match hearings and decisions by appeal number
decision_matches <- decisions |>
  mutate(
    decision_date = clean_date(short_date),  # Standardise decision date
    case_key = case_keys(case_num),  # Extract appeal numbers
    case_type = clean_text(case_type),  # Clean case type
    case_origin = clean_text(case_origin)  # Clean case origin
  ) |>
  unnest_longer(case_key) |>  # Separate consolidated appeals
  filter(!is.na(case_key)) |>  # Remove missing appeal numbers
  inner_join(
    hearing_keys,
    by = "case_key",
    relationship = "many-to-many"
  ) |>
  filter(decision_date >= hearing_date) |>  # Exclude earlier decisions
  distinct()  # Remove identical records

# Check 2: Identify consistent case type and case origin information
# Recover legal controls only where non-missing records agree
metadata_summary <- decision_matches |>
  group_by(hearing_id) |>
  summarise(
    case_type_rematched = unique_or_na(case_type),
    case_origin_rematched = unique_or_na(case_origin),
    n_distinct_types = n_distinct(case_type, na.rm = TRUE),
    n_distinct_origins = n_distinct(case_origin, na.rm = TRUE),
    .groups = "drop")

# Check 3: Validate decision chronology and remove duplicate matches
# Prevent consolidated appeals from counting one decision twice
official_candidates <- decision_matches |>
  distinct(
    hearing_id, record_type, file_name, decision_date,
    .keep_all = TRUE)

# Step 2: Generate links to original judicial decisions for verification
official_file_url <- function(path) {
  path <- clean_text(path)  # Standardise stored file path
  if_else(
    is.na(path),
    NA_character_,
    if_else(
      str_detect(coalesce(path, ""), "^https?://"),
      path,
      paste0(
        "https://cdn.ca9.uscourts.gov/",
        str_remove(coalesce(path, ""), "^/+"))))}

# Step 3: Classify judicial outcomes and identify ambiguous matches
# Construct one outcome observation per hearing
official_outcomes <- official_candidates |>
  group_by(hearing_id) |>
  summarise(
    n_opinions = sum(record_type == "opinion"),  # Published decisions
    n_memoranda = sum(record_type == "memorandum"),  # Unpublished
    n_dispositions = n(),  # Total matched decisions
    case_type_official = unique_or_na(case_type),
    case_origin_official = unique_or_na(case_origin),
    decision_date = if (n() == 1) first(decision_date) else as.Date(NA),
    official_url = if (n() == 1) {
      official_file_url(first(file_name))
    } else {
      NA_character_
    },
    .groups = "drop"
  ) |>
  mutate(
    outcome_status_official = case_when(
      n_dispositions > 1 ~ "review_multiple",  # Ambiguous outcome
      n_opinions == 1 ~ "published",
      n_memoranda == 1 ~ "unpublished"
    ),
    precedent_official = case_when(
      outcome_status_official == "published" ~ 1L,
      outcome_status_official == "unpublished" ~ 0L,
      TRUE ~ NA_integer_))

# Step 4: Merge outcome information into the original hearing dataset
base <- hearings |>
  left_join(
    official_outcomes,
    by = "hearing_id",
    relationship = "one-to-one"
  ) |>
  mutate(
    outcome_status_official = coalesce(
      outcome_status_official, "unmatched"
    ),
    n_opinions = coalesce(n_opinions, 0L),
    n_memoranda = coalesce(n_memoranda, 0L),
    n_dispositions = coalesce(n_dispositions, 0L))

# Verify that matching has not added or removed hearings
stopifnot(nrow(base) == 360)

# Examine the coverage of the original court archives
table(base$outcome_status_official)

# Count available outcome observations
sum(!is.na(base$precedent_official))

# A supplementary data extraction audit is provided 





# 1.6. Including CourtListener Searches
# An API was originally used to extract supplementary judicial decisions from CourtListener to increase the coverage from the 83 outcomes
# Limitation: API request limits made large-scale, case-by-case extraction time-consuming, motivating the subsequent investigation of LLM extraction.
# Previously extracted API results are supplied in the GitHub repository; therefore, no API key or additional downloads are required.

# Step 1: Import the previously extracted CourtListener results
cl_candidates <- read_csv(
  file.path(DATA_DIR, "courtlistener_decision_search_results.csv"),
  show_col_types = FALSE)

# Step 2: Retain valid matches and verify hearing identity
cl_valid <- cl_candidates |>
  filter(valid_api_record, valid_hearing_match,
         exact_match, !more_pages, court_id == "ca9",
         decision_date_cl >= hearing_date,
         status_cl %in% c("published", "unpublished")) |>
  semi_join(hearing_keys,
            by = c("hearing_id", "hearing_date",
                   "requested_case" = "case_key")) |>
  distinct(hearing_id, status_cl, decision_date_cl, source_url_cl)

# Step 3: Construct one outcome per hearing, retaining ambiguous cases as NA
cl_summary <- cl_valid |>
  group_by(hearing_id) |>
  summarise(
    n_cl_matches = n(),
    precedent_cl = if (n() == 1) as.integer(first(status_cl) == "published") else NA_integer_,
    decision_date_cl = if (n() == 1) first(decision_date_cl) else as.Date(NA),
    source_url_cl = if (n() == 1) first(source_url_cl) else NA_character_,
    .groups = "drop")

# Step 4: Supplement the original outcomes without overwriting existing data
base_with_cl <- base |>
  left_join(cl_summary, by = "hearing_id", relationship = "one-to-one") |>
  mutate(precedent_final = if_else(outcome_status_official == "unmatched",
                                   precedent_cl, precedent_official))

# Step 5: Examine improvements in outcome coverage
stopifnot(nrow(base_with_cl) == 360,
          !anyDuplicated(base_with_cl$hearing_id))
sum(!is.na(base_with_cl$precedent_official))
sum(!is.na(base_with_cl$precedent_final))
sum(is.na(base_with_cl$precedent_final))

table(base_with_cl$precedent_final, useNA = "always")





# 1.7. Combine Data Sources
# Consolidate the original court data and CourtListener results.

ninth_circuit_pre_panel_clean <- base_with_cl |>
  left_join(metadata_summary, by = "hearing_id",
            relationship = "one-to-one") |>
  mutate(
    precedent = precedent_final,
    case_type = coalesce(case_type_official, case_type_rematched),
    case_origin = coalesce(case_origin_official, case_origin_rematched),
    outcome_status = case_when(
      precedent == 1L ~ "published",
      precedent == 0L ~ "unpublished",
      n_cl_matches > 1L ~ "review_multiple",
      TRUE ~ outcome_status_official),
    source_url = if_else(
      is.na(precedent_official) & !is.na(precedent),
      source_url_cl, official_url),
    decision_date = if_else(
      is.na(precedent_official) & !is.na(precedent),
      decision_date_cl, decision_date),
    opinion = as.integer(precedent == 1L),
    memorandum = as.integer(precedent == 0L))





# 1.8. Validate and Save the Data Set
# Confirm that the original sample has been preserved.
stopifnot(
  nrow(ninth_circuit_pre_panel_clean) == 360,
  !anyNA(ninth_circuit_pre_panel_clean$hearing_id),
  !anyDuplicated(ninth_circuit_pre_panel_clean$hearing_id),
  all(ninth_circuit_pre_panel_clean$video %in% c(0, 1)),
  all(na.omit(ninth_circuit_pre_panel_clean$precedent) %in% c(0, 1)),
  all(with(ninth_circuit_pre_panel_clean,
           precedent[!is.na(precedent_official)] ==
             precedent_official[!is.na(precedent_official)])))

# Examine outcome coverage and remaining missing observations.
table(ninth_circuit_pre_panel_clean$precedent, useNA = "always")
colSums(is.na(ninth_circuit_pre_panel_clean[c(
  "precedent", "case_type", "case_origin")]))

# Save the dataset before judicial panel cleaning.
write_csv(
  ninth_circuit_pre_panel_clean,
  file.path(PROCESSED_DIR, "01_08_initial_study_sample.csv"))
saveRDS(
  ninth_circuit_pre_panel_clean,
  file.path(PROCESSED_DIR, "01_08_initial_study_sample.rds"))
View(ninth_circuit_pre_panel_clean)

