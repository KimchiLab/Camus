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

## (Optional) Set the working directory. Note:
#setwd("path/to/your/directory")

setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")


## Set contrasts for type III tests (common for ANOVA tests).
options(contrasts = c("contr.sum", "contr.poly"))



# (2) DATA IMPORT & PREPROCESSING ===================================

## Specify input data file.
# filename <- "TableLmeForR-None-WT-Velocity.txt"
filename <- "TableLmeForR-None-Genotype-Velocity.txt" # For 5xFAD vs WT 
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
model <- lmer(
  Resp ~ Sex + LightDark + DayFactor + 
    Sex:LightDark + Sex:DayFactor + LightDark:DayFactor + 
    (1 | MouseID),
  data = subdata
)

## Perform type III ANOVA on fitted model.
anova_result <- anova(model)
cat("Type III ANOVA:\n")
print(anova_result)




# (5) MODEL DIAGNOSTICS ==============================================

## Residual diagnostics
hist(residuals(model), 
     main = "Histogram of Residuals",
     xlab = "Residuals")
qqnorm(residuals(model))
qqline(residuals(model), col = "red")
plot(fitted(model), residuals(model),
     xlab = "Fitted values",
     ylab = "Residuals",
     main = "Residuals vs. Fitted values")
abline(h = 0, col = "red", lty = 2)



# (6) ESTIMATED MARGINAL MEANS & PLOTTING =============================

## Compute emmeans for interaction effects.
emm_specs <- emmeans(model, 
                     specs = ~ Sex + LightDark + DayFactor + Sex:LightDark:DayFactor, 
                     type = "response",
                     pbkrtest.limit = 30000)

## Interaction plot with emmip()
#  NOTE: By default, emmip() can plot the partial interaction 
#        you specify. Below, we specify an interaction of 
#        Sex ~ LightDark * DayFactor.
g <- emmip(
  object = model,
  formula = Sex ~ LightDark * DayFactor,
  CIs = TRUE,
  dodge = 0.15,
  size = 20, 
  pbkrtest.limit = 30000
)

## Customize the plot in ggplot2.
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
    y     = "Velocity",    # Change label to match your variable
    color = "Sex"                       # Legend title
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

## Display the plot on-screen.
print(final_plot)

## Save the plot (JPEG, 600 DPI).
#  NOTE: Adjust paths/filenames as needed for your system.
file_name <- paste0("None_WT_Sex_Velocity_", Sys.Date(), ".jpeg")
# output_path <- file.path(
#   "path", "to", "your", "output_directory",  # <-- Modify accordingly
#   file_name
# )
output_path <- file.path(
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Final Camus Paper Analysis",
  file_name
)

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,
  height = 8,
  dpi = 1200
)



# (7) POST-HOC CONTRASTS =============================================

## Generate emmeans for 3-way interaction.
emm_specs <- emmeans(model, 
                     specs = ~ Sex * LightDark * DayFactor, 
                     type = "response", 
                     pbkrtest.limit = 30000)

# Build custom contrast vectors for each group combination.
# Be sure these match the order of factor levels in your data.
# Current factor orders: Sex(F, M), LightDark(Dark, Light), DayFactor(1, 2, 3).

FD1 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # F Dark Day 1
MD1 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # M Dark Day 1
FL1 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # F Light Day 1
ML1 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)  # M Light Day 1
FD2 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)  # F Dark Day 2
MD2 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)  # M Dark Day 2
FL2 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)  # F Light Day 2
ML2 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)  # M Light Day 2
FD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)  # F Dark Day 3
MD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)  # M Dark Day 3
FL3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)  # F Light Day 3
ML3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)  # M Light Day 3

## Example post-hoc contrasts: comparing F vs M within each LightDark:DayFactor.
post_hoc_c <- contrast(emm_specs,
                       method = list(
                         "FD1 - MD1" = FD1 - MD1,
                         "FL1 - ML1" = FL1 - ML1,
                         "FD2 - MD2" = FD2 - MD2,
                         "FL2 - ML2" = FL2 - ML2,
                         "FD3 - MD3" = FD3 - MD3,
                         "FL3 - ML3" = FL3 - ML3
                       ),
                       adjust = "sidak")

## Print contrast results
cat("\nPost-hoc contrasts (Sidak adjusted):\n")
print(post_hoc_c)




