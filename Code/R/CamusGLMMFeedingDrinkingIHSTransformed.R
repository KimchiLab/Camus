##############################################################################
# SCRIPT: IHS Transformation & GLMM Analysis
# AUTHOR: [Tushya Mehta /Kimchi Lab]
# DESCRIPTION:
#   1) Reads in data (for WT mice, "None" substance).
#   2) Optimizes and applies the IHS transformation.
#   3) Fits a GLMM (using glmmTMB) with the transformed response.
#   4) Generates diagnostic plots, ANOVA results, post-hoc tests, and EMMeans.
#   5) Saves key outputs (plots, CSV summaries) for easy sharing and review.
#
# NOTE: 
# - Change `analysis_variable` to switch which behavior (e.g., "Drinking") 
#   you want to analyze. Or use alternate file naming system
# - Adjust file paths to match your local or network drives.
# - If you prefer not to hard-code paths, consider using an R project 
#   with relative paths instead of `setwd()`.
##############################################################################


# ---- 1) ENVIRONMENT SETUP -------------------------------------------------

## (Optional) Set the working directory.
## Adjust this path or remove if using an RStudio Project.
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

## Clear the workspace (optional).
rm(list = ls())

## Load Required Libraries
library(lme4)        # Mixed-effects modeling framework
library(lmerTest)    # P-values for lme4 models
library(emmeans)     # Estimated marginal means and post-hoc analysis
library(ggplot2)     # Visualization
library(ggpubr)      # Publication-ready theme for ggplot
library(dplyr)       # Data manipulation
library(glmmTMB)     # Generalized linear mixed models
library(car)         # Type III ANOVA (car::Anova)
library(patchwork)   # Combine multiple plots into one figure (optional)

## Configure R for type III tests
options(contrasts = c("contr.sum", "contr.poly"))


# ---- 2) USER SETTINGS -----------------------------------------------------

## Specify which variable you want to analyze.
## Change "Drinking" to something else as needed (e.g., "Feeding").
analysis_variable <- "Feeding"

## This small constant is added to avoid log(0) issues
## and ensure positivity for the IHS transform.
small_constant <- 0.001

## Adjust the range of possible theta values for optimization if needed.
theta_search_range <- c(0.01, 10)


# ---- 3) LOAD & PREPROCESS DATA -------------------------------------------

## Build the CSV filename based on `analysis_variable`.
filename <- paste0("TableLmeForR-None-WT-", analysis_variable, ".txt")
cat("Loading data from:", filename, "\n")

## Read data
alldata <- read.csv(filename)

## Convert columns to factors with specified reference levels
alldata <- within(alldata, {
  MouseID    <- factor(MouseID)
  Sex        <- factor(Sex, levels = c("F", "M"))
  Genotype   <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance  <- factor(Substance, levels = c("None", "Saline"))
  LightDark  <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor  <- factor(Day, ordered = TRUE, levels = c("1", "2", "3"))
})

## Filter data for WT mice with "None" substance.
subdata <- alldata %>%
  filter(Substance == "None", Genotype == "WT")

## Create a shifted response to avoid zero values.
## This is necessary for transformations like log or IHS.
subdata <- subdata %>%
  mutate(RespShifted = Value + small_constant)


# ---- 4) QUICK VISUAL CHECK OF RAW DATA ------------------------------------

raw_plot <- ggplot(subdata, aes(x = LightDark, y = Value, color = Sex)) +
  geom_boxplot() +
  facet_wrap(~ DayFactor) +
  labs(
    title = paste("Raw", analysis_variable, "Data"),
    x = "Day",
    y = paste(analysis_variable, "Value")
  ) +
  theme_pubr()

## Save the raw data plot (adjust path/name if desired)
ggsave(
  filename = paste0(analysis_variable, "_Raw_Data_Plot.png"),
  plot = raw_plot,
  width = 10,
  height = 7
)

## Print the plot in the R session
print(raw_plot)


# ---- 5) DEFINE & OPTIMIZE IHS TRANSFORMATION ------------------------------

## IHS transformation function:
## y: values to transform, theta: scaling parameter (must be > 0)
ihs_transform <- function(y, theta) {
  if (theta <= 0) stop("Theta must be > 0.")
  log(theta * y + sqrt((theta^2 * y^2) + 1)) / theta
}

## Function to optimize theta by minimizing negative log-likelihood
## using a Beta family GLMM via glmmTMB.
optimize_theta <- function(theta, data) {
  # Apply IHS transform
  y_ihs <- ihs_transform(data$RespShifted, theta)
  
  # Fit a Beta GLMM (if your data are in [0,1]; else adjust the family)
  # TIP: If your data are not proportions, consider a different family (e.g. gaussian())
  model <- glmmTMB(
    y_ihs ~ Sex * LightDark * DayFactor + (1 | MouseID),
    family = beta_family(link = "logit"),  # Adjust if data aren't in 0-1
    data = data
  )
  
  # Return negative log-likelihood (we want to minimize it)
  -logLik(model)
}

## Use `optimize()` to find best theta within a given interval
opt_result <- optimize(
  f       = optimize_theta,
  interval= theta_search_range,
  data    = subdata
)

