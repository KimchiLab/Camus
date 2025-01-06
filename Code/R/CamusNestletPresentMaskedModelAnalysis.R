dev.off()
rm(list = ls())

# Load Required Libraries
# Libraries are essential for data manipulation, model fitting, diagnostics, and visualization.
library(dplyr)  # For data wrangling
library(lme4)   # For linear mixed-effects models
library(DHARMa) # For residual diagnostics
library(glmmTMB) # For generalized linear mixed models, including zero-inflated models
library(emmeans) # For post-hoc analysis
library(nlme)    # For models with advanced variance structures
library(ggplot2) # For enhanced visualization

# Step 1: Load and Validate Dataset
# Load the dataset and ensure all necessary columns are present.
filename <- "TableLmeForR-None-WT-NestletPresentMasked.txt"
cat("Loading file:", filename, "\n")
alldata <- read.csv(filename)

# Validate the presence of required columns.
# These columns are required for filtering, grouping, and model fitting.
required_cols <- c("MouseID", "AgeBin", "Sex", "Genotype", "Substance", "LightDark", "Day", "Value")
if (!all(required_cols %in% colnames(alldata))) {
  stop("Missing required columns in the dataset!")
}

# Convert relevant columns to factors and ensure valid levels.
# Factorizing categorical variables is necessary for proper model interpretation.
alldata <- dplyr::mutate(alldata,
                         MouseID = factor(MouseID),
                         AgeBin = factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo")),
                         Sex = factor(Sex, levels = c("F", "M")),
                         Genotype = factor(Genotype, levels = c("WT", "5xFAD")),
                         Substance = factor(Substance, levels = c("None", "Saline")),
                         LightDark = factor(LightDark, levels = c("Dark", "Light")),
                         DayFactor = factor(Day, levels = c("1", "2", "3"))
)

# Step 2: Filter and Clean Data
# Focus on WT mice with "None" as the substance treatment. Remove NA values.
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT") %>%
  filter(!is.na(Value))

# Stop the script if the filtered dataset is empty.
if (nrow(subdata) == 0) stop("Filtered dataset is empty!")

# Add new columns for modeling. Log transformation helps normalize the data.
# 'Resp' represents the raw response values, and 'RespLog' is its log-transformed version.
subdata$Resp <- subdata$Value
subdata$RespLog <- log10(subdata$Resp + 1e-6)

# Create a shifted response variable to handle zero values in the Gamma distribution.
min_resp <- min(subdata$Resp, na.rm = TRUE)
subdata$Resp_shifted <- subdata$Resp + abs(min_resp) + 1e-6

# Step 3: Fit Initial Linear Mixed-Effects Model
# Establish a baseline model and evaluate its performance.
# This model includes interactions between AgeBin, LightDark, and DayFactor.
model_log <- lmer(RespLog ~ AgeBin * LightDark * DayFactor + (1 | MouseID), data = subdata)
summary(model_log)

# Step 4: Residual Diagnostics with DHARMa
# Use DHARMa to evaluate residual patterns, detect overdispersion, and identify outliers.
residuals_dharma <- simulateResiduals(fittedModel = model_log)
plot(residuals_dharma)  # Visualize residual patterns

# Test for extreme outliers in the residuals.
testOutliers(residuals_dharma)  # Checks for residuals beyond expected bounds.

# Test for overdispersion in the residuals.
testDispersion(residuals_dharma)  # Ensures model handles variability correctly.

# Test for quantile deviations in residuals.
testQuantiles(residuals_dharma)  # Checks for systematic biases in residuals.

# Step 5: Handle Outliers
# Remove observations with scaled residuals > 3 to reduce their influence.
outliers <- which(abs(residuals_dharma$scaledResiduals) > 3)
if (length(outliers) > 0) {
  subdata_clean <- subdata[-outliers, ]
} else {
  subdata_clean <- subdata
}

# Stop the script if the cleaned dataset is empty.
if (nrow(subdata_clean) == 0) stop("Dataset is empty after outlier removal!")

# Ensure Resp_shifted is consistent in the cleaned dataset.
# Recalculate the shifted response variable for the cleaned dataset.
subdata_clean$Resp_shifted <- subdata_clean$Resp + abs(min_resp) + 1e-6

# Step 6: Advanced Variance Structures with NLME
# Fit a model with heterogeneous variance structures to account for differences across groups.
# 'varComb' allows specification of different variance structures for LightDark and DayFactor.
model_nlme_extended <- lme(fixed = RespLog ~ AgeBin * LightDark * DayFactor,
                           random = ~ 1 | MouseID,
                           weights = varComb(varIdent(form = ~ 1 | LightDark),
                                             varIdent(form = ~ 1 | DayFactor)),
                           data = subdata_clean)
summary(model_nlme_extended)

# Step 7: Fit Zero-Inflated GLMM
# Use a zero-inflated Gamma GLMM to account for excess zeros and overdispersion.
# The zero-inflation model handles both the count of zeros and the response distribution.
model_zi <- glmmTMB(Resp_shifted ~ AgeBin * LightDark * DayFactor + (1 | MouseID),
                    family = ziGamma(link = "log"),
                    data = subdata_clean)
summary(model_zi)

# Plot 3: AIC/BIC Comparison for Variance Model
# Visualize AIC and BIC differences between LMM and Variance Model
models <- c("LMM", "Variance Model")
aic_values <- c(18470.5, 17779.36)
bic_values <- c(18490.5, 17927.99)

