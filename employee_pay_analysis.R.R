# ==============================================================================
# ADVANCED ECONOMETRICS PROJECT - FULL R SCRIPT (PARTS 1 TO 4)
# ==============================================================================
# Description:
# This script performs the complete econometric analysis across all 4 parts:
#   - PART 1: Data Import, Outlier/Error Removal (N = 358), MICE Imputation,
#             and 75% / 25% Train/Test Split.
#   - PART 2: Linear Regression, Polynomial Alternative, 10-Fold CV, Test
#             Evaluation, Residual Diagnostics, Cook's Distance, and HC3 SEs.
#   - PART 3: Nonlinear Regression, Natural Cubic Splines, Multivariable GAMs,
#             Model Comparison via CV, Residual Checks, and Final Test Evaluation.
#   - PART 4: Binary Outcome Modeling (Logistic Regression, Logistic Splines,
#             Logistic GAM), Validation Split, Confusion Matrices, Threshold
#             Tuning (0.50 vs 0.30), and Final Test Classification.
# ==============================================================================


# ==============================================================================
# 0. LOAD REQUIRED PACKAGES
# ==============================================================================
# Uncomment the line below to install any missing packages:
# install.packages(c("readxl", "mice", "boot", "lmtest", "sandwich", "splines", "mgcv"))

library(readxl)     # For reading the Excel dataset
library(mice)       # For Multiple Imputation by Chained Equations (PMM)
library(boot)       # For K-fold cross-validation (cv.glm)
library(lmtest)     # For coefficient testing (coeftest)
library(sandwich)   # For heteroskedasticity-consistent standard errors (vcovHC)
library(splines)    # For natural cubic splines (ns) and B-splines (bs)
library(mgcv)       # For Generalized Additive Models (gam)


# ==============================================================================
# ==============================================================================
# PART 1: DATA CLEANING, OUTLIER REMOVAL (N = 358), MICE IMPUTATION & SPLIT
# ==============================================================================
# ==============================================================================

# ------------------------------------------------------------------------------
# 1.1. Import dataset and standardize column names
# ------------------------------------------------------------------------------
df <- read_excel("data9.xlsx", sheet = "Data")

# Replace any empty strings or whitespace-only cells with formal NA values
df[df == "" | df == " "] <- NA

# Replace spaces with underscores in column names to avoid formula parsing errors
# in functions such as boot::cv.glm() and mgcv::gam()
colnames(df) <- gsub(" ", "_", colnames(df))

# Convert categorical text variables to factors for MICE compatibility
df$Civil_status <- as.factor(df$Civil_status)

cat("Initial dataset dimensions:", nrow(df), "rows and", ncol(df), "columns.\n")

# ------------------------------------------------------------------------------
# 1.2. Clean coding errors in explanatory variables (X) while keeping NAs
# ------------------------------------------------------------------------------
# Business & logical rules based on the data dictionary (README):
# - Total_years_of_work: remove impossible values (e.g., 250), keep realistic ones (<= 60)
#   Note: 33 and 35 years are statistical outliers on a boxplot, but represent realistic
#   senior career profiles and are therefore retained.
# - Seniority_in_the_company: remove coding errors (e.g., 999), keep realistic ones (<= 60)
# - Job_level: strictly bounded between 1 (Technician I) and 5 (Management);
#   remove invalid codes 12 and 999.
# - Keep NA rows using is.na() so they can be imputed in the next step.

df_clean <- subset(
  df,
  (is.na(Total_years_of_work) | Total_years_of_work <= 60) &
    (is.na(Seniority_in_the_company) | Seniority_in_the_company <= 60) &
    (is.na(Job_level) | Job_level %in% c(1, 2, 3, 4, 5))
)

cat("Rows remaining after removing X coding errors:", nrow(df_clean), "\n")

# ------------------------------------------------------------------------------
# 1.3. Clean missing values and outliers in the outcome variable (Y: Hourly_rate)
# ------------------------------------------------------------------------------
# Step A: Identify statistical and extreme outliers in Hourly_rate using Tukey's IQR rule
# (This flags negative errors like -200, extreme values > 120, and boundary outliers)
outliers_Y <- boxplot.stats(df_clean$Hourly_rate)$out
cat("Detected outliers in Hourly_rate:", sort(outliers_Y), "\n")

