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
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

# ---- Configure R Environment ----
options(contrasts = c("contr.sum", "contr.poly"))
rm(list = ls())  # Clear workspace

# ---- Set Analysis Variable ----
# Specify the variable you want to analyze
analysis_variable <- "Feeding"  # Change to "Drinking", etc., as needed

# ---- Load and Preprocess Data ----
filename <- paste0("TableLmeForR-None-WT-", analysis_variable, ".txt")
cat("Loading data from:", filename, "\n")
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

# ---- Step 1: Visualize Raw Data ----
raw_plot <- ggplot(subdata, aes(x = DayFactor, y = Value, color = Sex)) +
  geom_boxplot() +
  facet_wrap(~LightDark) +
  labs(
    title = paste("Raw", analysis_variable, "Data"),
    x = "Day",
    y = paste(analysis_variable, "Value")
  ) +
  theme_pubr()

# Save the raw data plot
ggsave(
  filename = paste0(analysis_variable, "_Raw_Data_Plot.png"),
  plot = raw_plot,
  width = 10,
  height = 7
)
print(raw_plot)



# ---- Step 2: Define Transformations ----
# Function to apply the Inverse Hyperbolic Sine (IHS) transformation
# - `y`: Response variable (must be positive)
# - `theta`: Scaling parameter for the transformation
ihs_transform <- function(y, theta) {
  if (theta <= 0) stop("Theta must be greater than 0")  # Validate theta
  log(theta * y + sqrt((theta^2 * y^2) + 1)) / theta   # IHS formula
}

# Function to optimize the theta value for the IHS transformation
# - `theta`: Candidate theta value
# - `data`: Dataset containing the response variable (RespShifted)
optimize_theta <- function(theta, data) {
  # Apply the IHS transformation to the response variable
  response_ihs <- ihs_transform(data$RespShifted, theta)
  
  # Fit a Generalized Linear Mixed Model (GLMM) with the transformed response
  model <- glmmTMB(
    response_ihs ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID),  # Fixed and random effects
    family = beta_family(link = "logit"),  # Beta family for non-integer response
    data = data
  )
  
  # Return the negative log-likelihood of the model (minimizing this improves fit)
  return(-logLik(model))
}

# ---- Step 2.1: Prepare Data for Transformation ----
# Add a small constant to the response variable to ensure positivity
# - Required for transformations like log and IHS
subdata <- subdata %>%
  mutate(RespShifted = Value + 0.001)  # Small constant added to avoid log(0)

# ---- Step 2.2: Calculate Optimized Theta ----
# Use the `optimize` function to find the theta that minimizes the negative log-likelihood
# - `interval`: Range for theta values to search within (adjust if needed)
# - `data`: The filtered dataset (subdata)
opt_result <- optimize(
  f = optimize_theta,       # Function to optimize
  interval = c(0.01, 10),   # Search range for theta (adjustable for other datasets)
  data = subdata            # Dataset for model fitting
)

# Extract the optimal theta value
theta_optimal <- opt_result$minimum
cat("Optimized Theta:", theta_optimal, "\n")  # Print the result

# ---- Step 2.3: Apply Transformations ----
# Transform the response variable using various methods, including the optimized IHS
# - Can be adjusted or expanded for additional transformations
subdata <- subdata %>%
  mutate(
    LogResp = log(RespShifted),                        # Log transformation
    SqrtResp = sqrt(RespShifted),                      # Square root transformation
    InvResp = 1 / RespShifted,                         # Reciprocal transformation
    LogitResp = log(RespShifted / (1 - RespShifted)),  # Logit transformation (ensure range 0 < y < 1)
    IHSTransResp = ihs_transform(RespShifted, theta_optimal)  # Optimized IHS transformation
  )

