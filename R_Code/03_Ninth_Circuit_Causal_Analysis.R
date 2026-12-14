# 03. NINTH CIRCUIT: CAUSAL ANALYSIS
# Study period: 1 August – 31 December 2014





# 3.1 Load packages and analytical dataset

library(tidyverse)
library(lmtest)
library(sandwich)
library(car)

OUT_DIR <- "replication_output"

df <- read_csv(
  file.path(OUT_DIR, "02_13_final_analytical_dataset.csv"),
  col_types = cols(case_num = col_character()),
  show_col_types = FALSE)




# 03. NINTH CIRCUIT: CAUSAL ANALYSIS
# Study period: 1 August – 31 December 2014




# 3.1 Load packages and analytical dataset

library(tidyverse)

OUT_DIR <- "replication_output"

df <- read_csv(
  file.path(OUT_DIR, "02_13_final_analytical_dataset.csv"),
  show_col_types = FALSE)




# 3.2 Descriptive Statistics

# Construct hearing month
df <- df |>
  mutate(hearing_month = format(as.Date(hearing_date), "%Y-%m"))

# Categorical summary statistics
table1 <- df |>
  select(video, precedent, panel_has_female, panel_has_minority,
         panel_n_democratic, case_type, case_origin,
         hearing_location, hearing_month) |>
  pivot_longer(everything(), names_to = "Variable",
               values_to = "Category",
               values_transform = list(Category = as.character)) |>
  count(Variable, Category) |>
  group_by(Variable) |>
  mutate(Percentage = round(100 * n / sum(n), 2)) |>
  ungroup()

View(table1)

write_csv(table1,
          file.path(OUT_DIR, "03_02_summary_statistics_table.csv"))





# 3.3 Randomisation Integrity: Descriptive Covariate Balance
# Reconstruct the eligible sample before outcome attrition
balance_data <- bind_rows(
  df,
  read_csv(
    file.path(OUT_DIR, "02_13_hearings_excluded_missing_outcomes.csv"),
    col_types = cols(case_num = col_character()),
    show_col_types = FALSE)) |>
  mutate(hearing_month = format(as.Date(hearing_date), "%Y-%m"))

stopifnot(nrow(balance_data) == 354,
          !anyDuplicated(balance_data$hearing_id))

# Compare covariate distributions by treatment group
table4_balance <- balance_data |>
  mutate(Treatment = if_else(video == 1, "Treated", "Control")) |>
  select(Treatment, panel_n_female, panel_n_minority,
         panel_has_female, panel_has_minority,
         panel_n_democratic, case_type, case_origin,
         hearing_location, hearing_month) |>
  pivot_longer(-Treatment, names_to = "Variable",
               values_to = "Category",
               values_transform = list(Category = as.character)) |>
  mutate(Category = replace_na(Category, "Missing")) |>
  count(Variable, Category, Treatment) |>
  group_by(Variable) |>
  complete(Category, Treatment, fill = list(n = 0L)) |>
  group_by(Variable, Treatment) |>
  mutate(Summary = sprintf("%.2f%% (%d/%d)",
                           100 * n / sum(n), n, sum(n))) |>
  ungroup() |>
  select(Variable, Category, Treatment, Summary) |>
  pivot_wider(names_from = Treatment, values_from = Summary) |>
  select(Variable, Category, Control, Treated)

View(table4_balance)

write_csv(table4_balance,
          file.path(OUT_DIR, "03_03_covariate_balance_table.csv"))




# 3.4 Regression-Based Balance Tests

# Consolidate categories to reduce sparse observations
balance_regression_data <- balance_data |>
  mutate(
    democratic_group = factor(
      if_else(panel_n_democratic <= 1, "0-1", 
              as.character(panel_n_democratic)),
      levels = c("0-1", "2", "3")),
    
    origin_group = factor(
      if_else(case_origin == "District Court",
              "District Court", "Non-district Court"),
      levels = c("District Court", "Non-district Court")),
    
    case_type_group = factor(
      if_else(case_type %in% c("Bankruptcy", "Original proceeding",
                               "Prisoner death penalty", "Tax Court"),
              "Other", case_type),
      levels = c("Civil", "Agency", "Criminal",
                 "Habeas", "Prisoner", "Other")),
    
    hearing_month = factor(hearing_month))

balance_model_data <- balance_regression_data |>
  select(video, panel_has_female, panel_has_minority,
         democratic_group, origin_group, case_type_group,
         hearing_month) |>
  drop_na() |>
  droplevels()

