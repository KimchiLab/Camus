dev.off()
rm(list = ls())

# Load Required Libraries
library(dplyr)  # For data wrangling
library(ggplot2) # For visualization
library(glmmTMB) # For generalized linear mixed models
library(emmeans) # For post-hoc analysis

# Step 1: Load and Validate Dataset
filename <- "TableLmeForR-None-WT-NestletPresentMasked.txt"
cat("Loading file:", filename, "\n")
alldata <- read.csv(filename)

# Validate the presence of required columns
required_cols <- c("MouseID", "AgeBin", "Sex", "Genotype", "Substance", "LightDark", "Day", "Value")
if (!all(required_cols %in% colnames(alldata))) {
  stop("Missing required columns in the dataset!")
}

# Convert relevant columns to factors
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
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT") %>%
  filter(!is.na(Value))

if (nrow(subdata) == 0) stop("Filtered dataset is empty!")

subdata$Resp <- subdata$Value
min_resp <- min(subdata$Resp, na.rm = TRUE)
subdata$Resp_shifted <- subdata$Resp + abs(min_resp) + 1e-6

# Step 3: Fit Gamma GLMM
cat("Fitting Gamma GLMM...\n")
gamma_glmm <- glmmTMB(Resp_shifted ~ AgeBin * LightDark * DayFactor + (1 | MouseID),
                      family = Gamma(link = "log"),
                      data = subdata)
summary_gamma <- summary(gamma_glmm)
cat("Model Summary:\n")
print(summary_gamma)

# Step 4: Post-Hoc Testing
cat("Performing post-hoc analysis...\n")
emm_results <- emmeans(gamma_glmm, ~ AgeBin * LightDark * DayFactor)
cat("Post-hoc results:\n")
print(summary(emm_results))

# Step 5: Visualization
cat("Generating plots...\n")

# Interaction plot
interaction_plot <- plot(emm_results, comparison = TRUE) +
  labs(title = "Estimated Marginal Means", x = "Factors", y = "Response") +
  theme_minimal()
print(interaction_plot)

# Residuals plot
residuals <- resid(gamma_glmm, type = "pearson")
predicted <- predict(gamma_glmm, type = "response")
residuals_plot <- ggplot(data.frame(predicted, residuals), aes(x = predicted, y = residuals)) +
  geom_point(alpha = 0.5, color = "blue") +
  geom_hline(yintercept = 0, linetype = "dashed", color = "red") +
  labs(title = "Residuals vs Predicted", x = "Predicted Values", y = "Residuals") +
  theme_minimal()
print(residuals_plot)

# Histogram of residuals
histogram_residuals <- ggplot(data.frame(residuals), aes(x = residuals)) +
  geom_histogram(bins = 30, fill = "blue", color = "black", alpha = 0.7) +
  labs(title = "Histogram of Residuals", x = "Residuals", y = "Frequency") +
  theme_minimal()
print(histogram_residuals)

# QQ Plot
qq_plot <- ggplot(data.frame(sample = residuals), aes(sample = residuals)) +
  stat_qq() +
  stat_qq_line(color = "red", linetype = "dashed") +
  labs(title = "QQ Plot of Residuals", x = "Theoretical Quantiles", y = "Sample Quantiles") +
  theme_minimal()
print(qq_plot)

# Heatmap of marginal means
emm_df <- as.data.frame(emm_results)
emm_df$AgeBin <- as.factor(emm_df$AgeBin)
emm_df$LightDark <- as.factor(emm_df$LightDark)
emm_df$DayFactor <- as.factor(emm_df$DayFactor)
heatmap_plot <- ggplot(emm_df, aes(x = LightDark, y = DayFactor, fill = emmean)) +
  geom_tile(color = "white") +
  facet_wrap(~ AgeBin, ncol = 1) +
  scale_fill_gradient2(low = "blue", high = "red", mid = "white", midpoint = mean(emm_df$emmean, na.rm = TRUE)) +
  labs(title = "Heatmap of Estimated Marginal Means", x = "LightDark", y = "DayFactor", fill = "EMMeans") +
  theme_minimal()
print(heatmap_plot)

cat("Analysis complete.\n")