# Step B: Remove rows where Hourly_rate is in the outlier list
df_clean <- subset(
  df_clean,
  is.na(Hourly_rate) | !(Hourly_rate %in% outliers_Y)
)

# Step C: Remove rows where the outcome Hourly_rate is missing (NA) prior to MICE
# We do not want to artificially impute our target variable Y.
df_clean <- subset(df_clean, !is.na(Hourly_rate))

cat("Rows remaining after cleaning Y and dropping missing Y:", nrow(df_clean), "\n")
# Expected output: exactly 358 rows.

# ------------------------------------------------------------------------------
# 1.4. Multiple Imputation by Chained Equations (MICE) on predictors X
# ------------------------------------------------------------------------------
# We use Predictive Mean Matching (method = 'pmm') so that imputed values are
# drawn from observed values of similar cases. This guarantees integer values
# for discrete/ordinal variables such as Job_level and Environment_satisfaction.
set.seed(123)
imputed_object <- mice(df_clean, m = 5, method = "pmm", printFlag = FALSE)

# Extract the first completed dataset
df_final <- complete(imputed_object, 1)

# ------------------------------------------------------------------------------
# 1.5. Post-imputation business consistency checks
# ------------------------------------------------------------------------------
# Rule 1: Total professional experience cannot be strictly less than company seniority
df_final$Total_years_of_work <- pmax(
  df_final$Total_years_of_work,
  df_final$Seniority_in_the_company
)

# Rule 2: According to the README, High_hourly_pay is strictly 1 if Hourly_rate > 52, else 0
df_final$High_hourly_pay <- ifelse(df_final$Hourly_rate > 52, 1, 0)

# Verify that there are 0 missing values left and check summary statistics
cat("\nMissing values per column after MICE:\n")
print(colSums(is.na(df_final)))
cat("\nSummary of the final cleaned dataset (N =", nrow(df_final), "):\n")
print(summary(df_final))

# ------------------------------------------------------------------------------
# 1.6. Train / Test Split (75% Training / 25% Untouched Test)
# ------------------------------------------------------------------------------
set.seed(42)
n_total <- nrow(df_final)
train_indices <- sample(1:n_total, size = round(0.75 * n_total))

train <- df_final[train_indices, ]
test  <- df_final[-train_indices, ]

cat("\nFinal Split -> Train size:", nrow(train), "| Test size:", nrow(test), "\n")
# Expected: Train = 268 rows, Test = 90 rows.


# ==============================================================================
# ==============================================================================
# PART 2: LINEAR REGRESSION, MODEL EVALUATION & DIAGNOSTICS (MODEL 1)
# ==============================================================================
# ==============================================================================

# ------------------------------------------------------------------------------
# 2.1. Confirm outcome and explanatory variables
# ------------------------------------------------------------------------------
# Continuous outcome Y: Hourly_rate
# Main predictors X: Total_years_of_work, Seniority_in_the_company, Job_level
# Objective: Both explanation (internal wage equity) and prediction (benchmarking).

# ------------------------------------------------------------------------------
# 2.2. Estimate baseline simple regression and multiple linear regression
# ------------------------------------------------------------------------------
# Simple baseline regression (using only Job_level)
model_simple <- lm(Hourly_rate ~ Job_level, data = train)
cat("\n--- PART 2: Simple Baseline Model Summary ---\n")
print(summary(model_simple))

# Multiple linear regression (main baseline specification)
model_multiple <- lm(
  Hourly_rate ~ Total_years_of_work + Seniority_in_the_company + Job_level,
  data = train
)
cat("\n--- PART 2: Multiple Linear Regression Summary ---\n")
print(summary(model_multiple))

cat("\n--- PART 2: 95% Confidence Intervals (Multiple Model) ---\n")
print(confint(model_multiple))

# ------------------------------------------------------------------------------
# 2.3. Explore an alternative specification (Nonlinear quadratic term)
# ------------------------------------------------------------------------------
# In labor economics (Mincer wage equation), experience exhibits diminishing
# marginal returns: wages grow fast early in a career and plateau later on.
model_nonlinear <- lm(
  Hourly_rate ~ Total_years_of_work + I(Total_years_of_work^2) +
    Seniority_in_the_company + Job_level,
  data = train
)
cat("\n--- PART 2: Alternative Quadratic Specification Summary ---\n")
print(summary(model_nonlinear))
print(confint(model_nonlinear))

