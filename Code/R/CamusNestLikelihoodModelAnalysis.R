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
<<<<<<< Updated upstream
analysis_variable <- "NestLikelihood"  # Change as needed  
=======
analysis_variable <- "NestlLikelihood"  # Change as needed  
>>>>>>> Stashed changes

# ---- Load and Preprocess Data ----
filename <- paste0("TableLmeForR-None-Genotype-", analysis_variable, ".txt")
cat("Loading data from:", filename, "\n")
alldata <- read.csv(filename)

# Preprocess data
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  AgeBin <- factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order = TRUE, levels = c("1", "2", "3"))
})

# Filter data for analysis
subdata <- alldata %>%
<<<<<<< Updated upstream
  filter(Substance == "None" & AgeBin == "9-17mo")  #Modify AgeBin for analysis 

age_bin_for_analysis <- "9-17mo"  #Modify here as well for saving purposes 
=======
  filter(Substance == "None" & AgeBin == "0-6mo")  #Modify AgeBin for analysis 

age_bin_for_analysis <- "0-6mo"  #Modify here as well for saving purposes 
>>>>>>> Stashed changes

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
  filename = paste0(analysis_variable, "_Raw_Data_Plot_", age_bin_for_analysis, ".png"),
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
<<<<<<< Updated upstream
    response_ihs ~ Genotype * LightDark * DayFactor + (1 | MouseID),  # Fixed and random effects
=======
    response_ihs ~ Genotype * DayFactor + (1 | MouseID),  # Fixed and random effects
>>>>>>> Stashed changes
    family = beta_family(link = "logit"),  # Beta family for non-integer response
    data = data
  )
  
  # Return the negative log-likelihood of the model (minimizing this improves fit)
  return(-logLik(model))
}

# ---- Step 2.1: Prepare Data for Transformation ----
# Add a small constant to the response variable to ensure positivity
# - Required for transformations like log and IHS
# Step 2.1: Prepare Data for ZOIB Model
N <- nrow(subdata)  # Number of observations
epsilon <- 0.0001   # Small constant to shift values slightly
# Updated the data preparation step with the Smithson & Verkuilen (2006) transformation to handle boundary values

subdata <- subdata %>%
  mutate(
    RespShifted = Value + 0.001,  # Small constant added to avoid log(0)
    Resp = Value,                 # Raw values
    Resp_scaled = (Value * (N - 1) + epsilon) / N  # Rescaled to (0,1)
  )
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
  filename = paste0(analysis_variable, "_Transformed_Data_Histograms_", age_bin_for_analysis, ".png"),
  plot = combined_histograms,
  width = 14,
  height = 10
)
print(combined_histograms)