# ---- Step 3: Visualize Transformed Data ----
histograms <- list(
  ggplot(subdata, aes(x = RespShifted)) +
    geom_histogram(bins = 30, fill = "skyblue", color = "black") +
    labs(title = paste("Shifted Data -", analysis_variable), x = "RespShifted", y = "Count") +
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
    labs(title = paste("IHS Transformation -", analysis_variable), x = "IHSTransResp", y = "Count") +
    theme_minimal()
)

combined_histograms <- wrap_plots(histograms, ncol = 2)

# Save the transformed data histograms
ggsave(
  filename = paste0(analysis_variable, "_Transformed_Data_Histograms.png"),
  plot = combined_histograms,
  width = 14,
  height = 10
)
print(combined_histograms)

# ---- Step 4: Fit Models ----
models <- list(
  # "Log" = glmmTMB(LogResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  # "Sqrt" = glmmTMB(SqrtResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  # "Logit" = glmmTMB(LogitResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  # "IHS" = glmmTMB(IHSTransResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = beta_family(link = "logit"), data = subdata)
  "Log" = glmmTMB(LogResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "Sqrt" = glmmTMB(SqrtResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "Logit" = glmmTMB(LogitResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = gaussian(), data = subdata),
  "IHS" = glmmTMB(IHSTransResp ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor + (1 | MouseID), family = beta_family(link = "logit"), data = subdata)
)

# ---- Step 5: Model Diagnostics ----
for (name in names(models)) {
  model <- models[[name]]
  residuals <- resid(model, type = "pearson")
  fitted_vals <- predict(model, type = "response")
  
  png(paste0(analysis_variable, "_", name, "_Diagnostics.png"), width = 800, height = 600)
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
    title = paste("Model Comparison Based on AIC -", analysis_variable),
    x = "Model",
    y = "AIC Value"
  ) +
  theme_pubr() +
  theme(
    axis.text.x = element_text(size = 12, angle = 45, hjust = 1),  # Rotate x-axis labels for readability
    axis.title = element_text(size = 14),
    plot.title = element_text(size = 16, hjust = 0.5)
  )

# Save and display the plot
ggsave(paste0(analysis_variable, "_Improved_AIC_Comparison.png"), plot = aic_plot, width = 10, height = 7)
print(aic_plot)

# ---- Step 7: Select Best Model and Perform Analysis ----

# Specify the model to analyze (e.g., "Log", "Sqrt", "Logit", "IHS")
selected_model_name <- "IHS"  # Change this to the desired model name

# Retrieve the selected model from the list
selected_model <- models[[selected_model_name]]

# Perform ANOVA-like analysis
anova_results <- car::Anova(selected_model, type = "III")
print(anova_results)

# Save ANOVA results to a CSV file
write.csv(as.data.frame(anova_results), 
          paste0(analysis_variable, "_", selected_model_name, "_Model_ANOVA.csv"))

# Compute Estimated Marginal Means (EMMeans)
emm_results <- emmeans(selected_model, ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor)
print(summary(emm_results))

# Save EMMeans results to a CSV file
write.csv(as.data.frame(emm_results), 
          paste0(analysis_variable, "_", selected_model_name, "_Model_EMMeans.csv"))

# Perform pairwise comparisons
pairwise_contrasts <- contrast(emm_results, method = "pairwise", adjust = "sidak")
print(pairwise_contrasts)

# Save pairwise comparison results to a CSV file
write.csv(as.data.frame(pairwise_contrasts), 
          paste0(analysis_variable, "_", selected_model_name, "_Model_Pairwise_Comparisons.csv"))

# ---- Visualize EMMeans ----
interaction_plot <- plot(emm_results, comparisons = TRUE) +
  labs(
    title = paste("Interaction Effects (", selected_model_name, " Model) - ", analysis_variable, sep = ""), 
    x = "Factors", 
    y = "Estimated Marginal Means"
  ) +
  theme_pubr()

# Save and display the interaction plot
ggsave(
  filename = paste0(analysis_variable, "_", selected_model_name, "_Model_Interaction_Plot.png"),
  plot = interaction_plot,
  width = 10,
  height = 7
)
print(interaction_plot)