# ------------------------------------------------------------------------------
# 2.4. Assess predictive performance (10-Fold Cross-Validation & Test Set)
# ------------------------------------------------------------------------------
# Re-estimate both specifications using glm() to make them compatible with boot::cv.glm()
cv_glm_base <- glm(
  Hourly_rate ~ Total_years_of_work + Seniority_in_the_company + Job_level,
  data = train
)
cv_glm_alt <- glm(
  Hourly_rate ~ Total_years_of_work + I(Total_years_of_work^2) +
    Seniority_in_the_company + Job_level,
  data = train
)

# 10-Fold Cross-Validation on the training sample
set.seed(42)
cv_10_base <- cv.glm(train, cv_glm_base, K = 10)
rmse_cv_base <- sqrt(cv_10_base$delta[1])

set.seed(42)
cv_10_alt <- cv.glm(train, cv_glm_alt, K = 10)
rmse_cv_alt <- sqrt(cv_10_alt$delta[1])

# Final out-of-sample evaluation on the untouched 25% test set
pred_test_base <- predict(model_multiple, newdata = test)
rmse_test_base <- sqrt(mean((test$Hourly_rate - pred_test_base)^2))
mae_test_base  <- mean(abs(test$Hourly_rate - pred_test_base))

pred_test_alt <- predict(model_nonlinear, newdata = test)
rmse_test_alt <- sqrt(mean((test$Hourly_rate - pred_test_alt)^2))
mae_test_alt  <- mean(abs(test$Hourly_rate - pred_test_alt))

# Print comparison table for Part 2
part2_perf_table <- data.frame(
  Specification = c("Baseline (Multiple Linear)", "Alternative (Quadratic)"),
  CV_10_RMSE_Train = round(c(rmse_cv_base, rmse_cv_alt), 4),
  Final_Test_RMSE  = round(c(rmse_test_base, rmse_test_alt), 4),
  Final_Test_MAE   = round(c(mae_test_base, mae_test_alt), 4)
)
cat("\n--- PART 2: Predictive Performance Comparison ---\n")
print(part2_perf_table)

# ------------------------------------------------------------------------------
# 2.5. Check regression assumptions and diagnostic plots
# ------------------------------------------------------------------------------
# Plot standard 2x2 diagnostic panel for the multiple linear regression
par(mfrow = c(2, 2))
plot(model_multiple, main = "Part 2: Diagnostics (Multiple Linear)")
par(mfrow = c(1, 1))

# ------------------------------------------------------------------------------
# 2.6. Investigate influential observations (Leverage, Studentized Residuals, Cook's D)
# ------------------------------------------------------------------------------
lev  <- hatvalues(model_multiple)
res  <- rstudent(model_multiple)
cook <- cooks.distance(model_multiple)

# Flag extreme studentized residuals (|res| > 3) and high Cook's distance (> 4/n)
high_res_idx  <- which(abs(res) > 3)
high_cook_idx <- which(cook > (4 / nobs(model_multiple)))

cat("\nObservations with |Studentized Residual| > 3:", high_res_idx, "\n")
cat("Observations with Cook's Distance > 4/n:", high_cook_idx, "\n")

# Plot Cook's distance and Residuals vs Leverage specifically
par(mfrow = c(1, 2))
plot(model_multiple, which = 4, main = "Cook's Distance")
plot(model_multiple, which = 5, main = "Residuals vs Leverage")
par(mfrow = c(1, 1))

# Inspect the single most influential observation in the training data
max_cook_idx <- which.max(cook)
cat("\nMost influential observation (Max Cook's D =", round(cook[max_cook_idx], 4), "):\n")
print(train[max_cook_idx, ])

# Sensitivity Analysis: Refit the multiple model without the most influential observation
train_no_infl <- train[-max_cook_idx, ]
model_no_infl <- lm(
  Hourly_rate ~ Total_years_of_work + Seniority_in_the_company + Job_level,
  data = train_no_infl
)