# Model 1: Balance test without hearing month
balance_model_1 <- lm(
  video ~ panel_has_female + panel_has_minority +
    democratic_group + case_type_group + origin_group,
  data = balance_model_data)

summary(balance_model_1)

# Model 2: Balance test with hearing month
balance_model_2 <- lm(
  video ~ panel_has_female + panel_has_minority +
    democratic_group + case_type_group + origin_group +
    hearing_month,
  data = balance_model_data)

summary(balance_model_2)

# Heteroskedasticity-robust standard errors
coeftest(balance_model_1,
         vcov. = vcovHC(balance_model_1, type = "HC3"))

coeftest(balance_model_2,
         vcov. = vcovHC(balance_model_2, type = "HC3"))


# Multicollinearity diagnostics
vif(balance_model_1)
vif(balance_model_2)


# Check regression sample sizes
nobs(balance_model_1)
nobs(balance_model_2)





# 3.5 Logistic Regression: Main Causal Analysis

# Retain the analytical sample and existing covariate groupings
regression_data <- balance_regression_data |>
  filter(!is.na(precedent)) |>
  select(precedent, video, panel_has_female, panel_has_minority,
         democratic_group, case_type_group, origin_group) |>
  mutate(
    video = factor(video, levels = c(0, 1),
                   labels = c("No video", "Video")),
    panel_has_female = factor(panel_has_female, levels = c(0, 1),
                              labels = c("Absent", "Present")),
    panel_has_minority = factor(panel_has_minority, levels = c(0, 1),
                                labels = c("Absent", "Present"))) |>
  drop_na() |>
  droplevels()


# Model 1: Unadjusted
model1 <- glm(precedent ~ video, family = binomial, data = regression_data)
summary(model1)
1 - model1$deviance / model1$null.deviance

# Model 2: Judicial controls
model2 <- glm(precedent ~ video + panel_has_female + panel_has_minority + democratic_group, family = binomial, data = regression_data)
summary(model2)
1 - model2$deviance / model2$null.deviance
vif(model2)

# Model 3: Judicial and legal controls
model3 <- glm(precedent ~ video + panel_has_female + panel_has_minority + democratic_group +
                case_type_group + origin_group, family = binomial, data = regression_data)
summary(model3)
1 - model3$deviance / model3$null.deviance
vif(model3)

# Check convergence and consistent sample size
models <- list("Model 1" = model1,
               "Model 2" = model2,
               "Model 3" = model3)

stopifnot(all(map_lgl(models, ~ .x$converged)),
          all(map_lgl(models, ~ !anyNA(coef(.x)))),
          all(map_int(models, nobs) == nrow(df)))





# 3.6 Log-Odds Regression Table and Average Marginal Effects Regression Table

# Calculate HC3 robust covariance matrices
robust_matrices <- map(models, ~ vcovHC(.x, type = "HC3"))

# Combine log odds and robust standard errors
table6_log_odds <- map2(
  models, robust_matrices,
  ~ broom::tidy(coeftest(.x, vcov. = .y))) |>
  bind_rows(.id = "Model") |>
  mutate(
    Stars = case_when(
      p.value < 0.001 ~ "***",
      p.value < 0.01 ~ "**",
      p.value < 0.05 ~ "*",
      TRUE ~ ""),
    Result = sprintf("%.3f%s (%.3f)", estimate, Stars, std.error)) |>
  select(term, Model, Result) |>
  pivot_wider(names_from = Model, values_from = Result)

View(table6_log_odds)
write_csv(table6_log_odds, file.path(OUT_DIR, "03_06_log_odds_regression_table.csv"))

# Calculate HC3 robust covariance matrices
robust_matrices <- map(models, ~ vcovHC(.x, type = "HC3"))

# Calculate average marginal effects for all model variables
ame_results <- map2(
  models, robust_matrices,
  function(model, covariance) {
    
    marginaleffects::avg_comparisons(
      model,
      newdata = regression_data,
      variables = setNames(
        rep(list("reference"), length(model$xlevels)),
        names(model$xlevels)),
      comparison = "difference",
      type = "response",
      vcov = covariance) |>
      as.data.frame()
    
  }) |>
  bind_rows(.id = "Model")

# Construct average marginal effects table
table6_ame <- ame_results |>
  mutate(
    Stars = case_when(
      p.value < 0.001 ~ "***",
      p.value < 0.01 ~ "**",
      p.value < 0.05 ~ "*",
      TRUE ~ ""),
    
    Result = sprintf(
      "%.3f%s (%.3f)",
      100 * estimate,
      Stars,
      100 * std.error)) |>
  select(term, contrast, Model, Result) |>
  pivot_wider(
    names_from = Model,
    values_from = Result)

