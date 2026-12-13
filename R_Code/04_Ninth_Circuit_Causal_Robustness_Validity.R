# 04. NINTH CIRCUIT: CAUSAL ROBUSTNESS AND VALIDITY CHECKS




# 4.1 Load packages and define directories

library(tidyverse)
library(lubridate)

DATA_DIR <- "data_raw"
PROCESSED_DIR <- "data_processed"
OUT_DIR <- "replication_output"




# 4.2 Longitudinal Summary Statistics
media <- readRDS(
  file.path(PROCESSED_DIR, "01_04_full_hearing_archive.rds"))

monthly_recordings <- media |>
  mutate(
    month = floor_date(as.Date(hearing_date), "month"),
    video = !is.na(youtube_code) & str_squish(youtube_code) != "") |>
  filter(!is.na(month)) |>
  group_by(month) |>
  summarise(
    not_recorded = sum(!video),
    recorded = sum(video),
    total_hearings = n(),
    percentage_not_recorded = 100 * mean(!video),
    .groups = "drop")

View(monthly_recordings)





# 4.3 Longitudinal Recording Trends and Potential Non-Compliance

# Define study and estimation periods
study_start <- as.Date("2014-08-01")
study_end <- as.Date("2014-12-01")

estimation_start <- as.Date("2015-01-01")
estimation_end <- as.Date("2015-12-01")

# Construct monthly time index
observed_data <- monthly_recordings |>
  filter(month >= study_start, month <= estimation_end) |>
  mutate(time_index = 12 * (year(month) - 2015) +
           lubridate::month(month) - 1)
trend_data <- observed_data |>
  filter(month >= estimation_start)
stopifnot(nrow(trend_data) == 12,
          sum(trend_data$recorded) > 0,
          sum(trend_data$not_recorded) > 0)

# Estimate recording trend during 2015
recording_trend <- glm(
  cbind(not_recorded, recorded) ~ time_index,
  family = quasibinomial,
  data = trend_data)
summary(recording_trend)

# Backward extrapolation to the original study period
prediction_data <- observed_data
predictions <- predict(recording_trend,
                       newdata = prediction_data,
                       type = "link", se.fit = TRUE)
critical_value <- qt(0.975, df.residual(recording_trend))
prediction_data <- prediction_data |>
  mutate(
    predicted_pct = 100 * plogis(predictions$fit),
    lower_pct = 100 * plogis(
      predictions$fit - critical_value * predictions$se.fit),
    upper_pct = 100 * plogis(
      predictions$fit + critical_value * predictions$se.fit))

# Compare observed and extrapolated non-recording rates
table9_extrapolation <- prediction_data |>
  filter(month <= study_end) |>
  transmute(
    Month = month,
    Total_hearings = total_hearings,
    Recorded = recorded,
    Not_recorded = not_recorded,
    Observed_pct = percentage_not_recorded,
    Extrapolated_pct = predicted_pct,
    Lower_95_CI = lower_pct,
    Upper_95_CI = upper_pct,
    Difference_pp = Observed_pct - Extrapolated_pct) |>
  mutate(across(where(is.numeric), ~ round(.x, 2)))
View(table9_extrapolation)
write_csv(table9_extrapolation,
          file.path(OUT_DIR, "04_03_backward_extrapolation.csv"))