cat("\n--- PART 2: Sensitivity Analysis (Coefficients With vs Without Most Influential Obs) ---\n")
sensitivity_comparison <- cbind(
  Original_Coefs = coef(model_multiple),
  Without_Max_Cook = coef(model_no_infl)
)
print(round(sensitivity_comparison, 4))
# Conclusion: Coefficients remain stable; we do not delete the observation automatically.

# ------------------------------------------------------------------------------
# 2.7. Inference with heteroskedasticity-robust standard errors (HC3)
# ------------------------------------------------------------------------------
cat("\n--- PART 2: Conventional OLS Standard Errors ---\n")
print(coeftest(model_multiple))

cat("\n--- PART 2: HC3 Robust Standard Errors ---\n")
# Note: Robust SEs adjust uncertainty/p-values for potential heteroskedasticity,
# but do not change the point estimates (coefficients) or predictions.
print(coeftest(model_multiple, vcov. = vcovHC(model_multiple, type = "HC3")))


# ==============================================================================
# ==============================================================================
# PART 3: NONLINEAR REGRESSION, SPLINES AND GAMS (MODEL 1)
# ==============================================================================
# ==============================================================================

# ------------------------------------------------------------------------------
# 3.1. Revisit baseline model and visually explore nonlinear patterns
# ------------------------------------------------------------------------------
model_linear <- model_multiple

# Scatter plot of Y (Hourly_rate) vs main quantitative X (Total_years_of_work)
plot(
  train$Total_years_of_work, train$Hourly_rate,
  pch = 16, cex = 0.8, col = rgb(0.1, 0.4, 0.7, 0.6),
  xlab = "Total years of work",
  ylab = "Hourly Rate ($)",
  main = "Part 3: Hourly Rate vs Total Years of Work (Training Data)"
)
abline(lm(Hourly_rate ~ Total_years_of_work, data = train), col = "red", lwd = 2, lty = 2)
legend("bottomright", legend = "Simple Linear Trend", col = "red", lty = 2, lwd = 2)

# ------------------------------------------------------------------------------
# 3.2. Estimate a polynomial regression (Orthogonal Polynomials)
# ------------------------------------------------------------------------------
# Estimate degree-2 polynomial using poly() and test against nested linear model
model_poly <- lm(
  Hourly_rate ~ poly(Total_years_of_work, 2) + Seniority_in_the_company + Job_level,
  data = train
)
cat("\n--- PART 3: Orthogonal Polynomial (Degree 2) Summary ---\n")
print(summary(model_poly))

cat("\n--- PART 3: ANOVA Test (Linear vs Quadratic Polynomial) ---\n")
print(anova(model_linear, model_poly))

# Optional check with degree 3 to verify if cubic flexibility is needed
model_poly3 <- lm(
  Hourly_rate ~ poly(Total_years_of_work, 3) + Seniority_in_the_company + Job_level,
  data = train
)
cat("\n--- PART 3: ANOVA Test (Degree 2 vs Degree 3 Polynomial) ---\n")
print(anova(model_poly, model_poly3))

# ------------------------------------------------------------------------------
# 3.3. Estimate Spline Regressions (Natural Cubic Spline & B-Spline)
# ------------------------------------------------------------------------------
# Natural cubic spline with df = 4 (places 3 interior knots at quartiles and
# enforces linearity beyond boundary knots to avoid erratic tail behavior)
model_ns <- lm(
  Hourly_rate ~ ns(Total_years_of_work, df = 4) + Seniority_in_the_company + Job_level,
  data = train
)
cat("\n--- PART 3: Natural Cubic Spline (df = 4) Summary ---\n")
print(summary(model_ns))

# Optional comparison: Cubic B-spline with df = 5
model_bs <- lm(
  Hourly_rate ~ bs(Total_years_of_work, df = 5) + Seniority_in_the_company + Job_level,
  data = train
)

# Plot adjusted predictions over the observed range of Total_years_of_work,
# holding Seniority_in_the_company at its median and Job_level at its median (3)
x_grid <- seq(min(train$Total_years_of_work), max(train$Total_years_of_work), length.out = 200)
newdata_grid <- data.frame(
  Total_years_of_work      = x_grid,
  Seniority_in_the_company = median(train$Seniority_in_the_company),
  Job_level                = median(train$Job_level)
)