theta_optimal <- opt_result$minimum
cat("\nOptimized Theta for IHS:", theta_optimal, "\n")


# ---- 6) APPLY IHS TRANSFORMATION & VISUALIZE ------------------------------

## Add a column for the IHS-transformed response using the optimal theta
subdata <- subdata %>%
  mutate(IHSTransResp = ihs_transform(RespShifted, theta_optimal))

## Visualize the distribution of the IHS-transformed response
ihs_hist <- ggplot(subdata, aes(x = IHSTransResp)) +
  geom_histogram(bins = 30, fill = "steelblue", color = "black") +
  labs(
    title = paste("Histogram of IHS-Transformed", analysis_variable),
    x     = "IHSTransResp",
    y     = "Count"
  ) +
  theme_minimal()

## Save & print histogram
ggsave(
  filename = paste0(analysis_variable, "_IHS_Transformed_Histogram.png"),
  plot = ihs_hist,
  width = 7,
  height = 5
)
print(ihs_hist)


# ---- 7) FIT GLMM WITH IHS-TRANSFORMED RESPONSE ---------------------------

## Example: Beta regression for a variable theoretically in [0,1].
## If your data are not restricted to [0,1], choose an appropriate family/link.
model_ihs <- glmmTMB(
  IHSTransResp ~ Sex + LightDark + DayFactor + Sex:LightDark + Sex:DayFactor + DayFactor:LightDark + (1 | MouseID),
  family = beta_family(link = "logit"),
  data = subdata
)


# ---- 8) MODEL DIAGNOSTICS -----------------------------------------------

## Compute residuals and fitted values
residuals_ihs   <- resid(model_ihs, type = "pearson")
fitted_vals_ihs <- predict(model_ihs, type = "response")

## Create diagnostic plots
diag_file <- paste0(analysis_variable, "_IHS_Model_Diagnostics.png")
png(diag_file, width = 800, height = 600)
par(mfrow = c(1, 3))

# Histogram of residuals
hist(residuals_ihs,
     main = "Residuals Histogram (IHS Model)",
     xlab = "Pearson Residuals")

# QQ plot of residuals
qqnorm(residuals_ihs, main = "QQ Plot (IHS Model)")
qqline(residuals_ihs, col = "red")

# Residuals vs Fitted
plot(fitted_vals_ihs, residuals_ihs,
     main = "Residuals vs Fitted (IHS Model)",
     xlab = "Fitted Values",
     ylab = "Pearson Residuals")
abline(h = 0, col = "red")

dev.off()

cat("Diagnostic plots saved to:", diag_file, "\n")


# ---- 9) ANOVA, EMMEANS, AND PAIRWISE COMPARISONS -------------------------

## Type III ANOVA table
anova_results <- car::Anova(model_ihs, type = "III")
cat("\nType III ANOVA (IHS Model):\n")
print(anova_results)

## Save ANOVA results as CSV
anova_csv <- paste0(analysis_variable, "_IHS_Model_ANOVA.csv")
write.csv(as.data.frame(anova_results), anova_csv)

## Compute estimated marginal means (EMMs)
emm_results <- emmeans(model_ihs, ~ Sex * LightDark * DayFactor)
cat("\nEMMeans Summary:\n")
print(summary(emm_results))

## Save EMMs as CSV
emm_csv <- paste0(analysis_variable, "_IHS_Model_EMMeans.csv")
write.csv(as.data.frame(emm_results), emm_csv)

## Pairwise contrasts with Sidak adjustment
pairwise_contrasts <- contrast(emm_results, method = "pairwise", adjust = "sidak")
cat("\nPairwise Contrasts (Sidak adjusted):\n")
print(pairwise_contrasts)


## Save pairwise contrasts
pairwise_csv <- paste0(analysis_variable, "_IHS_Model_Pairwise_Comparisons.csv")
write.csv(as.data.frame(pairwise_contrasts), pairwise_csv)


# ---- 10) VISUALIZE EMMEANS -----------------------------------------------

## Create an interaction plot of the EMMs
# 1) Create an emmip object, specifying how you want to group variables
g <- emmip(
  object  = model_ihs,
  formula = Sex ~ LightDark * DayFactor,  # X-axis: LightDark * DayFactor; Lines/Color: Sex
  CIs     = TRUE,                         # Show confidence intervals
  dodge   = 0.15                          # Slight horizontal dodge to separate CIs
)

# 2) Customize the plot with ggplot2
final_plot <- g +
  theme_pubr() +  # Clean, publication-ready theme
  scale_color_manual(values = c("red", "blue")) +  # Set your own color scheme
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
    y     = "Interaction with Spout",    # Change label to match your variable
    color = "Sex"                       # Legend title
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  
# Adds extra space above/below the plot for clarity

# 3) Print the final plot in your R session
print(final_plot)

# 4) Save the plot to a file with high resolution
ggsave(
  filename = paste0(analysis_variable, "_IHS_Model_Interaction_Plot_VelocityStyle.png"),
  plot = final_plot,
  width = 12,  # in inches
  height = 8,  # in inches
  dpi = 1200    # high DPI for publication-quality images
)

##############################################################################
# END OF SCRIPT
##############################################################################



