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
analysis_variable <- "Drinking"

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

## Perform a Type III ANOVA (suitable for models with interactions and sum-to-zero contrasts)
anova_results <- car::Anova(model_ihs, type = "III")
cat("\nType III ANOVA (IHS Model):\n")
print(anova_results)

## Save the ANOVA table to CSV
anova_csv <- paste0(analysis_variable, "_IHS_Model_ANOVA.csv")
write.csv(as.data.frame(anova_results), anova_csv)


# ---- Define Relevant 2-Way Interactions to Test ---------------------------

## Only include interactions with meaningful or significant contrasts
interaction_pairs <- list(
  Sex_LightDark = c("Sex", "LightDark"),
  LightDark_DayFactor = c("LightDark", "DayFactor")
  # Skipping Sex_DayFactor since it's not significant
)

# ---- Define Custom Contrast Vectors for Each Interaction ------------------

custom_contrasts <- list(
  # Sex × LightDark (FD, FL, MD, ML)
  Sex_LightDark = list(
  "FD vs MD" = c(1, -1, 0, 0),
  "FL vs ML" = c(0, 0, 1, -1),
  "FD vs FL" = c(1, 0, -1, 0),
  "MD vs ML" = c(0, 1, 0, -1)
),
  
  # LightDark × DayFactor (D1, L1, D2, L2, D3, L3)
  LightDark_DayFactor = list(
    "D1 vs L1" = c(1, -1, 0, 0, 0, 0),
    "D2 vs L2" = c(0, 0, 1, -1, 0, 0),
    "D3 vs L3" = c(0, 0, 0, 0, 1, -1),
    "D1 vs D2" = c(1, 0, -1, 0, 0, 0),
    "D1 vs D3" = c(1, 0, 0, 0, -1, 0),
    "D2 vs D3" = c(0, 0, 1, 0, -1, 0),
    "L1 vs L2" = c(0, 1, 0, -1, 0, 0),
    "L1 vs L3" = c(0, 1, 0, 0, 0, -1),
    "L2 vs L3" = c(0, 0, 0, 1, 0, -1)
  )
)

# ---- Initialize Storage for Results ---------------------------------------

emm_list <- list()
contrast_list <- list()

# ---- Loop: Compute EMMs & Selected Pairwise Comparisons -------------------

for (name in names(interaction_pairs)) {
  vars <- interaction_pairs[[name]]
  formula_str <- paste(vars, collapse = " * ")
  
  cat(paste0("\nEstimated Marginal Means for: ", formula_str, "\n"))
  
  # Compute the estimated marginal means
  emm <- emmeans(model_ihs, as.formula(paste("~", formula_str)))
  emm_list[[name]] <- emm  # Store the EMMs
  print(emm)
  
  # Save the EMMs to CSV
  write.csv(
    as.data.frame(emm),
    paste0(analysis_variable, "_EMMeans_", name, ".csv")
  )
  
  # Perform custom contrasts
  cat(paste0("\nCustom Pairwise Contrasts (Sidak adjusted) for: ", name, "\n"))
  pwc <- contrast(emm, method = custom_contrasts[[name]], adjust = "sidak")
  contrast_list[[name]] <- pwc  # Store the contrast
  
  # Print and save results
  print(pwc)
  write.csv(
    as.data.frame(pwc),
    paste0(analysis_variable, "_CustomPairwiseContrasts_", name, ".csv")
  )
}


# ---- 10) VISUALIZE EMMEANS (Sex × LightDark/Day on Flat X-axis) ----------

## 1. Get EMMs from the model for Sex across LightDark × DayFactor combinations
emm_df <- as.data.frame(emmeans(model_ihs, ~ Sex | LightDark * DayFactor))

## 2. Create a composite X-axis label: "Dark 1", "Light 1", etc.
emm_df <- emm_df %>%
  mutate(
    DayLight = paste(LightDark, DayFactor),  # Combine Light/Dark with Day
    DayLight = factor(DayLight, levels = c(
      "Dark 1", "Light 1",
      "Dark 2", "Light 2",
      "Dark 3", "Light 3"
    ))
  )

## 3. Plot with ggplot2 to match the look of your Genotype plot
# Set a common dodge position object
dodge_width <- position_dodge(width = 0.2)

final_plot <- ggplot(emm_df, aes(x = DayLight, y = emmean, group = Sex, color = Sex)) +
  geom_line(size = 1.2, position = dodge_width) +   # Offset lines slightly
  geom_point(size = 3, position = dodge_width) +    # Offset points slightly
  geom_errorbar(
    aes(ymin = asymp.LCL, ymax = asymp.UCL),
    width = 0,         # Vertical bar only (no caps)
    size = 2,          # Thick
    alpha =0.5,         # Solid
    position = dodge_width  # <- Critical!
  ) +
  theme_pubr() +
  scale_color_manual(values = c("red", "blue")) +
  theme(
    axis.title.x     = element_blank(),
    axis.title.y     = element_text(size = 36, face = "bold"),
    axis.text.x      = element_text(size = 28, face = "bold"),
    axis.text.y      = element_text(size = 28, face = "bold"),
    legend.position  = "top",
    legend.title     = element_text(size = 30, face = "bold"),
    legend.text      = element_text(size = 28),
    panel.grid.major = element_blank(),
    panel.grid.minor = element_blank(),
    plot.title       = element_text(size = 36, face = "bold", hjust = 0.5)
  ) +
  labs(
    title = "",
    y     = "Spout Interaction",
    color = "Sex"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))
    