pred_grid_lin  <- predict(model_linear, newdata = newdata_grid)
pred_grid_poly <- predict(model_poly,   newdata = newdata_grid)
pred_grid_ns   <- predict(model_ns,     newdata = newdata_grid)

plot(
  train$Total_years_of_work, train$Hourly_rate,
  pch = 16, cex = 0.7, col = rgb(0.5, 0.5, 0.5, 0.4),
  xlab = "Total years of work",
  ylab = "Hourly Rate ($)",
  main = "Part 3: Fitted Curves (Holding Seniority & Job Level at Median)"
)
lines(x_grid, pred_grid_lin,  col = "red",       lwd = 2, lty = 2)
lines(x_grid, pred_grid_poly, col = "blue",      lwd = 2, lty = 3)
lines(x_grid, pred_grid_ns,   col = "darkgreen", lwd = 3, lty = 1)
legend(
  "bottomright",
  legend = c("Linear", "Quadratic Polynomial", "Natural Spline (df=4)"),
  col    = c("red", "blue", "darkgreen"),
  lty    = c(2, 3, 1),
  lwd    = c(2, 2, 3)
)

# ------------------------------------------------------------------------------
# 3.4. Fit and interpret a Multivariable GAM
# ------------------------------------------------------------------------------
# Smooth functions s() applied to quantitative predictors; Job_level enters as a factor
train_gam <- train
train_gam$Job_level <- as.factor(train_gam$Job_level)
test_gam  <- test
test_gam$Job_level  <- as.factor(test_gam$Job_level)

model_gam <- mgcv::gam(
  Hourly_rate ~ s(Total_years_of_work, k = 10) +
    s(Seniority_in_the_company, k = 5) + Job_level,
  data   = train_gam,
  method = "REML"
)

cat("\n--- PART 3: Multivariable GAM Summary (Check EDFs) ---\n")
print(summary(model_gam))

# Plot partial effects with shaded confidence bands
plot(model_gam, pages = 1, shade = TRUE, residuals = TRUE, main = "Part 3: GAM Partial Effects")

# ------------------------------------------------------------------------------
# 3.5. Compare models without using the test set (10-Fold Cross-Validation on Train)
# ------------------------------------------------------------------------------
# To ensure a strictly identical 10-fold CV split across Linear, Polynomial,
# Natural Spline, and GAM (since boot::cv.glm does not support mgcv::gam directly),
# we use a unified 10-fold cross-validation loop on the training set.
set.seed(42)
k_folds <- 10
fold_ids <- sample(rep(1:k_folds, length.out = nrow(train)))

cv_errors_lin  <- numeric(k_folds)
cv_errors_poly <- numeric(k_folds)
cv_errors_ns   <- numeric(k_folds)
cv_errors_gam  <- numeric(k_folds)

for (k in 1:k_folds) {
  tr_k  <- train[fold_ids != k, ]
  val_k <- train[fold_ids == k, ]
  
  tr_k_gam  <- train_gam[fold_ids != k, ]
  val_k_gam <- train_gam[fold_ids == k, ]
  
  # Fit models on fold k training subset
  m_lin_k  <- lm(Hourly_rate ~ Total_years_of_work + Seniority_in_the_company + Job_level, data = tr_k)
  m_poly_k <- lm(Hourly_rate ~ poly(Total_years_of_work, 2) + Seniority_in_the_company + Job_level, data = tr_k)
  m_ns_k   <- lm(Hourly_rate ~ ns(Total_years_of_work, df = 4) + Seniority_in_the_company + Job_level, data = tr_k)
  m_gam_k  <- mgcv::gam(
    Hourly_rate ~ s(Total_years_of_work, k = 10) + s(Seniority_in_the_company, k = 5) + Job_level,
    data = tr_k_gam, method = "REML"
  )
  
  # Compute squared errors on fold k validation subset
  cv_errors_lin[k]  <- mean((val_k$Hourly_rate - predict(m_lin_k,  newdata = val_k))^2)
  cv_errors_poly[k] <- mean((val_k$Hourly_rate - predict(m_poly_k, newdata = val_k))^2)
  cv_errors_ns[k]   <- mean((val_k$Hourly_rate - predict(m_ns_k,   newdata = val_k))^2)
  cv_errors_gam[k]  <- mean((val_k_gam$Hourly_rate - predict(m_gam_k, newdata = val_k_gam))^2)
}