# Observed and extrapolated recording trends
figure_extrapolation <- ggplot(prediction_data, aes(x = month)) +
  annotate("rect",
           xmin = study_start, xmax = estimation_start,
           ymin = 0, ymax = 100,
           fill = "grey50", alpha = 0.08) +
  geom_ribbon(aes(ymin = lower_pct, ymax = upper_pct),
              fill = "steelblue", alpha = 0.18) +
  geom_line(aes(y = percentage_not_recorded,
                colour = "Observed")) +
  geom_point(aes(y = percentage_not_recorded,
                 colour = "Observed"), size = 2) +
  geom_line(
    data = filter(prediction_data, month >= estimation_start),
    aes(y = predicted_pct, colour = "Estimated trend"),
    linewidth = 1) +
  geom_line(
    data = filter(prediction_data, month <= estimation_start),
    aes(y = predicted_pct, colour = "Backward extrapolation"),
    linetype = "dashed", linewidth = 1) +
  geom_vline(xintercept = estimation_start, linetype = "dotted") +
  scale_colour_manual(values = c(
    "Observed" = "black",
    "Estimated trend" = "steelblue",
    "Backward extrapolation" = "red")) +
  scale_x_date(date_breaks = "2 months", date_labels = "%b %Y") +
  scale_y_continuous(limits = c(0, 100)) +
  theme_bw() +
  labs(
    title = "Longitudinal Trends in Non-Recording",
    subtitle = "Observed rates and backward extrapolation",
    x = NULL,
    y = "Hearings without video (%)",
    colour = NULL,
    caption = "Shaded band: pointwise 95% confidence intervals") +
  theme(
    legend.position = "bottom",
    axis.text.x = element_text(angle = 45, hjust = 1),
    plot.title = element_text(face = "bold"))

print(figure_extrapolation)
ggsave(file.path(OUT_DIR, "04_03_backward_extrapolation.png"),
       plot = figure_extrapolation,
       width = 10, height = 6, dpi = 300)





# 4.4 Attrition and Missing Outcome Analysis
# Reconstruct the eligible sample before outcome attrition
attrition_data <- read_csv(
  file.path(OUT_DIR, c(
    "02_13_final_analytical_dataset.csv",
    "02_13_hearings_excluded_missing_outcomes.csv")),
  col_types = cols_only(
    hearing_id = col_character(),
    video = col_integer(),
    precedent = col_integer())) |>
  mutate(missing_outcome = as.integer(is.na(precedent)))

stopifnot(nrow(attrition_data) == 354,
          !anyDuplicated(attrition_data$hearing_id),
          all(attrition_data$video %in% c(0, 1)),
          all(na.omit(attrition_data$precedent) %in% c(0, 1)))

# Descriptive attrition rates
attrition_groups <- attrition_data |>
  group_by(video) |>
  summarise(
    N = n(),
    Missing = sum(missing_outcome),
    Observed = N - Missing,
    .groups = "drop") |>
  mutate(Group = if_else(video == 1, "Treatment", "Control")) |>
  select(Group, N, Missing, Observed)

attrition_overall <- attrition_groups |>
  summarise(Group = "Overall",
            N = sum(N),
            Missing = sum(Missing),
            Observed = sum(Observed))

table10_attrition <- bind_rows(attrition_overall, attrition_groups) |>
  mutate(Attrition_pct = round(100 * Missing / N, 2))

View(table10_attrition)
write_csv(table10_attrition, file.path(OUT_DIR, "04_04_attrition_rates.csv"))

# Fisher's exact test of differential attrition
attrition_contingency <- table(
  attrition_data$video,
  attrition_data$missing_outcome)
attrition_contingency
fisher.test(attrition_contingency)

# Extreme bounds analysis
difference_in_means <- function(outcome) {
  mean(outcome[attrition_data$video == 1], na.rm = TRUE) -
    mean(outcome[attrition_data$video == 0], na.rm = TRUE)}

# Impute missing outcomes under extreme scenarios
bounds_data <- attrition_data |>
  mutate(
    precedent_lower = coalesce(precedent, 1L - video),
    precedent_upper = coalesce(precedent, video))

table11_bounds <- tibble(
  Scenario = c("Lower bound", "Observed SDO", "Upper bound"),
  Effect_pp = 100 * c(
    difference_in_means(bounds_data$precedent_lower),
    difference_in_means(attrition_data$precedent),
    difference_in_means(bounds_data$precedent_upper))) |>
  mutate(Effect_pp = round(Effect_pp, 3))

View(table11_bounds)
write_csv(table11_bounds, file.path(OUT_DIR, "04_04_extreme_bounds.csv"))