data_plot3 <- data.frame(models, AIC = aic_values, BIC = bic_values)
ggplot(data_plot3, aes(x = models)) +
  geom_bar(aes(y = AIC, fill = "AIC"), stat = "identity", position = "dodge", color = "black") +
  geom_bar(aes(y = BIC, fill = "BIC"), stat = "identity", position = "dodge", color = "black") +
  labs(title = "AIC/BIC Comparison for Variance Model", y = "Criterion Value", x = "Model") +
  scale_fill_manual(values = c("AIC" = "blue", "BIC" = "orange")) +
  theme_minimal()

# Plot 4: Zero-Inflated Model Residual Diagnostics
# Visualize residuals against predicted values for Zero-Inflated Model
residuals <- resid(model_zi, type = "response")
predicted <- predict(model_zi, type = "response")

ggplot(data.frame(predicted, residuals), aes(x = predicted, y = residuals)) +
  geom_point(alpha = 0.5, color = "blue") +
  geom_hline(yintercept = 0, linetype = "dashed", color = "red") +
  labs(title = "Zero-Inflated Model Residuals vs. Predicted", x = "Predicted Values", y = "Residuals") +
  theme_minimal()

# Step 8: Post-Hoc Analysis with Estimated Marginal Means
# Calculate and plot estimated marginal means to interpret interaction effects.
# Emmeans provides easy visualization and interpretation of fixed effect interactions.
emmeans_results <- emmeans(model_zi, ~ AgeBin * LightDark * DayFactor)
plot(emmeans_results)  # Visualize estimated marginal means

# Back-Transform Marginal Means for Easier Interpretation
emmeans_backtransformed <- emmeans(model_zi, ~ AgeBin * LightDark * DayFactor, type = "response")
summary(emmeans_backtransformed)
plot(emmeans_backtransformed) +
  labs(title = "Back-Transformed Marginal Means",
       x = "Factors",
       y = "Original Scale Means") +
  theme_minimal()

# Additional Post-Hoc Plots for Enhanced Interpretation

# Plot 5: Interaction Plot for AgeBin and LightDark
# Visualize the interaction effect of AgeBin and LightDark on the response variable.
emmeans_agebin_lightdark <- emmeans(model_zi, ~ AgeBin * LightDark)
plot(emmeans_agebin_lightdark, comparison = TRUE) +
  labs(title = "Interaction Plot: AgeBin vs. LightDark",
       x = "AgeBin",
       y = "Estimated Marginal Means") +
  theme_minimal()

# Plot 6: Interaction Plot for DayFactor and LightDark
# Visualize the interaction effect of DayFactor and LightDark on the response variable.
emmeans_dayfactor_lightdark <- emmeans(model_zi, ~ DayFactor * LightDark)
plot(emmeans_dayfactor_lightdark, comparison = TRUE) +
  labs(title = "Interaction Plot: DayFactor vs. LightDark",
       x = "DayFactor",
       y = "Estimated Marginal Means") +
  theme_minimal()

# Plot 7: Heatmap of Estimated Marginal Means
# Create a heatmap to visualize the interaction effects across all three factors.
emmeans_heatmap <- emmeans(model_zi, ~ AgeBin * LightDark * DayFactor)
emmeans_df <- as.data.frame(emmeans_heatmap)

# Convert factors for better plotting
emmeans_df$AgeBin <- as.factor(emmeans_df$AgeBin)
emmeans_df$LightDark <- as.factor(emmeans_df$LightDark)
emmeans_df$DayFactor <- as.factor(emmeans_df$DayFactor)

ggplot(emmeans_df, aes(x = LightDark, y = DayFactor, fill = emmean)) +
  geom_tile(color = "white") +
  facet_wrap(~ AgeBin, ncol = 1) +
  scale_fill_gradient2(low = "blue", high = "red", mid = "white", midpoint = mean(emmeans_df$emmean, na.rm = TRUE)) +
  labs(title = "Heatmap of Estimated Marginal Means",
       x = "LightDark",
       y = "DayFactor",
       fill = "EMMeans") +
  theme_minimal()

# Plot 8: Interaction Effect Plot for Three-Way Interaction
# A 3D visualization of AgeBin, LightDark, and DayFactor interaction.
emmeans_3way <- emmeans(model_zi, ~ AgeBin * LightDark * DayFactor)
emmeans_3way_df <- as.data.frame(emmeans_3way)

# Create a scatter plot for the three-way interaction
ggplot(emmeans_3way_df, aes(x = DayFactor, y = emmean, color = LightDark)) +
  geom_point(size = 3) +
  geom_line(aes(group = interaction(LightDark, AgeBin))) +
  facet_wrap(~ AgeBin) +
  labs(title = "Three-Way Interaction: AgeBin, LightDark, DayFactor",
       x = "DayFactor",
       y = "Estimated Marginal Means",
       color = "LightDark") +
  theme_minimal()

# Step 9: Sensitivity Analysis
# Compare the results of the zero-inflated model with and without outlier removal.
model_zi_no_outliers <- glmmTMB(Resp_shifted ~ AgeBin * LightDark * DayFactor + (1 | MouseID),
                                family = ziGamma(link = "log"),
                                data = subdata)
summary(model_zi_no_outliers)

# Step 10: Save Outputs (Optional)
# Save cleaned data and model objects for reproducibility.
# Uncomment the lines below to save the outputs.
# write.csv(subdata_clean, "Cleaned_Data.csv")  # Save the cleaned dataset.
# saveRDS(model_zi, "ZI_Model.rds")  # Save the zero-inflated model object.