part3_cv_table <- data.frame(
  Model = c("Linear", "Polynomial (Degree 2)", "Natural Spline (df = 4)", "Multivariable GAM"),
  CV_10_RMSE_Train = round(c(
    sqrt(mean(cv_errors_lin)),
    sqrt(mean(cv_errors_poly)),
    sqrt(mean(cv_errors_ns)),
    sqrt(mean(cv_errors_gam))
  ), 4)
)
cat("\n--- PART 3: 10-Fold Cross-Validation RMSE Comparison (Train) ---\n")
print(part3_cv_table)

# ------------------------------------------------------------------------------
# 3.6. Diagnose residuals and check model adequacy
# ------------------------------------------------------------------------------
par(mfrow = c(2, 2))

# 1. Linear Model: Residuals vs Fitted
plot(
  fitted(model_linear), residuals(model_linear),
  xlab = "Fitted values", ylab = "Residuals",
  main = "Linear: Residuals vs Fitted", pch = 16, cex = 0.6, col = "blue"
)
abline(h = 0, col = "red", lty = 2, lwd = 2)

# 2. Natural Spline: Residuals vs Fitted
plot(
  fitted(model_ns), residuals(model_ns),
  xlab = "Fitted values", ylab = "Residuals",
  main = "Natural Spline: Residuals vs Fitted", pch = 16, cex = 0.6, col = "darkgreen"
)
abline(h = 0, col = "red", lty = 2, lwd = 2)

# 3. Linear Model: Residuals vs Main X (Total_years_of_work)
plot(
  train$Total_years_of_work, residuals(model_linear),
  xlab = "Total years of work", ylab = "Residuals",
  main = "Linear: Residuals vs Main X", pch = 16, cex = 0.6, col = "blue"
)
abline(h = 0, col = "red", lty = 2, lwd = 2)

# 4. Natural Spline: Residuals vs Main X (Total_years_of_work)
plot(
  train$Total_years_of_work, residuals(model_ns),
  xlab = "Total years of work", ylab = "Residuals",
  main = "Natural Spline: Residuals vs Main X", pch = 16, cex = 0.6, col = "darkgreen"
)
abline(h = 0, col = "red", lty = 2, lwd = 2)

par(mfrow = c(1, 1))

# Run mgcv::gam.check() to inspect GAM convergence, basis dimension k, and Q-Q plot
cat("\n--- PART 3: GAM Adequacy Checks (gam.check) ---\n")
mgcv::gam.check(model_gam)

# ------------------------------------------------------------------------------
# 3.7. Final test evaluation and business conclusion
# ------------------------------------------------------------------------------
# Evaluate the selected Natural Spline specification once on the untouched test set
pred_test_ns <- predict(model_ns, newdata = test)
test_rmse_ns <- sqrt(mean((test$Hourly_rate - pred_test_ns)^2))
test_mae_ns  <- mean(abs(test$Hourly_rate - pred_test_ns))

cat("\n--- PART 3: Final Untouched Test Set Evaluation ---\n")
cat("Part 2 Linear Baseline -> Test RMSE:", round(rmse_test_base, 4), "| Test MAE:", round(mae_test_base, 4), "\n")
cat("Part 3 Natural Spline  -> Test RMSE:", round(test_rmse_ns, 4),   "| Test MAE:", round(test_mae_ns, 4), "\n")


# ==============================================================================
# ==============================================================================
# PART 4: LOGISTIC REGRESSION, CLASSIFICATION, SPLINES & GAMS (MODEL 2)
# ==============================================================================
# ==============================================================================

# ------------------------------------------------------------------------------
# 4.1. Define the binary event and create the Validation split within Train
# ------------------------------------------------------------------------------
# Binary outcome Y: High_hourly_pay (1 = Yes [Hourly_rate > 52], 0 = No)
# Positive class (event of interest): 1 ("Yes")

