# 05. NINTH CIRCUIT: PREDICTIVE MODEL PERFORMANCE





# 5.1 Load packages and define directories

library(tidyverse)
library(pROC)

OUT_DIR <- "replication_output"





# 5.2 Prepare predictive dataset
prediction_dataset <- read_csv(
  file.path(OUT_DIR, "02_13_final_analytical_dataset.csv"),
  col_types = cols(case_num = col_character()),
  show_col_types = FALSE) |>
  mutate(
    video = factor(video, levels = c(0, 1),
                   labels = c("No video", "Video")),
    
    panel_has_female = factor(panel_has_female, levels = c(0, 1),
                              labels = c("Absent", "Present")),
    
    panel_has_minority = factor(panel_has_minority, levels = c(0, 1),
                                labels = c("Absent", "Present")),
    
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
                 "Habeas", "Prisoner", "Other"))) |>
  select(precedent, video, panel_has_female, panel_has_minority,
         democratic_group, case_type_group, origin_group) |>
  drop_na() |>
  droplevels()
stopifnot(nrow(prediction_dataset) == 348,
          all(prediction_dataset$precedent %in% c(0, 1)))





# 5.3 Training and testing split
# Random 50:50 split
set.seed(1)
training.rows <- sample(
  nrow(prediction_dataset),
  floor(nrow(prediction_dataset) / 2))

Data_train <- prediction_dataset[training.rows, ]
Data_test <- prediction_dataset[-training.rows, ]

nrow(Data_train)
nrow(Data_test)

# Check outcome representation
table(Data_train$precedent)
table(Data_test$precedent)

stopifnot(n_distinct(Data_train$precedent) == 2,
          n_distinct(Data_test$precedent) == 2)

# Check that test categories are represented in training data
stopifnot(all(map_lgl(names(Data_train), function(v) {
  all(unique(Data_test[[v]]) %in% unique(Data_train[[v]]))})))





# 5.4 Logistic regression models

# Model 1: Unadjusted
Model_1_train <- glm(precedent ~ video, family = binomial, data = Data_train)

# Model 2: Judicial controls
Model_2_train <- glm(precedent ~ video + panel_has_female + panel_has_minority + democratic_group, family = binomial, data = Data_train)

# Model 3: Judicial and legal controls
Model_3_train <- glm(precedent ~ video + panel_has_female + panel_has_minority + democratic_group + case_type_group + origin_group,
  family = binomial, data = Data_train)

training_models <- list("Model 1" = Model_1_train, "Model 2" = Model_2_train, "Model 3" = Model_3_train)
# Check convergence and coefficient stability
stopifnot(all(map_lgl(training_models, ~ .x$converged)),
          all(map_lgl(training_models, ~ all(is.finite(coef(.x))))))





# 5.5 Youden optimal classification thresholds
# Determine thresholds using training data only
youden_thresholds <- map_dbl(training_models, function(m) {
  roc_train <- roc(Data_train$precedent, fitted(m),
                   levels = c(0, 1), direction = "<",
                   quiet = TRUE)
  thresholds <- coords(
    roc_train, x = "best",
    best.method = "youden",
    ret = "threshold", transpose = FALSE)$threshold
  # Select the highest finite threshold if multiple are optimal
  if (any(is.finite(thresholds))) {
    thresholds <- thresholds[is.finite(thresholds)]}
  max(thresholds)})
youden_thresholds





# 5.6 Out-of-sample classification performance
# Define classification performance function
evaluation_logit <- function(p, y, threshold) {
  yhat <- ifelse(p >= threshold, 1, 0)
  tibble(
    Threshold = threshold,
    Error_rate = mean(yhat != y),
    Sensitivity = mean(yhat[y == 1] == 1),
    Specificity = mean(yhat[y == 0] == 0))}

# Generate predicted probabilities using testing data
test_probabilities <- map(
  training_models,
  ~ predict(.x, newdata = Data_test, type = "response"))

# ROC curves and AUC using testing data
rocs <- map(
  test_probabilities,
  ~ roc(Data_test$precedent, .x,
        levels = c(0, 1), direction = "<", quiet = TRUE))
auc_values <- map_dbl(rocs, ~ as.numeric(auc(.x)))


# Summarise out-of-sample performance
table12_performance <- map2_dfr(
  test_probabilities, youden_thresholds,
  ~ evaluation_logit(.x, Data_test$precedent, .y),
  .id = "Model") |>
  mutate(AUC = unname(auc_values),
         across(where(is.numeric), ~ round(.x, 3)))

View(table12_performance)
write_csv(table12_performance, file.path(OUT_DIR, "05_06_predictive_performance.csv"))




# 5.7 ROC curves
# Include AUC values in legend
labs_auc <- paste0(
  names(rocs), " (AUC = ", round(auc_values, 3), ")")

ROC_graph <- ggroc(rocs, legacy.axes = TRUE, linewidth = 1) +
  geom_abline(slope = 1, intercept = 0,
              linetype = "dashed", colour = "grey50") +
  scale_colour_discrete(breaks = names(rocs),
                        labels = labs_auc) +
  coord_equal() +
  theme_bw() +
  labs(
    title = "ROC Curves: Predicting Judicial Lawmaking",
    subtitle = "Out-of-sample predictive performance",
    x = "False positive rate (1 - Specificity)",
    y = "True positive rate (Sensitivity)",
    colour = NULL,
    caption = paste0(
      "Testing sample: N = ", nrow(Data_test),
      " | 50:50 split | Random seed = 1")) +
  theme(
    legend.position = "bottom",
    plot.title = element_text(face = "bold"))

print(ROC_graph)
ggsave(file.path(OUT_DIR, "05_07_ROC_curves.png"), plot = ROC_graph, width = 9, height = 7, dpi = 300)