<<<<<<< Updated upstream
# ---- Step 4: Fit Models ----
models <- list(
  "Log" = glmmTMB(LogResp ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
                  family = gaussian(), 
                  data = subdata),
  
  "Sqrt" = glmmTMB(SqrtResp ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
                   family = gaussian(), 
                   data = subdata),
  
  "Logit" = glmmTMB(LogitResp ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
                    family = gaussian(), 
                    data = subdata),
  
  "IHS" = glmmTMB(IHSTransResp ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
                  family = beta_family(link = "logit"), 
                  data = subdata),
  
  "Logit_LMM" = lmer(LogitResp ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
                     data = subdata),
  
  # Zero-One Inflated Beta Model
  "ZOIB" = glmmTMB(Resp_scaled ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
=======

# ---- Step 4: Fit Models ----
models <- list(
  "Log" = glmmTMB(LogResp ~ Genotype * DayFactor + (1 | MouseID), 
                  family = gaussian(), 
                  data = subdata),
  
  "Sqrt" = glmmTMB(SqrtResp ~ Genotype * DayFactor + (1 | MouseID), 
                   family = gaussian(), 
                   data = subdata),
  
  "Logit" = glmmTMB(LogitResp ~ Genotype * DayFactor + (1 | MouseID), 
                    family = gaussian(), 
                    data = subdata),
  
  "IHS" = glmmTMB(IHSTransResp ~ Genotype * DayFactor + (1 | MouseID), 
                  family = beta_family(link = "logit"), 
                  data = subdata),
  
  "Logit_LMM" = lmer(LogitResp ~ Genotype * DayFactor + (1 | MouseID), 
                     data = subdata),
  
  # Zero-One Inflated Beta Model
  "ZOIB" = glmmTMB(Resp_scaled ~ Genotype * DayFactor + (1 | MouseID), 
>>>>>>> Stashed changes
                   family = beta_family(link = "logit"), 
                   ziformula = ~ 1,  # Model for zero-inflation
                   data = subdata),
  
  # Zero-One Inflated Gaussian Model (ZOIG)
<<<<<<< Updated upstream
  "ZOIG" = glmmTMB(RespShifted ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
=======
  "ZOIG" = glmmTMB(RespShifted ~ Genotype * DayFactor + (1 | MouseID), 
>>>>>>> Stashed changes
                   family = gaussian(), 
                   ziformula = ~ 1,  # Model for zero-inflation
                   data = subdata),
  
  # Zero-One Inflated Gamma Model (ZOIGa)
<<<<<<< Updated upstream
  "ZOIGa" = glmmTMB(RespShifted ~ Genotype * LightDark * DayFactor + (1 | MouseID), 
=======
  "ZOIGa" = glmmTMB(RespShifted ~ Genotype * DayFactor + (1 | MouseID), 
>>>>>>> Stashed changes
                    family = Gamma(link = "log"), 
                    ziformula = ~ 1,  # Model for zero-inflation
                    data = subdata)
)



# ---- Step 5: Model Diagnostics ----
for (name in names(models)) {
  model <- models[[name]]
  residuals <- resid(model, type = "pearson")
  fitted_vals <- predict(model, type = "response")
  
  png(paste0(analysis_variable, "_", name, "_Diagnostics_", age_bin_for_analysis, ".png"), width = 800, height = 600)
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

# Generate random colors equal to the number of models
set.seed(123)  # Set seed for reproducibility
model_colors <- sample(colors(), size = nrow(aic_df))

# Plot with dynamically assigned colors
aic_plot <- ggplot(aic_df, aes(x = reorder(Model, AIC), y = AIC, fill = Model)) +
  geom_bar(stat = "identity") +  # Color is mapped to 'Model'
  geom_text(aes(label = round(AIC, 2)), vjust = -0.5, size = 5) +  # Add AIC value labels
  scale_fill_manual(values = model_colors) +  # Assign random colors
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

# Save and print the plot
ggsave(
  filename = paste0(analysis_variable, "_AIC_Comparison_", age_bin_for_analysis, ".png"), 
  plot = aic_plot, 
  width = 10, 
  height = 7
)

print(aic_plot)


# ---- Step 7: Select Best Model and Perform Analysis ----

# Specify the model to analyze (e.g., "Log", "Sqrt", "Logit", "IHS")
<<<<<<< Updated upstream
selected_model_name <- "IHS"  # Change this to the desired model name
=======
selected_model_name <- "ZOIB"  # Change this to the desired model name
>>>>>>> Stashed changes

# Retrieve the selected model from the list
selected_model <- models[[selected_model_name]]

# Perform ANOVA-like analysis
anova_results <- car::Anova(selected_model, type = "III")
print(anova_results)

# Save ANOVA results to a CSV file
write.csv(
  as.data.frame(anova_results), 
  paste0(analysis_variable, "_", selected_model_name, "_Model_ANOVA_", age_bin_for_analysis, ".csv")
)

# Compute Estimated Marginal Means (EMMeans)
<<<<<<< Updated upstream
emm_results <- emmeans(selected_model, ~ Genotype * LightDark * DayFactor)
=======
emm_results <- emmeans(selected_model, ~ Genotype * DayFactor)
>>>>>>> Stashed changes
print(summary(emm_results))

# Save EMMeans results to a CSV file
write.csv(
  as.data.frame(emm_results), 
  paste0(analysis_variable, "_", selected_model_name, "_Model_EMMeans_", age_bin_for_analysis, ".csv")
)

# Perform pairwise comparisons
pairwise_contrasts <- contrast(emm_results, method = "pairwise", adjust = "sidak")
print(pairwise_contrasts)

# Save pairwise comparison results to a CSV file
write.csv(
  as.data.frame(pairwise_contrasts), 
  paste0(analysis_variable, "_", selected_model_name, "_Model_Pairwise_Comparisons_", age_bin_for_analysis, ".csv")
)

# ---- Visualize EMMeans ----
<<<<<<< Updated upstream
g <- emmip(
  object  = selected_model,
  formula = Genotype ~ LightDark * DayFactor,  # X-axis: LightDark * DayFactor; Lines/Color: Sex
  CIs     = TRUE,                         # Show confidence intervals
  dodge   = 0.15                          # Slight horizontal dodge to separate CIs
)

# 2) Customize the plot with ggplot2
final_plot <- g +
  theme_pubr() +  # Clean, publication-ready theme
  scale_color_manual(values = c("black", "#BF00FF")) +  # Set your own color scheme
  theme(
    strip.text.x    = element_text(size = 28, face = "bold"),  # Increased
    axis.title.x    = element_blank(),
    axis.title.y    = element_text(size = 30, face = "bold"),  # Larger & Bold
    axis.text       = element_text(size = 28, face = "bold"),  # Larger & Bold
    legend.title    = element_text(size = 30, face = "bold"),  # Larger
    legend.text     = element_text(size = 28),  # 1.5x - 2x larger
    panel.grid.major= element_blank(),
    panel.grid.minor= element_blank()
  ) +
  labs(
    title = NULL,
    x     = "Days",                       # Remove default x-axis label
    y     = "Nest Likelihood",    # Change label to match your variable
    color = "Genotype 9-17mo"                       # Legend title
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  
# Adds extra space above/below the plot for clarity

# 3) Print the final plot in your R session
print(final_plot)

# 4) Save the plot to a file with high resolution
ggsave(
  filename = paste0(analysis_variable, age_bin_for_analysis, "_IHS_Model_Interaction_Plot_VelocityStyle.png"),
  plot = final_plot,
  width = 10,  # in inches
  height = 6.5,  # in inches
  dpi = 1200    # high DPI for publication-quality images
)
=======
interaction_plot <- plot(emm_results, comparisons = TRUE) +
  labs(
    title = paste("Interaction Effects (", selected_model_name, " Model) - ", analysis_variable, sep = ""), 
    x = "Factors", 
    y = "Estimated Marginal Means"
  ) +
  theme_pubr()

# Save and display the interaction plot
ggsave(
  filename = paste0(analysis_variable, "_", selected_model_name, "_Model_Interaction_Plot_", age_bin_for_analysis, ".png"),
  plot = interaction_plot,
  width = 10,
  height = 7
)
print(interaction_plot)
>>>>>>> Stashed changes