cat("\n--- PART 4: Class Frequencies in Full Training Sample (N =", nrow(train), ") ---\n")
print(table(High_hourly_pay = train$High_hourly_pay))
print(round(prop.table(table(High_hourly_pay = train$High_hourly_pay)), 4))

# Split the 75% training sample (268 rows) into:
# - train_fit (80% of train = 214 rows) for fitting candidate classification models
# - valid     (20% of train = 54 rows)  for threshold tuning and model selection
# The 25% test set (90 rows) remains completely untouched until Step 4.8.
set.seed(123)
n_train <- nrow(train)
fit_idx <- sample(1:n_train, size = round(0.80 * n_train))

train_fit <- train[fit_idx, ]
valid     <- train[-fit_idx, ]

cat("\nValidation Split -> train_fit:", nrow(train_fit), "rows | valid:", nrow(valid), "rows\n")

# ------------------------------------------------------------------------------
# 4.2. Estimate and interpret a multivariable logistic regression
# ------------------------------------------------------------------------------
model_logit <- glm(
  High_hourly_pay ~ Total_years_of_work + Seniority_in_the_company + Job_level,
  family = binomial(),
  data   = train_fit
)

cat("\n--- PART 4: Multivariable Logistic Regression Summary ---\n")
print(summary(model_logit))

cat("\n--- PART 4: Odds Ratios and 95% Confidence Intervals ---\n")
print(round(exp(cbind(Odds_Ratio = coef(model_logit), confint(model_logit))), 4))

# ------------------------------------------------------------------------------
# 4.3. Build a confusion matrix and evaluate classification (Threshold = 0.50)
# ------------------------------------------------------------------------------
# Predict event probabilities on the validation subset
p_logit <- predict(model_logit, newdata = valid, type = "response")
y_valid <- as.integer(valid$High_hourly_pay == 1)

# Helper function to compute confusion matrix counts and classification metrics
metrics <- function(prob, truth, threshold = 0.50) {
  pred <- as.integer(prob >= threshold)
  tp <- sum(pred == 1 & truth == 1)
  tn <- sum(pred == 0 & truth == 0)
  fp <- sum(pred == 1 & truth == 0)
  fn <- sum(pred == 0 & truth == 1)
  c(
    Accuracy    = mean(pred == truth),
    Sensitivity = if ((tp + fn) > 0) tp / (tp + fn) else NA_real_,
    Specificity = if ((tn + fp) > 0) tn / (tn + fp) else NA_real_,
    TP = tp, FP = fp, FN = fn, TN = tn
  )
}

pred_logit_050 <- as.integer(p_logit >= 0.50)
cat("\n--- PART 4: Validation Confusion Matrix (Logistic, Threshold = 0.50) ---\n")
print(table(Predicted = pred_logit_050, Actual = y_valid))
print(round(metrics(p_logit, y_valid, threshold = 0.50), 4))

# ------------------------------------------------------------------------------
# 4.4. Investigate the classification threshold (Threshold = 0.30 vs 0.50)
# ------------------------------------------------------------------------------
pred_logit_030 <- as.integer(p_logit >= 0.30)
cat("\n--- PART 4: Validation Confusion Matrix (Logistic, Threshold = 0.30) ---\n")
print(table(Predicted = pred_logit_030, Actual = y_valid))
print(round(metrics(p_logit, y_valid, threshold = 0.30), 4))

cat("\n--- PART 4: Threshold Trade-off Summary (0.50 vs 0.30) ---\n")
threshold_comp <- rbind(
  Threshold_0.50 = metrics(p_logit, y_valid, threshold = 0.50),
  Threshold_0.30 = metrics(p_logit, y_valid, threshold = 0.30)
)
print(round(threshold_comp, 4))

# ------------------------------------------------------------------------------
# 4.5. Estimate a Logistic Natural Cubic Spline model
# ------------------------------------------------------------------------------
model_ns_logit <- glm(
  High_hourly_pay ~ ns(Total_years_of_work, df = 4) + Seniority_in_the_company + Job_level,
  family = binomial(),
  data   = train_fit
)
cat("\n--- PART 4: Logistic Natural Spline (df = 4) Summary ---\n")
print(summary(model_ns_logit))

p_ns <- predict(model_ns_logit, newdata = valid, type = "response")

