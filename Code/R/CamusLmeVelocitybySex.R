#####################################################
# Script: LME Analysis of Velocity 
# Author: [Tushya Mehta /Kimchi Lab]
# Description: 
#   1. Loads and preprocesses data for WT mice with 
#      "None" substance sessions.
#   2. Performs a linear mixed-effects model analysis.
#   3. Creates and saves a publication-quality plot.
#   4. Conducts post-hoc contrasts for Sex x LightDark x DayFactor.(can be edited for genotype)
#####################################################


# (1) ENVIRONMENT SETUP =============================================

## Clear existing plots (if any).
if (!is.null(dev.list())) dev.off()

## Clear the current R environment.
rm(list = ls())

## Load required packages.
library(lme4)        # Fitting linear mixed-effects models
library(lmerTest)    # p-values for lme4 models
library(emmeans)     # Estimated marginal means (least-squares means)
library(ggplot2)     # Plotting
library(ggpubr)      # Publication-friendly plot theme
library(dplyr)       # Data wrangling
library(MASS)        # Misc. support (e.g., for distributions)
library(car)         # For ANOVA 

## (Optional) Set the working directory. Note:
#setwd("path/to/your/directory")

setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

emm_options(pbkrtest.limit = 5000, lmerTest.limit = 5000)

## Set contrasts for type III tests (common for ANOVA tests).
options(contrasts = c("contr.sum", "contr.poly"))



# (2) DATA IMPORT & PREPROCESSING ===================================

## Specify input data file.
filename <- "TableLmeForR-None-WT-Velocity.txt"
cat("Reading data from:", filename, "\n")

## Read CSV data into R.
alldata <- read.csv(filename)

## Convert columns to factors with specific reference levels.
alldata <- within(alldata, {
  MouseID    <- factor(MouseID)
  Sex        <- factor(Sex, levels = c("F", "M"))
  Genotype   <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance  <- factor(Substance, levels = c("None", "Saline"))
  LightDark  <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor  <- factor(Day, ordered = TRUE, levels = c("1", "2", "3"))
})

## Filter to keep only WT mice with "None" substance sessions.
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT")

## Create transformed response variables.
subdata$Resp    <- subdata$Value
subdata$RespLog <- log10(subdata$Resp)  # log10 transformation (optional)



# (3) EXPLORATORY BOX PLOTS ==========================================

## Boxplot: Response by LightDark * Day
boxplot(Resp ~ LightDark * DayFactor,
        data = subdata,
        col = c("gray30", "gray70"),
        notch = TRUE,
        cex.axis = 0.7,
        main = "Velocity by Light/Dark and Day",
        ylab = "Velocity (au)")

## Boxplot: Response by Sex * LightDark
boxplot(Resp ~ Sex * LightDark,
        data = subdata,
        col = c("red3", "blue", "orange", "purple"),
        notch = TRUE,
        cex.axis = 0.7,
        main = "Velocity by Sex and Light/Dark",
        ylab = "Velocity (au)")

## Boxplot: Response by LightDark
boxplot(Resp ~ LightDark,
        data = subdata,
        col = c("gray30", "gray70"),
        notch = TRUE,
        cex.axis = 0.7,
        main = "Velocity by Light/Dark",
        ylab = "Velocity (au)")

## Boxplot: Response by Sex * LightDark * Day
boxplot(Resp ~ Sex * LightDark * DayFactor,
        data = subdata,
        col = c("red2", "blue", "orange", "purple"),
        notch = TRUE,
        cex.axis = 0.7,
        main = "Velocity by Sex, Light/Dark, and Day",
        ylab = "Velocity (au)")



# (4) LINEAR MIXED-EFFECTS MODEL =====================================
### Use second order interactions to stay consistent with other analyses
## Fit LME model using lmer().
models <- list(
  "Velocity_LME" = lmer(
    Resp ~ Sex + LightDark + DayFactor +
      Sex:LightDark + Sex:DayFactor + LightDark:DayFactor +
      (1 | MouseID),
    data = subdata
  )
)

selected_model_name <- "Velocity_LME"
selected_model <- models[[selected_model_name]]

# (5) MODEL DIAGNOSTICS ==============================================

## Residual diagnostics
hist(residuals(selected_model), 
     main = "Histogram of Residuals",
     xlab = "Residuals")
qqnorm(residuals(selected_model))
qqline(residuals(selected_model), col = "red")
plot(fitted(selected_model), residuals(selected_model),
     xlab = "Fitted values",
     ylab = "Residuals",
     main = "Residuals vs. Fitted values")
abline(h = 0, col = "red", lty = 2)



# ---------- Type III ANOVA ----------


anova_results <- car::Anova(selected_model, type = "III")
cat("\nType III ANOVA Results:\n")
print(anova_results)

write.csv(as.data.frame(anova_results),
          paste0(selected_model_name, "_ANOVA.csv"))


# ----  Define Interactions and Custom Contrasts ----

interaction_pairs <- list(
  Sex_LightDark = c("Sex", "LightDark"),
  Sex_DayFactor = c("Sex", "DayFactor"),
  LightDark_DayFactor = c("LightDark", "DayFactor")
)

