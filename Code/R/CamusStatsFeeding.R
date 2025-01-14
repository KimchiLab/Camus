# Load necessary libraries
library(lme4)
library(lmerTest)
library(emmeans)
library(ggplot2)
library(ggpubr)
library(dplyr)
library(MASS)
library(glmmTMB)
library(car)  # For residual diagnostics

# Set working directory
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

# Set contrasts for type III tests
options(contrasts = c("contr.sum", "contr.poly"))

# Clear workspace
rm(list=ls())

# Load data
filename <- "TableLmeForR-None-WT-Feeding.txt"
print(filename)
alldata <- read.csv(filename)

# Preprocess data
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order = TRUE, levels = c("1", "2", "3"))
})

# Filter data for analysis
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT")

# Visualize raw data
ggplot(subdata, aes(x = DayFactor, y = Value, color = Sex)) +
  geom_boxplot() +
  facet_wrap(~LightDark) +
  labs(title = "Raw Feeding Data", x = "Day", y = "Feeding Value") +
  theme_pubr()


# Define the IHS transformation function
ihs_transform <- function(y, theta) {
  if (theta <= 0) stop("Theta must be greater than 0")
  log(theta * y + sqrt((theta^2 * y^2) + 1)) / theta
}

# Apply transformations
subdata <- subdata %>%
  mutate(
    RespShifted = Value + 0.001,  # Shift for positivity
    LogResp = log(RespShifted),  # Log transformation
    SqrtResp = sqrt(RespShifted),  # Square root transformation
    InvResp = 1 / RespShifted,  # Reciprocal transformation
    LogitResp = log(RespShifted / (1 - RespShifted)),  # Logit transformation (ensure values in range (0, 1))
    IHSTransResp = ihs_transform(RespShifted, 9.99994448680631)  # Optimized IHS
  )


# Fit models for selected transformations
models <- list(
  "Log" = glmmTMB(LogResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "Sqrt" = glmmTMB(SqrtResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "Logit" = glmmTMB(LogitResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "IHS" = glmmTMB(IHSTransResp ~ Sex * LightDark * DayFactor + (1 | MouseID), family = beta_family(link = "logit"), data = subdata)
)

# Extract summaries and diagnostics
model_summaries <- lapply(models, summary)

# Residual diagnostics for each model
for (name in names(models)) {
  model <- models[[name]]
  residuals <- resid(model, type = "pearson")
  fitted_vals <- predict(model, type = "response")
  
  # Residual diagnostics plots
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

# Compare AIC values
aic_values <- sapply(models, AIC)
aic_values <- sort(aic_values)

# Visualize AIC comparisons
aic_df <- data.frame(Model = names(aic_values), AIC = aic_values)
ggplot(aic_df, aes(x = reorder(Model, AIC), y = AIC)) +
  geom_bar(stat = "identity", fill = "steelblue") +
  labs(title = "Model Comparison Based on AIC", x = "Model", y = "AIC Value") +
  theme_pubr()

# Save AIC comparison plot
ggsave("AIC_Comparison.png")

# Generate interaction plots for each model
for (name in names(models)) {
  model <- models[[name]]
  emm_results <- emmeans(model, ~ Sex * LightDark * DayFactor)
  
  # Interaction plot
  png(paste0(name, "_Interaction_Plot.png"), width = 800, height = 600)
  plot(emm_results, comparisons = TRUE) +
    labs(title = paste("Interaction Effects (", name, ")", sep = "")) +
    theme_pubr()
  dev.off()
}

# Post-hoc tests for interaction effects
post_hoc_results <- lapply(models, function(model) {
  emm <- emmeans(model, ~ Sex * LightDark * DayFactor)
  contrast(emm, method = "pairwise", adjust = "sidak")
})

# Save results to an RData file for documentation
save(list = c("model_summaries", "aic_values", "post_hoc_results"), file = "Feeding_Analysis_Results.RData")
