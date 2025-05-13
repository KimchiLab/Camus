#####################################################
# Script: LME Analysis of Velocity (Genotype-focused)
# Author: [Tushya Mehta / Kimchi Lab]
# Description: 
#   1. Loads and preprocesses data for mice with "None" substance.
#   2. Filters to a specific AgeBin.
#   3. Performs a linear mixed-effects model analysis using Genotype.
#   4. Saves publication-ready plot.
#   5. Conducts post-hoc contrasts for Genotype x LightDark x DayFactor.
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
library(MASS)
library(car)

emm_options(pbkrtest.limit = 5000, lmerTest.limit = 5000)
options(contrasts = c("contr.sum", "contr.poly"))

setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")


# (2) DATA IMPORT & PREPROCESSING ===================================

# filename <- "TableLmeForR-None-Genotype-Velocity.txt"
filename <- "TableLmeForR-Genotype-Natalia-Velocity.txt"
cat("Reading data from:", filename, "\n")

alldata <- read.csv(filename)

alldata <- within(alldata, {
  MouseID   <- factor(MouseID)
  Sex       <- factor(Sex, levels = c("F", "M"))
  Genotype  <- factor(Genotype, levels = c("Control", "Ablated"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  AgeBin    <- factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, ordered = TRUE, levels = c("1", "2", "3"))
})

subdata <- alldata %>%
  filter(Substance == "None")

subdata$Resp    <- subdata$Value
subdata$RespLog <- log10(subdata$Resp)  # optional transformation


# (3) EXPLORATORY BOX PLOTS ==========================================

boxplot(Resp ~ LightDark * DayFactor, data = subdata,
        col = c("gray30", "gray70"), notch = TRUE,
        cex.axis = 0.7, main = "Velocity by Light/Dark and Day",
        ylab = "Velocity (au)")

boxplot(Resp ~ Genotype * LightDark, data = subdata,
        col = c("black", "purple", "orange", "red"), notch = TRUE,
        cex.axis = 0.7, main = "Velocity by Genotype and Light/Dark",
        ylab = "Velocity (au)")

boxplot(Resp ~ LightDark, data = subdata,
        col = c("gray30", "gray70"), notch = TRUE,
        cex.axis = 0.7, main = "Velocity by Light/Dark",
        ylab = "Velocity (au)")

boxplot(Resp ~ Genotype * LightDark * DayFactor, data = subdata,
        col = c("black", "purple", "orange", "red"), notch = TRUE,
        cex.axis = 0.7, main = "Velocity by Genotype, Light/Dark, and Day",
        ylab = "Velocity (au)")


# (4) LINEAR MIXED-EFFECTS MODEL =====================================

model <- lmer(
  Resp ~ Genotype + LightDark + DayFactor +
    Genotype:LightDark + Genotype:DayFactor + LightDark:DayFactor +
    (1 | MouseID),
  data = subdata
)

anova_results <- car::Anova(model, type = "III")
cat("\nType III ANOVA Results:\n")
print(anova_results)

write.csv(as.data.frame(anova_results), "Velocity_by_Genotype_LME_ANOVA.csv")


# (5) ESTIMATED MARGINAL MEANS & CONTRASTS ===========================

interaction_pairs <- list(
  Genotype_LightDark = c("Genotype", "LightDark"),
  Genotype_DayFactor = c("Genotype", "DayFactor"),
  LightDark_DayFactor = c("LightDark", "DayFactor")
)

custom_contrasts <- list(
  Genotype_LightDark = list(
    "Control vs Ablated in Dark"  = c(1, -1, 0, 0),
    "Control vs Ablated in Light" = c(0, 0, 1, -1),
    "Control Dark vs Light"       = c(1, 0, -1, 0),
    "Ablated Dark vs Light"       = c(0, 1, 0, -1)
  ),
  
  Genotype_DayFactor = list(
    "Control vs Ablated Day1" = c(-1, 1, 0, 0, 0, 0),
    "Control vs Ablated Day2" = c(0, 0, -1, 1, 0, 0),
    "Control vs Ablated Day3" = c(0, 0, 0, 0, -1, 1)
  ),
  
  LightDark_DayFactor = list(
    "D1 vs L1" = c(1, -1, 0, 0, 0, 0),
    "D2 vs L2" = c(0, 0, 1, -1, 0, 0),
    "D3 vs L3" = c(0, 0, 0, 0, 1, -1)
  )
)

emm_list <- list()
contrast_list <- list()

for (name in names(interaction_pairs)) {
  vars <- interaction_pairs[[name]]
  formula_str <- paste(vars, collapse = " * ")
  
  cat(paste0("\nEstimated Marginal Means for: ", formula_str, "\n"))
  
  emm <- emmeans(model, as.formula(paste("~", formula_str)))
  emm_list[[name]] <- emm
  
  write.csv(as.data.frame(emm), paste0("Velocity_Natalia_EMMeans_", name, ".csv"))
  
  cat(paste0("\nCustom Contrasts (Sidak adjusted) for: ", name, "\n"))
  pwc <- contrast(emm, method = custom_contrasts[[name]], adjust = "sidak")
  contrast_list[[name]] <- pwc
  
  print(pwc)
  write.csv(as.data.frame(pwc), paste0("Velocity_Natalia_CustomContrasts_", name, ".csv"))
}


# (6) INTERACTION PLOT (Genotype across LightDark × Day) ============

emm_df <- as.data.frame(emmeans(model, ~ Genotype | LightDark * DayFactor))

emm_df <- emm_df %>%
  mutate(
    DayLight = paste(LightDark, DayFactor),
    DayLight = factor(DayLight, levels = c(
      "Dark 1", "Light 1", "Dark 2", "Light 2", "Dark 3", "Light 3"
    ))
  )

dodge_width <- position_dodge(width = 0.2)

final_plot <- ggplot(emm_df, aes(x = DayLight, y = emmean, group = Genotype, color = Genotype)) +
  geom_line(size = 1.2, position = dodge_width) +
  geom_point(size = 3, position = dodge_width) +
  geom_errorbar(
    aes(ymin = lower.CL, ymax = upper.CL),
    width = 0, size = 2, alpha = 0.5,
    position = dodge_width
  ) +
  theme_pubr() +
  scale_color_manual(values = c("black", "#BF00FF")) +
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
    title = NULL,
    y     = "Velocity (au)",
    color = "Genotype"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))

print(final_plot)

ggsave(
  filename = "Velocity_Natalia_LMEM_model_InteractionPlot.png",
  plot = final_plot,
  width = 12,
  height = 8,
  dpi = 1200
)

