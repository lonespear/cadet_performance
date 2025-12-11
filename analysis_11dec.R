library(tidyverse)
library(glmnet)
library(car)
library(cowplot)
library(gridExtra)
library(scales)
library(broom)

# Create figures directory
dir.create("figures", showWarnings = FALSE)

# Load data
sleep <- read_csv("sleep.csv")
demog <- read_csv('demog.csv')

# Join datasets
combined <- sleep %>%
  left_join(demog, by = c("id" = "volunteer_number"))

# Keep only columns with >90% non-missing, drop diff variables
na_props <- combined %>%
  summarise(across(everything(), ~mean(!is.na(.)))) %>%
  pivot_longer(everything(), names_to = "variable", values_to = "prop_nonNA")

keep_cols <- na_props %>%
  filter(prop_nonNA > 0.90) %>%
  pull(variable)

combined_filtered <- combined %>%
  select(all_of(keep_cols)) %>%
  select(-ends_with("_diff"))

# Drop categorical variables and data quality metrics
exclude_vars <- c(
  "race", "ethnic_background", "highest_levelofeducation", "yearin_school",
  "study_completer", "doyouhaveacontractfor_ranger_school", 
  "doyouhaveacontractfor_special_forces", "doyouhaveacontractfor_airbirne",
  "self_report_sick_or_not_sick_during_study", "medical_record_sick_or_not_sick_during_study",
  "whichteamdoyouparticipatein", "for_ncaa_and_club_specific_sport", "sport",
  "rate_physical_readiness", "x30daysleadingtosemester_ratesleepinessduringtheday",
  "svy_avg_sleep_duration_category_mean", "vit_d_status_category_mean", "filter", 
  "num_valid_days", "num_valid_nights"
)

lasso_data <- combined_filtered %>%
  select(-all_of(exclude_vars))

# Define outcomes and clean names
response_vars <- c("term_academic_scr", "term_physical_scr", "term_military_scr")
response_names <- c("Academic Score", "Physical Score", "Military Score")
names(response_names) <- response_vars

results_list <- list()

# ============================================================================
# MAIN LOOP
# ============================================================================