custom_contrasts <- list(
  
  # Sex x LightDark
  Sex_LightDark = list(
    "Female vs Male in Dark"  = c(1, -1, 0, 0),
    "Female vs Male in Light" = c(0, 0, 1, -1),
    "Female Dark vs Female Light" = c(1, 0, -1, 0),
    "Male Dark vs Male Light"     = c(0, 1, 0, -1)
  ),
  
  # Sex x DayFactor (assumes order: Male Day1, Female Day1, Male Day2, Female Day2, Male Day3, Female Day3)
  Sex_DayFactor = list(
    "Female vs Male Day1" = c(-1, 1, 0, 0, 0, 0),
    "Female vs Male Day2" = c(0, 0, -1, 1, 0, 0),
    "Female vs Male Day3" = c(0, 0, 0, 0, -1, 1)
  ),
  
  # LightDark x DayFactor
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

# ---- STEP 5: EMMs and Custom Contrasts Loop ----

emm_list <- list()
contrast_list <- list()

for (name in names(interaction_pairs)) {
  
  vars <- interaction_pairs[[name]]
  formula_str <- paste(vars, collapse = " * ")
  
  cat(paste0("\nEstimated Marginal Means for: ", formula_str, "\n"))
  
  emm <- emmeans(selected_model, as.formula(paste("~", formula_str)))
  emm_list[[name]] <- emm
  
  write.csv(
    as.data.frame(emm),
    paste0("Velocity by Sex", "_LME_EMMeans_", name, ".csv")
  )
  
  cat(paste0("\nCustom Contrasts (Sidak adjusted) for: ", name, "\n"))
  pwc <- contrast(emm, method = custom_contrasts[[name]], adjust = "sidak")
  contrast_list[[name]] <- pwc
  
  print(pwc)
  
  write.csv(
    as.data.frame(pwc),
    paste0("Velocity by Sex", "_LME_CustomPairwiseContrasts_", name, ".csv")
  )
}


# ------

## 1. Get EMMs from the model for Sex across LightDark × DayFactor combinations
emm_df <- as.data.frame(emmeans(selected_model, ~ Sex | LightDark * DayFactor))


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
# Set a common dodge position object
dodge_width <- position_dodge(width = 0.2)

final_plot <- ggplot(emm_df, aes(x = DayLight, y = emmean, group = Sex, color = Sex)) +
  geom_line(size = 1.2, position = dodge_width) +   # Offset lines slightly
  geom_point(size = 3, position = dodge_width) +    # Offset points slightly
  geom_errorbar(
    aes(ymin = lower.CL, ymax = upper.CL),
    width = 0,         # Vertical bar only (no caps)
    size = 2,          # Thick
    alpha = 0.5,       
    position = dodge_width
  ) +
  theme_pubr() +
  scale_color_manual(values = c("red", "blue")) +  # Match the color scheme used in Genotype plot
  theme(
    strip.text.x     = element_text(size = 28, face = "bold"),  # Facet strips (if any)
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
    title = NULL,
    x     = "Days",
    y     = "Velocity (au)",
    color = "Sex"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))


## 4. Show the plot
print(final_plot)

## 5. Save the plot as high-res PNG
ggsave(
  filename = paste0("Velocity by Sex", "_LMEM_model_InteractionPlot.png"),
  plot = final_plot,
  width = 12,
  height = 8,
  dpi = 1200
)


# # ---- 11) VISUALIZE EMMEANS -----------------------------------------------
# # ---- 11) VISUALIZE EMMEANS (Sex × LightDark on Flat X-axis) ----------
# 
## 1. Get EMMs from the model for Sex across LightDark × DayFactor combinations
emm_df <- as.data.frame(emmeans(selected_model, ~ Sex | LightDark))

## 3. Plot with ggplot2 to match the look of your Genotype plot
# Set a common dodge position object
dodge_width <- position_dodge(width = 0.2)

final_plot <- ggplot(emm_df, aes(x = LightDark, y = emmean, group = Sex, color = Sex)) +
  geom_line(size = 1.2, position = dodge_width) +   # Offset lines slightly
  geom_point(size = 3, position = dodge_width) +    # Offset points slightly
  geom_errorbar(
    aes(ymin = lower.CL, ymax = upper.CL),
    width = 0,         # Vertical bar only (no caps)
    size = 2,          # Thick
    alpha =0.5,         # Solid
    position = dodge_width  # <- Critical!
  ) +
  theme_pubr() +
  scale_color_manual(values = c("red", "blue")) +
  theme(
    axis.title.x     = element_blank(),
    axis.title.y     = element_text(size = 40, face = "bold"),
    axis.text.x      = element_text(size = 32, face = "bold"),
    axis.text.y      = element_text(size = 32, face = "bold"),
    legend.position  = "top",
    legend.title     = element_text(size = 32, face = "bold"),
    legend.text      = element_text(size = 32),
    panel.grid.major = element_blank(),
    panel.grid.minor = element_blank(),
    plot.title       = element_text(size = 36, face = "bold", hjust = 0.5)
  ) +
  labs(
    title = "",
    y     = " Velocity (au)",
    color = "Sex"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))


## 4. Show the plot
print(final_plot)

## 5. Save the plot as high-res PNG
ggsave(
  filename = paste0( "Velocity_InteractionPlot_InteractSexLightDark.png"),
  plot = final_plot,
  width = 14,
  height = 14,
  dpi = 1200
)


