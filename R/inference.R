#!/usr/bin/env Rscript
# inference.R - Honest inference for the LASSO-selected models.
#
#   Rscript R/inference.R            # synthetic data (recovery test)
#   CADET_DATA_DIR=/path Rscript R/inference.R   # restricted study data
#
# R/analysis.R selects features with LASSO and then fits OLS on the SAME data.
# That reuse invalidates the resulting p-values, confidence intervals, and R²:
# on a pure-noise outcome the procedure returns R² = 0.23 with every coefficient
# significant at p < 0.02. This script replaces that with three checks that do
# not reuse the selection data:
#
#   1. Sample splitting  - select on half the cadets, fit and test on the other
#                          half. Those p-values and CIs are valid.
#   2. Cross-validated R² - 10-fold, with selection INSIDE each fold, so the
#                          reported fit is out-of-sample.
#   3. Permutation null   - the same CV pipeline on shuffled outcomes, giving
#                          the R² this procedure produces from noise alone.
#
# Results are written to results/inference_<data>.csv and printed.

suppressPackageStartupMessages({library(tidyverse); library(glmnet); library(broom)})

set.seed(1991)
N_PERM <- as.integer(Sys.getenv("CADET_N_PERM", "200"))
data_dir <- Sys.getenv("CADET_DATA_DIR", "data/synthetic")
label <- if (data_dir == "data/synthetic") "synthetic" else "study"
cat("Reading data from:", data_dir, "\n")

sleep <- read_csv(file.path(data_dir, "sleep.csv"), show_col_types = FALSE)
demog <- read_csv(file.path(data_dir, "demog.csv"), show_col_types = FALSE)

response_vars <- c("term_academic_scr", "term_physical_scr", "term_military_scr")
response_names <- c("Academic", "Physical", "Military") |> set_names(response_vars)

# Same preparation as R/analysis.R, kept in one place
combined <- sleep %>% left_join(demog, by = c("id" = "volunteer_number"))
keep <- combined %>% summarise(across(everything(), ~mean(!is.na(.)))) %>%
  pivot_longer(everything(), names_to = "v", values_to = "p") %>% filter(p > 0.90) %>% pull(v)
exclude_vars <- c(
  "race", "ethnic_background", "highest_levelofeducation", "yearin_school",
  "study_completer", "doyouhaveacontractfor_ranger_school",
  "doyouhaveacontractfor_special_forces", "doyouhaveacontractfor_airbirne",
  "self_report_sick_or_not_sick_during_study", "medical_record_sick_or_not_sick_during_study",
  "whichteamdoyouparticipatein", "for_ncaa_and_club_specific_sport", "sport",
  "rate_physical_readiness", "x30daysleadingtosemester_ratesleepinessduringtheday",
  "svy_avg_sleep_duration_category_mean", "vit_d_status_category_mean", "filter",
  "num_valid_days", "num_valid_nights")
lasso_data <- combined %>% select(all_of(keep)) %>% select(-ends_with("_diff")) %>%
  select(-any_of(exclude_vars))

design <- function(response) {
  y <- lasso_data[[response]]
  X <- lasso_data %>% select(-id, -all_of(response_vars)) %>% select(where(is.numeric)) %>% as.matrix()
  X <- X[, colMeans(is.na(X)) < 0.10, drop = FALSE]
  ok <- complete.cases(X, y)
  list(X = X[ok, , drop = FALSE], y = y[ok])
}

select_features <- function(X, y, s = "lambda.1se") {
  fit <- cv.glmnet(X, y, alpha = 1, nfolds = 10)
  b <- as.matrix(coef(fit, s = s))
  rownames(b)[b[, 1] != 0] |> setdiff("(Intercept)")
}

r2 <- function(actual, pred) 1 - sum((actual - pred)^2) / sum((actual - mean(actual))^2)

# 1. Sample splitting -------------------------------------------------------
split_inference <- function(X, y) {
  sel <- sample(length(y), floor(length(y) / 2))
  vars <- select_features(X[sel, , drop = FALSE], y[sel])
  if (length(vars) == 0) return(list(vars = character(), tab = NULL))
  d <- as_tibble(X[-sel, vars, drop = FALSE]) %>% mutate(.y = y[-sel])
  tab <- lm(.y ~ ., data = d) %>% tidy(conf.int = TRUE) %>% filter(term != "(Intercept)")
  list(vars = vars, tab = tab, n_select = length(sel), n_test = length(y) - length(sel))
}

# 2. Cross-validated R², selection inside each fold -------------------------
cv_r2 <- function(X, y, k = 10) {
  fold <- sample(rep_len(1:k, length(y)))
  pred <- rep(NA_real_, length(y))
  for (f in 1:k) {
    tr <- fold != f
    vars <- select_features(X[tr, , drop = FALSE], y[tr])
    if (length(vars) == 0) { pred[!tr] <- mean(y[tr]); next }
    d <- as_tibble(X[tr, vars, drop = FALSE]) %>% mutate(.y = y[tr])
    m <- lm(.y ~ ., data = d)
    pred[!tr] <- predict(m, newdata = as_tibble(X[!tr, vars, drop = FALSE]))
  }
  r2(y, pred)
}

results <- map_dfr(response_vars, function(response) {
  cat("\n=== ", response_names[[response]], " ===\n", sep = "")
  d <- design(response)
  cat("n =", length(d$y), " predictors =", ncol(d$X), "\n")

  sp <- split_inference(d$X, d$y)
  if (length(sp$vars) == 0) {
    cat("Split-half selection: no features selected; nothing to test.\n")
  } else {
    cat("Selected on half (n =", sp$n_select, "), tested on the held-out half (n =",
        sp$n_test, "):\n", sep = "")
    print(sp$tab %>% select(term, estimate, conf.low, conf.high, p.value), n = 30)
  }

  observed <- cv_r2(d$X, d$y)
  null <- map_dbl(seq_len(N_PERM), ~cv_r2(d$X, sample(d$y)))
  p_perm <- (1 + sum(null >= observed)) / (N_PERM + 1)
  cat(sprintf("Cross-validated R2 = %.3f | permutation null median %.3f, 95th pct %.3f | p = %.3f\n",
              observed, median(null), quantile(null, 0.95), p_perm))

  tibble(outcome = response_names[[response]], n = length(d$y),
         n_selected_split = length(sp$vars),
         n_significant_split = if (is.null(sp$tab)) 0L else sum(sp$tab$p.value < 0.05),
         cv_r2 = round(observed, 4),
         null_median = round(median(null), 4),
         null_p95 = round(quantile(null, 0.95, names = FALSE), 4),
         perm_p = round(p_perm, 4))
})

dir.create("results", showWarnings = FALSE)
out <- file.path("results", paste0("inference_", label, ".csv"))
write_csv(results, out)
cat("\nWrote", out, "\n")
print(results)