View(table6_ame)

write_csv(table6_ame, file.path(OUT_DIR, "03_06_average_marginal_effects_table.csv"))





# 3.7 Changes in Predicted Probability (CIPP)
# Simulate 5,000 coefficient draws using HC3 robust covariance
set.seed(1)
sims <- MASS::mvrnorm(
  n = 5000,
  mu = coef(model3),
  Sigma = vcovHC(model3, type = "HC3"))

# Construct a reference hearing
base <- regression_data[1, ]
for (v in names(model3$xlevels)) {
  base[[v]][1] <- model3$xlevels[[v]][1]}
print(base |> select(-precedent))

# Calculate CIPP and simulated 95% confidence intervals
cipp <- function(variable, level) {
  p0 <- base
  p1 <- base
  p1[[variable]][1] <- level
  X <- model.matrix(
    delete.response(terms(model3)),
    bind_rows(p0, p1),
    contrasts.arg = model3$contrasts,
    xlev = model3$xlevels)
  X <- X[, names(coef(model3)), drop = FALSE]
  probabilities <- plogis(X %*% t(sims))
  changes <- probabilities[2, ] - probabilities[1, ]
  tibble(
    Variable = variable,
    Comparison = paste(level, "vs", p0[[variable]]),
    CIPP = 100 * diff(plogis(drop(X %*% coef(model3)))),
    ciLB = 100 * quantile(changes, 0.025),
    ciUB = 100 * quantile(changes, 0.975))}

# Calculate probability changes for all Model 3 variables
probability_results <- map_dfr(
  names(model3$xlevels), function(v) {
    map_dfr(model3$xlevels[[v]][-1],
            ~ cipp(v, .x))}) |>
  mutate(Significant = if_else(
    ciLB > 0 | ciUB < 0,
    "Significant", "Not significant"))
print(probability_results, n = Inf, width = Inf)
View(probability_results)
write_csv(probability_results,
          file.path(OUT_DIR, "03_07_changes_in_predicted_probability.csv"))

# Dot-and-whisker diagram
figure_probability <- probability_results |>
  mutate(
    Label = case_when(
      Variable == "video" ~ "Video vs No video",
      Variable == "panel_has_female" ~ "Female present vs absent",
      Variable == "panel_has_minority" ~ "Minority present vs absent",
      Variable == "democratic_group" ~ paste(
        Comparison, "Democratic appointees"),
      TRUE ~ Comparison),
    Label = factor(Label, levels = rev(unique(Label)))) |>
  ggplot(aes(x = CIPP, y = Label, colour = Significant)) +
  geom_point(size = 2.5) +
  geom_errorbar(aes(xmin = ciLB, xmax = ciUB),
                orientation = "y", width = 0.15) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  scale_colour_manual(values = c("Significant" = "red",
                                 "Not significant" = "black")) +
  theme_bw() +
  labs(
    title = "Changes in Predicted Probability of a Precedential Disposition",
    subtitle = "Model 3 | 5,000 simulations",
    x = "Change in predicted probability (percentage points)",
    y = NULL,
    colour = "Statistical significance\n(95% confidence level)") +
  theme(
    plot.title = element_text(face = "bold", size = 13),
    plot.subtitle = element_text(size = 11),
    axis.text = element_text(size = 10, colour = "black"),
    panel.grid.minor = element_blank(),
    panel.grid.major.y = element_blank(),
    legend.position = "bottom")

print(figure_probability)
ggsave(file.path(OUT_DIR, "03_07_predicted_probability_plot.png"),
       plot = figure_probability, width = 11, height = 7, dpi = 300)





# 3.8 Average Marginal Effects: SDO and Adjusted ATE
# Calculate average marginal effects of video across all three models
table8_ate <- map_dfr(
  models,
  ~ marginaleffects::avg_comparisons(
    .x, variables = list(video = "reference"),
    type = "response",
    vcov = vcovHC(.x, type = "HC3")) |>
    as.data.frame(),
  .id = "Model") |>
  transmute(
    Model,
    Estimand = c("SDO", "Adjusted ATE: Judicial",
                 "Adjusted ATE: Judicial and Legal"),
    Effect_pp = 100 * estimate,
    SE_pp = 100 * std.error,
    Lower_95_CI = 100 * conf.low,
    Upper_95_CI = 100 * conf.high,
    P_value = p.value)

View(table8_ate)
write_csv(table8_ate, file.path(OUT_DIR, "03_08_causal_analysis_results.csv"))






