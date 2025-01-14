# ---- Load Necessary Libraries ----
library(lme4)        # Linear mixed-effects models
library(lmerTest)    # P-values for lme4 models
library(emmeans)     # Estimated marginal means and post-hoc analysis
library(ggplot2)     # Visualization
library(ggpubr)      # Publication-ready graphics
library(dplyr)       # Data wrangling
library(MASS)        # Additional statistical functions
library(glmmTMB)     # Generalized linear mixed models
library(car)         # Residual diagnostics
library(patchwork)   # Combining multiple plots

# ---- Set Working Directory ----
# Adjust the path to your specific analysis folder
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

# ---- Configure R Environment ----
# Set contrasts for type III tests
options(contrasts = c("contr.sum", "contr.poly"))

# Clear workspace
rm(list = ls())

# ---- Load and Preprocess Data ----
filename <- "TableLmeForR-None-WT-Feeding.txt"
cat("Loading data from:", filename, "\n")
alldata <- read.csv(filename)

# Preprocessing: Convert columns to factors and set levels
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order = TRUE, levels = c("1", "2", "3"))
})

# Filter data: Focus on 'None' substance and WT genotype
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT")

# ---- Step 1: Visualize Raw Data ----
ggplot(subdata, aes(x = DayFactor, y = Value, color = Sex)) +
  geom_boxplot() +
  facet_wrap(~LightDark) +
  labs(title = "Raw Feeding Data", x = "Day", y = "Feeding Value") +
  theme_pubr()

# ---- Step 2: Define Transformations ----
# Define the IHS transformation function
ihs_transform <- function(y, theta) {
  if (theta <= 0) stop("Theta must be greater than 0")
  log(theta * y + sqrt((theta^2 * y^2) + 1)) / theta
}

# Apply transformations
subdata <- subdata %>%
  mutate(
    RespShifted = Value + 0.001,  # Shift to ensure positivity
    LogResp = log(RespShifted),  # Log transformation
    SqrtResp = sqrt(RespShifted),  # Square root transformation
    InvResp = 1 / RespShifted,  # Reciprocal transformation
    LogitResp = log(RespShifted / (1 - RespShifted)),  # Logit transformation
    IHSTransResp = ihs_transform(RespShifted, 9.99994448680631)  # Optimized IHS transformation
  )

# ---- Step 3: Visualize Transformed Data ----
# Create histograms for each transformation
histograms <- list(
  ggplot(subdata, aes(x = RespShifted)) +
    geom_histogram(bins = 30, fill = "skyblue", color = "black") +
    labs(title = "Shifted Data", x = "RespShifted", y = "Count") +
    theme_minimal(),
  
  ggplot(subdata, aes(x = LogResp)) +
    geom_histogram(bins = 30, fill = "lightgreen", color = "black") +
    labs(title = "Log Transformation", x = "LogResp", y = "Count") +
    theme_minimal(),
  
  ggplot(subdata, aes(x = SqrtResp)) +
    geom_histogram(bins = 30, fill = "coral", color = "black") +
    labs(title = "Square Root Transformation", x = "SqrtResp", y = "Count") +
    theme_minimal(),
  
  ggplot(subdata, aes(x = InvResp)) +
    geom_histogram(bins = 30, fill = "gold", color = "black") +
    labs(title = "Reciprocal Transformation", x = "InvResp", y = "Count") +
    theme_minimal(),
  
  ggplot(subdata, aes(x = LogitResp)) +
    geom_histogram(bins = 30, fill = "orchid", color = "black") +
    labs(title = "Logit Transformation", x = "LogitResp", y = "Count") +
    theme_minimal(),
  
  ggplot(subdata, aes(x = IHSTransResp)) +
    geom_histogram(bins = 30, fill = "steelblue", color = "black") +
    labs(title = "IHS Transformation", x = "IHSTransResp", y = "Count") +
    theme_minimal()
)

# Combine histograms into a single figure
combined_histograms <- wrap_plots(histograms, ncol = 2)

# Save and display the combined histogram figure
ggsave(
  filename = "Transformed_Data_Histograms.png",
  plot = combined_histograms,
  width = 14, height = 10
)
print(combined_histograms)

# ---- Step 4: Fit Models ----
# Fit models for selected transformations
models <- list(
  "Log" = glmmTMB(LogResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "Sqrt" = glmmTMB(SqrtResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "Logit" = glmmTMB(LogitResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "IHS" = glmmTMB(IHSTransResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = beta_family(link = "logit"), data = subdata)
)

# ---- Step 5: Model Diagnostics ----
# Residual diagnostics for each model
for (name in names(models)) {
  model <- models[[name]]
  residuals <- resid(model, type = "pearson")
  fitted_vals <- predict(model, type = "response")
  
  png(paste0(name, "_Diagnostics.png"), width = 800, height = 600)
  par(mfrow = c(1, 3))
  hist(residuals, main = paste("Residuals Histogram (", name, ")", sep = ""), xlab = "Residuals")
  qqnorm(residuals, main = paste("QQ Plot (", name, ")", sep = ""))
  qqline(residuals, col = "red")
  plot(fitted_vals, residuals,
       main = paste("Residuals vs Fitted (", name, ")", sep = ""),
       xlab = "Fitted Values", ylab = "Residuals")
  abline(h = 0, col = "red")
  dev.off()
}


# ---- Step 6: Compare Models ----
# Compare AIC values
aic_values <- sapply(models, AIC)  # Extract AIC values for each model
aic_df <- data.frame(Model = names(aic_values), AIC = aic_values)  # Create a dataframe

# Sort the dataframe by AIC for better visualization
aic_df <- aic_df %>%
  arrange(AIC)

# Improved AIC comparison plot
aic_plot <- ggplot(aic_df, aes(x = reorder(Model, AIC), y = AIC)) +
  geom_bar(stat = "identity", fill = c("skyblue", "steelblue", "lightgreen", "gold")) +  # Highlight best model
  geom_text(aes(label = round(AIC, 2)), vjust = -0.5, size = 4) +  # Add AIC value labels
  labs(
    title = "Model Comparison Based on AIC",
    x = "Model",
    y = "AIC Value"
  ) +
  theme_pubr() +  # Use a clean theme for publication-ready graphics
  theme(
    axis.text.x = element_text(size = 12, angle = 45, hjust = 1),  # Rotate x-axis labels for readability
    axis.title = element_text(size = 14),
    plot.title = element_text(size = 16, hjust = 0.5)
  )

# Save and display the plot
ggsave("Improved_AIC_Comparison.png", plot = aic_plot, width = 10, height = 7)
print(aic_plot)


# ---- Step 7: Save Results for GitHub ----
# Save model summaries and AIC values
save(
  list = c("model_summaries", "aic_values"),
  file = "C:/Users/fpn6121/OneDrive - Northwestern University/Shared Documents - Kimchi Lab/Animal Research/Camus System/Camus Paper/Statistics/Feeding/Feeding_Analysis_Results.RData"
)