for(response in response_vars) {
  
  clean_name <- response_names[response]
  
  cat("\n\n========================================\n")
  cat("OUTCOME:", clean_name, "\n")
  cat("========================================\n\n")
  
  # Set up y for this outcome
  y <- lasso_data[[response]]
  
  # Set up X (same for all outcomes)
  X <- lasso_data %>%
    select(-id, -all_of(response_vars)) %>% 
    select(where(is.numeric)) %>%
    as.matrix()
  
  # Drop columns with >10% missing
  na_prop_cols <- colMeans(is.na(X))
  X <- X[, na_prop_cols < 0.10]
  
  # Complete cases only
  complete_idx <- complete.cases(X, y)
  X_clean <- X[complete_idx, ]
  y_clean <- y[complete_idx]
  
  cat("Final dimensions:", nrow(X_clean), "x", ncol(X_clean), "\n")
  
  # Fit LASSO with CV
  set.seed(1991)
  cv_lasso <- cv.glmnet(X_clean, y_clean, alpha = 1, nfolds = 10)
  
  # ============================================================================
  # PLOT 1: CV LASSO PATH
  # ============================================================================
  
  cv_results <- data.frame(
    lambda = cv_lasso$lambda,
    log_lambda = log(cv_lasso$lambda),
    cvm = cv_lasso$cvm,
    cvsd = cv_lasso$cvsd,
    cvup = cv_lasso$cvup,
    cvlo = cv_lasso$cvlo,
    nzero = cv_lasso$nzero
  )
  
  p_cv <- ggplot(cv_results, aes(x = log_lambda, y = cvm)) +
    geom_ribbon(aes(ymin = cvlo, ymax = cvup), alpha = 0.2, fill = "#3498DB") +
    geom_line(color = "#3498DB", linewidth = 1) +
    geom_point(color = "#3498DB", size = 2) +
    geom_vline(xintercept = log(cv_lasso$lambda.min), 
               linetype = "dashed", color = "#27AE60", linewidth = 1) +
    geom_vline(xintercept = log(cv_lasso$lambda.1se), 
               linetype = "dashed", color = "#E74C3C", linewidth = 1) +
    annotate("text", x = log(cv_lasso$lambda.min), y = max(cv_results$cvup) * 0.95,
             label = "lambda[min]", parse = TRUE, hjust = -0.2, size = 4, family = "serif") +
    annotate("text", x = log(cv_lasso$lambda.1se), y = max(cv_results$cvup) * 0.95,
             label = "lambda[`1SE`]", parse = TRUE, hjust = -0.2, size = 4, family = "serif") +
    labs(x = expression(log(lambda)),
         y = "Mean-Squared Error",
         title = paste("Cross-Validation:", clean_name)) +
    theme_cowplot() +
    theme(
      text = element_text(size = 12, family = "serif"),
      plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
      axis.title = element_text(size = 12),
      axis.text = element_text(size = 10)
    )
  
  ggsave(paste0("figures/cv_lasso_", response, ".png"), 
         plot = p_cv, width = 8, height = 6, dpi = 300, bg = "white")
  
  # ============================================================================
  # Extract coefficients and predictions
  # ============================================================================
  
  lambda_min <- cv_lasso$lambda.min
  lambda_1se <- cv_lasso$lambda.1se
  
  coef_min <- coef(cv_lasso, s = "lambda.min")
  coef_1se <- coef(cv_lasso, s = "lambda.1se")
  
  nonzero_min <- coef_min[coef_min[,1] != 0, ]
  nonzero_1se <- coef_1se[coef_1se[,1] != 0, ]
  
  cat("\nFeatures selected (lambda.min):", length(nonzero_min) - 1, "\n")
  cat("Features selected (lambda.1se):", length(nonzero_1se) - 1, "\n\n")
  print(nonzero_1se)
  
  # Predictions and residuals
  y_pred_min <- predict(cv_lasso, newx = X_clean, s = "lambda.min")
  y_pred_1se <- predict(cv_lasso, newx = X_clean, s = "lambda.1se")
  
  resid_min <- as.vector(y_clean - y_pred_min)
  resid_1se <- as.vector(y_clean - y_pred_1se)
  
  # Shapiro-Wilk tests
  if(length(resid_min) <= 5000) {
    shapiro_min <- shapiro.test(resid_min)
    shapiro_1se <- shapiro.test(resid_1se)
  } else {
    shapiro_min <- shapiro.test(sample(resid_min, 5000))
    shapiro_1se <- shapiro.test(sample(resid_1se, 5000))
  }
  
  cat("\nShapiro-Wilk p-values:\n")
  cat("  lambda.min:", shapiro_min$p.value, "\n")
  cat("  lambda.1se:", shapiro_1se$p.value, "\n")
  
  # ============================================================================
  # PLOT 1B: LASSO COEFFICIENT PATH (Solution Path)
  # ============================================================================
  
  # Fit full LASSO path
  lasso_fit <- glmnet(X_clean, y_clean, alpha = 1)
  
  # Extract coefficient matrix
  coef_matrix <- as.matrix(coef(lasso_fit))
  coef_df <- data.frame(
    lambda = lasso_fit$lambda,
    log_lambda = log(lasso_fit$lambda),
    t(coef_matrix[-1, ])  # Remove intercept
  )
  
  # Convert to long format
  coef_long <- coef_df %>%
    pivot_longer(cols = -c(lambda, log_lambda), 
                 names_to = "variable", 
                 values_to = "coefficient") %>%
    filter(coefficient != 0 | variable %in% names(nonzero_1se))  # Keep relevant variables
  
  # Plot coefficient paths
  p_path <- ggplot(coef_long, aes(x = log_lambda, y = coefficient, 
                                  group = variable, color = variable)) +
    geom_line(linewidth = 0.8, alpha = 0.7) +
    geom_vline(xintercept = log(cv_lasso$lambda.min), 
               linetype = "dashed", color = "#27AE60", linewidth = 1) +
    geom_vline(xintercept = log(cv_lasso$lambda.1se), 
               linetype = "dashed", color = "#E74C3C", linewidth = 1) +
    annotate("text", x = log(cv_lasso$lambda.min), 
             y = max(coef_long$coefficient) * 0.95,
             label = "lambda[min]", parse = TRUE, hjust = -0.1, 
             size = 4, family = "serif") +
    annotate("text", x = log(cv_lasso$lambda.1se), 
             y = max(coef_long$coefficient) * 0.95,
             label = "lambda[`1SE`]", parse = TRUE, hjust = -0.1, 
             size = 4, family = "serif") +
    labs(x = expression(log(lambda)),
         y = "Coefficient Value",
         title = paste("LASSO Solution Path:", clean_name)) +
    theme_cowplot() +
    theme(
      text = element_text(size = 12, family = "serif"),
      plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
      legend.position = "none",  # Too many variables for legend
      axis.title = element_text(size = 12)
    )
  
  ggsave(paste0("figures/lasso_path_", response, ".png"), 
         plot = p_path, width = 8, height = 6, dpi = 300, bg = "white")
  
  # ============================================================================
  # PLOT 1C: NUMBER OF FEATURES VS LAMBDA
  # ============================================================================
  
  feature_count <- data.frame(
    lambda = lasso_fit$lambda,
    log_lambda = log(lasso_fit$lambda),
    n_features = lasso_fit$df
  )
  
  p_features <- ggplot(feature_count, aes(x = log_lambda, y = n_features)) +
    geom_line(color = "#3498DB", linewidth = 1.2) +
    geom_point(color = "#3498DB", size = 2, alpha = 0.6) +
    geom_vline(xintercept = log(cv_lasso$lambda.min), 
               linetype = "dashed", color = "#27AE60", linewidth = 1) +
    geom_vline(xintercept = log(cv_lasso$lambda.1se), 
               linetype = "dashed", color = "#E74C3C", linewidth = 1) +
    geom_hline(yintercept = length(nonzero_1se) - 1, 
               linetype = "dotted", color = "#E74C3C", linewidth = 0.8) +
    annotate("text", x = min(feature_count$log_lambda), 
             y = length(nonzero_1se) - 1,
             label = paste(length(nonzero_1se) - 1, "features"), 
             hjust = 0, vjust = -0.5, size = 4, family = "serif") +
    labs(x = expression(log(lambda)),
         y = "Number of Non-Zero Coefficients",
         title = paste("Feature Selection vs Penalty:", clean_name)) +
    theme_cowplot() +
    theme(
      text = element_text(size = 12, family = "serif"),
      plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
      axis.title = element_text(size = 12)
    )
  
  ggsave(paste0("figures/feature_count_", response, ".png"), 
         plot = p_features, width = 8, height = 6, dpi = 300, bg = "white")
  
  # ============================================================================
  # PLOT 2: QQ PLOTS (both lambdas side by side)
  # ============================================================================
  
  qq_data_min <- data.frame(
    theoretical = qqnorm(resid_min, plot.it = FALSE)$x,
    observed = qqnorm(resid_min, plot.it = FALSE)$y,
    lambda = "lambda_min"
  )
  
  qq_data_1se <- data.frame(
    theoretical = qqnorm(resid_1se, plot.it = FALSE)$x,
    observed = qqnorm(resid_1se, plot.it = FALSE)$y,
    lambda = "lambda_1se"
  )
  
  qq_data <- bind_rows(qq_data_min, qq_data_1se) %>%
    mutate(lambda = factor(lambda, 
                           levels = c("lambda_min", "lambda_1se"),
                           labels = c("Lambda Min", "Lambda 1SE")))
  
  p_qq <- ggplot(qq_data, aes(x = theoretical, y = observed)) +
    geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
    geom_abline(intercept = 0, slope = 1, color = "#E74C3C", 
                linetype = "dashed", linewidth = 1) +
    facet_wrap(~ lambda) +
    labs(x = "Theoretical Quantiles",
         y = "Sample Quantiles",
         title = paste("Normal Q-Q Plots:", clean_name)) +
    theme_cowplot() +
    theme(
      text = element_text(size = 12, family = "serif"),
      plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
      strip.text = element_text(size = 11),
      axis.title = element_text(size = 12)
    )
  
  ggsave(paste0("figures/qq_plots_", response, ".png"), 
         plot = p_qq, width = 10, height = 5, dpi = 300, bg = "white")
  
  # ============================================================================
  # PLOT 3: HISTOGRAMS (both lambdas side by side)
  # ============================================================================
  
  hist_data <- data.frame(
    residuals = c(resid_min, resid_1se),
    lambda = rep(c("lambda_min", "lambda_1se"), 
                 c(length(resid_min), length(resid_1se)))
  ) %>%
    mutate(lambda = factor(lambda, 
                           levels = c("lambda_min", "lambda_1se"),
                           labels = c("Lambda Min", "Lambda 1SE")))
  
  p_hist <- ggplot(hist_data, aes(x = residuals)) +
    geom_histogram(bins = 30, fill = "#3498DB", color = "white", alpha = 0.8) +
    geom_vline(data = hist_data %>% 
                 group_by(lambda) %>% 
                 summarise(mean_resid = mean(residuals)),
               aes(xintercept = mean_resid), color = "#E74C3C", 
               linetype = "dashed", linewidth = 1) +
    facet_wrap(~ lambda) +
    labs(x = "Residuals",
         y = "Frequency",
         title = paste("Residual Distributions:", clean_name)) +
    theme_cowplot() +
    theme(
      text = element_text(size = 12, family = "serif"),
      plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
      strip.text = element_text(size = 11),
      axis.title = element_text(size = 12)
    )
  
  ggsave(paste0("figures/residual_hist_", response, ".png"), 
         plot = p_hist, width = 10, height = 5, dpi = 300, bg = "white")
  
  # ============================================================================
  # PLOT 4: LASSO DIAGNOSTICS (4-panel for lambda.1se)
  # ============================================================================
  
  diag_data <- data.frame(
    fitted = as.vector(y_pred_1se),
    residuals = as.vector(resid_1se),
    std_residuals = as.vector(scale(resid_1se)),
    sqrt_abs_std_resid = sqrt(abs(scale(resid_1se))),
    obs_index = 1:length(resid_1se)
  )
  
  # Residuals vs Fitted
  p1 <- ggplot(diag_data, aes(x = fitted, y = residuals)) +
    geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
    geom_hline(yintercept = 0, color = "#E74C3C", linetype = "dashed", linewidth = 1) +
    geom_smooth(method = "loess", se = FALSE, color = "#27AE60", linewidth = 0.8) +
    labs(x = "Fitted Values", y = "Residuals",
         title = "Residuals vs Fitted") +
    theme_cowplot() +
    theme(text = element_text(size = 10, family = "serif"),
          plot.title = element_text(size = 11, face = "bold"))
  
  # Q-Q Plot
  p2 <- ggplot(qq_data_1se, aes(x = theoretical, y = observed)) +
    geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
    geom_abline(intercept = 0, slope = 1, color = "#E74C3C", 
                linetype = "dashed", linewidth = 1) +
    labs(x = "Theoretical Quantiles", y = "Sample Quantiles",
         title = "Normal Q-Q") +
    theme_cowplot() +
    theme(text = element_text(size = 10, family = "serif"),
          plot.title = element_text(size = 11, face = "bold"))
  
  # Scale-Location
  p3 <- ggplot(diag_data, aes(x = fitted, y = sqrt_abs_std_resid)) +
    geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
    geom_smooth(method = "loess", se = FALSE, color = "#27AE60", linewidth = 0.8) +
    labs(x = "Fitted Values", y = expression(sqrt("|Standardized Residuals|")),
         title = "Scale-Location") +
    theme_cowplot() +
    theme(text = element_text(size = 10, family = "serif"),
          plot.title = element_text(size = 11, face = "bold"))
  
  # Residuals vs Order
  p4 <- ggplot(diag_data, aes(x = obs_index, y = residuals)) +
    geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
    geom_hline(yintercept = 0, color = "#E74C3C", linetype = "dashed", linewidth = 1) +
    labs(x = "Observation Order", y = "Residuals",
         title = "Residuals vs Order") +
    theme_cowplot() +
    theme(text = element_text(size = 10, family = "serif"),
          plot.title = element_text(size = 11, face = "bold"))
  
  p_diagnostics <- grid.arrange(p1, p2, p3, p4, ncol = 2,
                                top = grid::textGrob(
                                  paste("LASSO Diagnostics:", clean_name),
                                  gp = grid::gpar(fontsize = 14, fontface = "bold", fontfamily = "serif")
                                ))
  
  ggsave(paste0("figures/lasso_diagnostics_", response, ".png"), 
         plot = p_diagnostics, width = 10, height = 10, dpi = 300, bg = "white")
  
  # ============================================================================
  # OLS with selected features (lambda.1se)
  # ============================================================================
  
  # Use lambda.min for military if 1se gives null model
  if(response == "term_military_scr" && (length(nonzero_1se) <= 1)) {
    selected_vars <- names(nonzero_min)[-1]
    cat("\n[Using lambda.min for military due to null model at lambda.1se]\n")
  } else {
    selected_vars <- names(nonzero_1se)[-1]
  }
  
  selected_vars <- selected_vars[selected_vars != "(Intercept)"]
  
  if(length(selected_vars) > 0) {
    ols_data <- lasso_data %>%
      filter(complete.cases(., !!sym(response))) %>%
      select(!!sym(response), all_of(selected_vars))
    
    ols_formula <- as.formula(paste(response, "~ ."))
    ols_model <- lm(ols_formula, data = ols_data)
    
    cat("\n--- OLS MODEL ---\n")
    print(summary(ols_model))
    
    # ============================================================================
    # PLOT 5: OLS DIAGNOSTICS
    # ============================================================================
    
    ols_diag_data <- data.frame(
      fitted = fitted(ols_model),
      residuals = residuals(ols_model),
      std_residuals = rstandard(ols_model),
      sqrt_abs_std_resid = sqrt(abs(rstandard(ols_model))),
      leverage = hatvalues(ols_model),
      cooks_d = cooks.distance(ols_model),
      obs_index = 1:nrow(ols_data)
    )
    
    # Residuals vs Fitted
    o1 <- ggplot(ols_diag_data, aes(x = fitted, y = residuals)) +
      geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
      geom_hline(yintercept = 0, color = "#E74C3C", linetype = "dashed", linewidth = 1) +
      geom_smooth(method = "loess", se = FALSE, color = "#27AE60", linewidth = 0.8) +
      labs(x = "Fitted Values", y = "Residuals",
           title = "Residuals vs Fitted") +
      theme_cowplot() +
      theme(text = element_text(size = 10, family = "serif"),
            plot.title = element_text(size = 11, face = "bold"))
    
    # Q-Q Plot
    qq_ols <- data.frame(
      theoretical = qqnorm(ols_diag_data$std_residuals, plot.it = FALSE)$x,
      observed = qqnorm(ols_diag_data$std_residuals, plot.it = FALSE)$y
    )
    
    o2 <- ggplot(qq_ols, aes(x = theoretical, y = observed)) +
      geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
      geom_abline(intercept = 0, slope = 1, color = "#E74C3C", 
                  linetype = "dashed", linewidth = 1) +
      labs(x = "Theoretical Quantiles", y = "Standardized Residuals",
           title = "Normal Q-Q") +
      theme_cowplot() +
      theme(text = element_text(size = 10, family = "serif"),
            plot.title = element_text(size = 11, face = "bold"))
    
    # Scale-Location
    o3 <- ggplot(ols_diag_data, aes(x = fitted, y = sqrt_abs_std_resid)) +
      geom_point(alpha = 0.5, size = 1.5, color = "#3498DB") +
      geom_smooth(method = "loess", se = FALSE, color = "#27AE60", linewidth = 0.8) +
      labs(x = "Fitted Values", y = expression(sqrt("|Standardized Residuals|")),
           title = "Scale-Location") +
      theme_cowplot() +
      theme(text = element_text(size = 10, family = "serif"),
            plot.title = element_text(size = 11, face = "bold"))
    
    # Residuals vs Leverage
    o4 <- ggplot(ols_diag_data, aes(x = leverage, y = std_residuals)) +
      geom_point(aes(size = cooks_d), alpha = 0.5, color = "#3498DB") +
      geom_hline(yintercept = 0, color = "#E74C3C", linetype = "dashed", linewidth = 1) +
      geom_vline(xintercept = 2 * length(selected_vars) / nrow(ols_diag_data), 
                 color = "#E74C3C", linetype = "dashed", linewidth = 0.8) +
      scale_size_continuous(range = c(1, 4), guide = "none") +
      labs(x = "Leverage", y = "Standardized Residuals",
           title = "Residuals vs Leverage") +
      theme_cowplot() +
      theme(text = element_text(size = 10, family = "serif"),
            plot.title = element_text(size = 11, face = "bold"))
    
    p_ols_diagnostics <- grid.arrange(o1, o2, o3, o4, ncol = 2,
                                      top = grid::textGrob(
                                        paste("OLS Diagnostics:", clean_name),
                                        gp = grid::gpar(fontsize = 14, fontface = "bold", fontfamily = "serif")
                                      ))
    
    ggsave(paste0("figures/ols_diagnostics_", response, ".png"), 
           plot = p_ols_diagnostics, width = 10, height = 10, dpi = 300, bg = "white")
    
    # ============================================================================
    # PLOT 6: Coefficient Plot with Confidence Intervals
    # ============================================================================
    
    coef_summary <- broom::tidy(ols_model, conf.int = TRUE) %>%
      filter(term != "(Intercept)") %>%
      mutate(
        term = str_replace_all(term, "_", " "),
        term = str_to_title(term),
        significant = if_else(p.value < 0.05, "Significant", "Not Significant")
      )
    
    if(nrow(coef_summary) > 0) {
      p_coef <- ggplot(coef_summary, aes(x = reorder(term, estimate), y = estimate)) +
        geom_hline(yintercept = 0, color = "gray50", linetype = "dashed", linewidth = 0.8) +
        geom_errorbar(aes(ymin = conf.low, ymax = conf.high, color = significant), 
                      width = 0.3, linewidth = 1) +
        geom_point(aes(color = significant), size = 3) +
        scale_color_manual(values = c("Significant" = "#E74C3C", "Not Significant" = "#95A5A6")) +
        coord_flip() +
        labs(x = "", y = "Coefficient Estimate",
             title = paste("OLS Coefficients:", clean_name),
             color = "") +
        theme_cowplot() +
        theme(
          text = element_text(size = 11, family = "serif"),
          plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
          legend.position = "bottom",
          axis.text.y = element_text(size = 9)
        )
      
      ggsave(paste0("figures/ols_coefficients_", response, ".png"), 
             plot = p_coef, width = 8, height = max(6, nrow(coef_summary) * 0.4), 
             dpi = 300, bg = "white")
    }
    
    # VIF
    if(length(selected_vars) > 1) {
      cat("\nVIF:\n")
      print(vif(ols_model))
    }
    
    cat("\nConfidence intervals:\n")
    print(confint(ols_model))
    
    # Store results
    results_list[[response]] <- list(
      cv_lasso = cv_lasso,
      ols_model = ols_model,
      selected_vars = selected_vars,
      n_features_min = length(nonzero_min) - 1,
      n_features_1se = length(nonzero_1se) - 1
    )
  } else {
    cat("\nNo features selected by lambda.1se - model is null\n")
    results_list[[response]] <- NULL
  }
  # Create predictor_names from what was actually used in LASSO
  predictor_names <- lasso_data %>%
    select(-id, -all_of(response_vars)) %>%
    select(where(is.numeric)) %>%
    names()
  
  # Also get actual count from one of your models
  actual_n_features <- ncol(results_list$term_academic_scr$cv_lasso$glmnet.fit$beta)
  
  cat("Predictor names count:", length(predictor_names), "\n")
  cat("Actual features in LASSO:", actual_n_features, "\n")
  # This is the ground truth
  actual_features_in_model <- results_list$term_academic_scr$X_matrix %>% colnames()
  length(actual_features_in_model)
  
  # These should match
  length(predictor_names)
  
}

# ============================================================================
# FINAL SUMMARY PLOT: Feature Selection Comparison
# ============================================================================

cat("\n\n========================================\n")
cat("FEATURE SELECTION SUMMARY\n")
cat("========================================\n")

summary_data <- data.frame(
  outcome = character(),
  n_features = numeric()
)

for(response in response_vars) {
  if(!is.null(results_list[[response]])) {
    cat("\n", response_names[response], ":", 
        length(results_list[[response]]$selected_vars), "features\n")
    cat("  ", paste(results_list[[response]]$selected_vars, collapse = ", "), "\n")
    
    summary_data <- bind_rows(
      summary_data,
      data.frame(
        outcome = response_names[response],
        n_features = length(results_list[[response]]$selected_vars)
      )
    )
  }
}

cat("\n\nAll plots saved to figures/ directory as high-resolution PNG files.\n")
cat("Ready for Overleaf!\n")