# Plot predicted probabilities across Total_years_of_work (Logistic vs Logistic Spline)
prob_grid_logit <- predict(model_logit,    newdata = newdata_grid, type = "response")
prob_grid_ns    <- predict(model_ns_logit, newdata = newdata_grid, type = "response")

plot(
  x_grid, prob_grid_ns, type = "l", lwd = 3, col = "darkgreen",
  ylim = c(0, 1),
  xlab = "Total years of work",
  ylab = "Predicted Probability of High Hourly Pay (> $52)",
  main = "Part 4: Predicted Probabilities (Holding Seniority & Job Level at Median)"
)
lines(x_grid, prob_grid_logit, lwd = 2, col = "blue", lty = 2)
legend(
  "topleft",
  legend = c("Logistic Natural Spline (df=4)", "Standard Linear Logistic"),
  col    = c("darkgreen", "blue"),
  lty    = c(1, 2),
  lwd    = c(3, 2)
)

# ------------------------------------------------------------------------------
# 4.6. Fit and interpret a Logistic GAM
# ------------------------------------------------------------------------------
train_fit_gam <- train_fit
train_fit_gam$Job_level <- as.factor(train_fit_gam$Job_level)
valid_gam <- valid
valid_gam$Job_level <- as.factor(valid_gam$Job_level)

model_gam_logit <- mgcv::gam(
  High_hourly_pay ~ s(Total_years_of_work, k = 10) +
    s(Seniority_in_the_company, k = 5) + Job_level,
  family = binomial(),
  data   = train_fit_gam,
  method = "REML"
)

cat("\n--- PART 4: Logistic GAM Summary ---\n")
print(summary(model_gam_logit))

# Plot smooth effects on the log-odds scale
plot(model_gam_logit, pages = 1, shade = TRUE, main = "Part 4: Logistic GAM Partial Effects (Log-Odds)")
mgcv::gam.check(model_gam_logit)

p_gam <- predict(model_gam_logit, newdata = valid_gam, type = "response")

# ------------------------------------------------------------------------------
# 4.7. Compare candidate models on the Validation subset
# ------------------------------------------------------------------------------
cat("\n--- PART 4: Model Comparison on Validation Set (Threshold = 0.50) ---\n")
comp_valid_050 <- rbind(
  Logistic = metrics(p_logit, y_valid, threshold = 0.50),
  Spline   = metrics(p_ns,    y_valid, threshold = 0.50),
  GAM      = metrics(p_gam,   y_valid, threshold = 0.50)
)
print(round(comp_valid_050, 4))

cat("\n--- PART 4: Model Comparison on Validation Set (Adjusted Threshold = 0.30) ---\n")
comp_valid_030 <- rbind(
  Logistic = metrics(p_logit, y_valid, threshold = 0.30),
  Spline   = metrics(p_ns,    y_valid, threshold = 0.30),
  GAM      = metrics(p_gam,   y_valid, threshold = 0.30)
)
print(round(comp_valid_030, 4))

# ------------------------------------------------------------------------------
# 4.8. Final Test Evaluation and Business Conclusion
# ------------------------------------------------------------------------------
# Based on validation evidence, we select the Logistic Natural Spline (df = 4)
# with the 0.30 classification threshold (to prioritize sensitivity and detect
# high-earning profiles). We refit the model on the ENTIRE 75% training set (N = 268)
# and evaluate it once on the untouched 25% test set (N = 90).

final_logit_model <- glm(
  High_hourly_pay ~ ns(Total_years_of_work, df = 4) + Seniority_in_the_company + Job_level,
  family = binomial(),
  data   = train
)

chosen_threshold <- 0.30
p_test    <- predict(final_logit_model, newdata = test, type = "response")
y_test    <- as.integer(test$High_hourly_pay == 1)
pred_test <- as.integer(p_test >= chosen_threshold)

cat("\n--- PART 4: Final Confusion Matrix on Untouched Test Set (N = 90, Threshold = 0.30) ---\n")
print(table(Predicted = pred_test, Actual = y_test))

cat("\n--- PART 4: Final Test Classification Metrics ---\n")
print(round(metrics(p_test, y_test, threshold = chosen_threshold), 4))

# ==============================================================================
# END OF SCRIPT
# ==============================================================================