## 4. Show the plot
print(final_plot)

## 5. Save the plot as high-res PNG
ggsave(
  filename = paste0(analysis_variable, "_IHS_Model_InteractionPlot.png"),
  plot = final_plot,
  width = 12,
  height = 8,
  dpi = 1200
)


# # ---- 11) VISUALIZE EMMEANS -----------------------------------------------
# # ---- 11) VISUALIZE EMMEANS (Sex × LightDark on Flat X-axis) ----------
# 
# ## 1. Get EMMs from the model for Sex across LightDark × DayFactor combinations
# emm_df <- as.data.frame(emmeans(model_ihs, ~ Sex | LightDark))
# 
# ## 3. Plot with ggplot2 to match the look of your Genotype plot
# # Set a common dodge position object
# dodge_width <- position_dodge(width = 0.2)
# 
# final_plot <- ggplot(emm_df, aes(x = LightDark, y = emmean, group = Sex, color = Sex)) +
#   geom_line(size = 1.2, position = dodge_width) +   # Offset lines slightly
#   geom_point(size = 3, position = dodge_width) +    # Offset points slightly
#   geom_errorbar(
#     aes(ymin = asymp.LCL, ymax = asymp.UCL),
#     width = 0,         # Vertical bar only (no caps)
#     size = 2,          # Thick
#     alpha =0.5,         # Solid
#     position = dodge_width  # <- Critical!
#   ) +
#   theme_pubr() +
#   scale_color_manual(values = c("red", "blue")) +
#   theme(
#     axis.title.x     = element_blank(),
#     axis.title.y     = element_text(size = 36, face = "bold"),
#     axis.text.x      = element_text(size = 28, face = "bold"),
#     axis.text.y      = element_text(size = 28, face = "bold"),
#     legend.position  = "top",
#     legend.title     = element_text(size = 30, face = "bold"),
#     legend.text      = element_text(size = 28),
#     panel.grid.major = element_blank(),
#     panel.grid.minor = element_blank(),
#     plot.title       = element_text(size = 36, face = "bold", hjust = 0.5)
#   ) +
#   labs(
#     title = "",
#     y     = "Hopper Interaction",
#     color = "Sex"
#   ) +
#   scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))
# 
# 
# ## 4. Show the plot
# print(final_plot)
# 
# ## 5. Save the plot as high-res PNG
# ggsave(
#   filename = paste0(analysis_variable, "_IHS_Model_InteractionPlot_InteractSexLightDark.png"),
#   plot = final_plot,
#   width = 12,
#   height = 8,
#   dpi = 1200
# )
# 
# # ---- 12) VISUALIZE EMMEANS -----------------------------------------------
# # ---- 12) VISUALIZE EMMEANS (LightDark by Day on Flat X-axis) ----------
# 
# ## 1. Get EMMs from the model for Sex across LightDark × DayFactor combinations
# emm_df <- as.data.frame(emmeans(model_ihs, ~ LightDark | DayFactor))
# 
# ## 3. Plot with ggplot2 to match the look of your Genotype plot
# # Set a common dodge position object
# dodge_width <- position_dodge(width = 0.2)
# 
# final_plot <- ggplot(emm_df, aes(x = DayFactor, y = emmean, group = LightDark, color = LightDark)) +
#   geom_line(size = 1.2, position = dodge_width) +   # Offset lines slightly
#   geom_point(size = 3, position = dodge_width) +    # Offset points slightly
#   geom_errorbar(
#     aes(ymin = asymp.LCL, ymax = asymp.UCL),
#     width = 0,         # Vertical bar only (no caps)
#     size = 2,          # Thick
#     alpha =0.5,         # Solid
#     position = dodge_width  # <- Critical!
#   ) +
#   theme_pubr() +
#   scale_color_manual(values = c("red", "blue")) +
#   theme(
#     axis.title.x     = element_blank(),
#     axis.title.y     = element_text(size = 36, face = "bold"),
#     axis.text.x      = element_text(size = 28, face = "bold"),
#     axis.text.y      = element_text(size = 28, face = "bold"),
#     legend.position  = "top",
#     legend.title     = element_text(size = 30, face = "bold"),
#     legend.text      = element_text(size = 28),
#     panel.grid.major = element_blank(),
#     panel.grid.minor = element_blank(),
#     plot.title       = element_text(size = 36, face = "bold", hjust = 0.5)
#   ) +
#   labs(
#     title = "",
#     y     = "Hopper Interaction",
#     color = "Sex"
#   ) +
#   scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))
# 
# 
# ## 4. Show the plot
# print(final_plot)
# 
# ## 5. Save the plot as high-res PNG
# ggsave(
#   filename = paste0(analysis_variable, "_IHS_Model_InteractionPlot_InteractSexLightDark.png"),
#   plot = final_plot,
#   width = 12,
#   height = 8,
#   dpi = 1200
# )

##############################################################################
# END OF SCRIPT
##############################################################################



