#####################################################
# Script: LME Analysis of Velocity by Genotype
# Author: Tushya Mehta / Kimchi Lab
# Description:
#   1. Loads and preprocesses data for WT and 5xFAD mice.
#   2. Filters by AgeBin (preserved).
#   3. Performs linear mixed-effects model analysis.
#   4. Outputs ANOVA and post-hoc contrasts for Genotype x LightDark x DayFactor.
#   5. Creates publication-quality plots.
#####################################################

# (1) ENVIRONMENT SETUP =============================================
if (!is.null(dev.list())) dev.off()
rm(list = ls())

library(lme4)
library(lmerTest)
library(emmeans)
library(ggplot2)
library(ggpubr)
library(dplyr)
library(car)

setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")
options(contrasts = c("contr.sum", "contr.poly"))
emm_options(pbkrtest.limit = 5000, lmerTest.limit = 5000)


# (2) DATA IMPORT & PREPROCESSING ===================================
filename <- "TableLmeForR-None-Genotype-Velocity.txt"
cat("Reading data from:", filename, "\n")
alldata <- read.csv(filename)

alldata <- within(alldata, {
  MouseID   <- factor(MouseID)
  Sex       <- factor(Sex, levels = c("F", "M"))
  Genotype  <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  AgeBin    <- factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, ordered = TRUE, levels = c("1", "2", "3"))
})

age_bin_for_analysis <- "0-6mo"
subdata <- alldata %>%
  filter(Substance == "None" & AgeBin == age_bin_for_analysis)

subdata$Resp    <- subdata$Value
subdata$RespLog <- log10(subdata$Resp)


# (4) LINEAR MIXED-EFFECTS MODEL =====================================
models <- list(
  "Velocity_LME" = lmer(
    Resp ~ Genotype + LightDark + DayFactor +
      Genotype:LightDark + Genotype:DayFactor + LightDark:DayFactor +
      (1 | MouseID),
    data = subdata
  )
)

selected_model_name <- "Velocity_LME"
selected_model <- models[[selected_model_name]]

# (5) MODEL DIAGNOSTICS ==============================================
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

anova_results <- car::Anova(selected_model, type = "III")
cat("\nType III ANOVA Results:\n")
print(anova_results)
write.csv(as.data.frame(anova_results),
          paste0(selected_model_name, "_ANOVA.csv"))

interaction_pairs <- list(
  Genotype_LightDark = c("Genotype", "LightDark"),
  Genotype_DayFactor = c("Genotype", "DayFactor"),
  LightDark_DayFactor = c("LightDark", "DayFactor")
)

custom_contrasts <- list(
  Genotype_LightDark = list(
    "WT vs 5xFAD in Dark"  = c(1, -1, 0, 0),
    "WT vs 5xFAD in Light" = c(0, 0, 1, -1),
    "WT Dark vs WT Light"  = c(1, 0, -1, 0),
    "5xFAD Dark vs Light"  = c(0, 1, 0, -1)
  ),
  Genotype_DayFactor = list(
    "WT vs 5xFAD Day1" = c(-1, 1, 0, 0, 0, 0),
    "WT vs 5xFAD Day2" = c(0, 0, -1, 1, 0, 0),
    "WT vs 5xFAD Day3" = c(0, 0, 0, 0, -1, 1)
  ),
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

emm_list <- list()
contrast_list <- list()

for (name in names(interaction_pairs)) {
  vars <- interaction_pairs[[name]]
  formula_str <- paste(vars, collapse = " * ")
  cat(paste0("\nEstimated Marginal Means for: ", formula_str, "\n"))
  emm <- emmeans(selected_model, as.formula(paste("~", formula_str)))
  emm_list[[name]] <- emm
  write.csv(as.data.frame(emm),
            paste0("Velocity by Genotype", "_LME_EMMeans_", name, ".csv"))
  cat(paste0("\nCustom Contrasts (Sidak adjusted) for: ", name, "\n"))
  pwc <- contrast(emm, method = custom_contrasts[[name]], adjust = "sidak")
  contrast_list[[name]] <- pwc
  print(pwc)
  write.csv(as.data.frame(pwc),
            paste0("Velocity by Genotype", "_LME_CustomPairwiseContrasts_", name, ".csv"))
}

emm_df <- as.data.frame(emmeans(selected_model, ~ Genotype | LightDark * DayFactor))

emm_df <- emm_df %>%
  mutate(DayLight = factor(paste(LightDark, DayFactor),
                           levels = c("Dark 1", "Light 1", "Dark 2", "Light 2", "Dark 3", "Light 3")))

dodge_width <- position_dodge(width = 0.2)

final_plot <- ggplot(emm_df, aes(x = DayLight, y = emmean, group = Genotype, color = Genotype)) +
  geom_line(size = 1.2, position = dodge_width) +
  geom_point(size = 3, position = dodge_width) +
  geom_errorbar(aes(ymin = lower.CL, ymax = upper.CL),
                width = 0, size = 2, alpha = 0.5,
                position = dodge_width) +
  theme_pubr() +
  scale_color_manual(values = c("gray20", "#7F3FBF")) +
  theme(
    strip.text.x     = element_text(size = 28, face = "bold"),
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
    color = "Genotype"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))

print(final_plot)

ggsave(
  filename = paste0("Velocity by Genotype", "_LMEM_model_InteractionPlot.png"),
  plot = final_plot,
  width = 12,
  height = 8,
  dpi = 1200
)

emm_df <- as.data.frame(emmeans(selected_model, ~ Genotype | LightDark))

final_plot <- ggplot(emm_df, aes(x = LightDark, y = emmean, group = Genotype, color = Genotype)) +
  geom_line(size = 1.2, position = dodge_width) +
  geom_errorbar(  # Draw error bars first (background)
    aes(ymin = lower.CL, ymax = upper.CL),
    width = 0,
    size = 1.5,
    alpha = 1,
    position = dodge_width
  ) +
  geom_point(size = 3, position = dodge_width, stroke = 0) +  # No border, avoids bold look
  theme_pubr() +
  scale_color_manual(values = c("gray20", "#B26CE5")) +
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
    y     = "Velocity (au)",
    color = "Genotype"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))

print(final_plot)


ggsave(
  filename = paste0("Velocity_InteractionPlot_", age_bin_for_analysis, "_InteractGenotypeLightDark.png"),
  plot = final_plot,
  width = 10,
  height = 10,
  dpi = 600
)

