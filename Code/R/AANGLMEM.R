# CamusGLMM_ZOIB.R — Zero-One Inflated Beta GLMM (Genotype x Substance)
# For bounded proportion outcomes like NestLikelihood, NestletPresentMasked
# that have spikes at 0 and/or 1 — where Gaussian LME residuals look bad.
#
# REQUIREMENTS:
 install.packages(c("glmmTMB", "emmeans", "tidyverse", "DHARMa", "ggplot2", "ggbeeswarm", "ggsignif", "car"))

library(glmmTMB)
library(emmeans)
library(tidyverse)
library(DHARMa)
library(ggbeeswarm)
library(ggsignif)
library(car)

# USER CONFIG
# csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/Analysis/AAN2026/LME_Restrict_Substance=Saline,LPS_E.Coli_LightDark=Dark_Strain=5xFAD_x_C57BL_6J_Age_moEst__9_Age_moEst__18_Dose_mg_kg_=0,0.5_Group_Genotype,SubAbbrev_Time_-1to72hr.csv"
csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/Analysis/AAN 2026/TauF1Old.csv"

FEATURE  <- "NestLikelihood"   # e.g. NestLikelihood, NestletPresentMasked
# HOUR_BIN <- c(0, 12)     # <-- hour window to average over
 HOUR_BIN <- c(48, 60)
BIN_SIZE <- 1                  # rebin resolution in hours before collapsing
FAMILY   <- "zoibeta"          # "zoibeta", "zibeta", or "beta"

group_colors <- c(
  "WT.Sal"         = "#4878CF",
  "WT.LPS"         = "#D65F5F",
  "5xFAD.Sal"      = "#6ACC65",
  "5xFAD.LPS"      = "#B47CC7",
  "TauP301S.LPS"   = "#FFA500",
  "TauP301S.Sal"   = "#FFFF00"
)

# 1. LOAD + FILTER
df_raw <- read.csv(csv_path, stringsAsFactors = FALSE) %>%
  mutate(
    MouseID   = as.factor(MouseID),
    Genotype  = as.factor(Genotype),
    SubAbbrev = as.factor(SubAbbrev),
    Feature   = as.factor(Feature)
  )

cat("Available features:", paste(levels(df_raw$Feature), collapse = ", "), "\n")

df <- df_raw %>%
  filter(
    Feature == FEATURE,
    Time_hr >= HOUR_BIN[1],
    Time_hr <= HOUR_BIN[2],
    !is.na(Value)
  ) %>%
  droplevels()

if (nrow(df) == 0) stop(sprintf("No rows for Feature='%s'. Check name above.", FEATURE))

# 2. REBIN TO BIN_SIZE HOURS, THEN COLLAPSE TO ONE MEAN PER MOUSE x CONDITION
# Same design choice as LMEM

df <- df %>%
  mutate(Hour = floor(Time_hr / BIN_SIZE) * BIN_SIZE) %>%
  group_by(MouseID, Genotype, SubAbbrev, AgeBin, Dose_mg_kg_, Feature, Hour) %>%
  summarise(Value = mean(Value, na.rm = TRUE), .groups = "drop") %>%
  rename(Time_hr = Hour)

# Relevel only if those refs exist
if ("WT" %in% levels(df$Genotype)) {
  df$Genotype <- relevel(df$Genotype, ref = "WT")
}
if ("Sal" %in% levels(df$SubAbbrev)) {
  df$SubAbbrev <- relevel(df$SubAbbrev, ref = "Sal")
}

df$Group <- interaction(df$Genotype, df$SubAbbrev, drop = TRUE)

cat(sprintf(
  "Feature: %s | Hours: [%g, %g] | BIN_SIZE: %g hr | %d bins | %d mice\n",
  FEATURE, HOUR_BIN[1], HOUR_BIN[2], BIN_SIZE, nrow(df), dplyr::n_distinct(df$MouseID)
))

# Collapse time dimension -> one mean per mouse x condition
df_mean <- df %>%
  group_by(MouseID, Genotype, SubAbbrev, Group) %>%
  summarise(Value = mean(Value, na.rm = TRUE), .groups = "drop")

cat(sprintf(
  "df_mean: %d rows (one per mouse x condition) | %d mice\n",
  nrow(df_mean), dplyr::n_distinct(df_mean$MouseID)
))

# Report boundary mass on df_mean, since this is what is modeled
cat(sprintf(
  "df_mean values at 0: %d (%.1f%%) | values at 1: %d (%.1f%%)\n",
  sum(df_mean$Value == 0), 100 * mean(df_mean$Value == 0),
  sum(df_mean$Value == 1), 100 * mean(df_mean$Value == 1)
))

# 3. RAW DISTRIBUTION CHECK ON df_mean
vals <- df_mean$Value
par(mfrow = c(1, 3), mar = c(4, 4, 3, 1))

hist(vals, freq = FALSE, col = "lightsteelblue", border = "white",
     xlab = FEATURE,
     main = sprintf("%s [%g-%g hr]\nDistribution (df_mean)", FEATURE, HOUR_BIN[1], HOUR_BIN[2]))
curve(dnorm(x, mean(vals), sd(vals)), add = TRUE, col = "red", lwd = 2)

qqnorm(vals, pch = 16, col = "steelblue", cex = 0.7,
       main = sprintf("%s\nQ-Q Plot (df_mean)", FEATURE))
qqline(vals, col = "red", lwd = 2)

boxplot(Value ~ Group, data = df_mean, col = "lightsteelblue", las = 2,
        ylab = FEATURE, main = sprintf("%s\nBy Group (df_mean)", FEATURE))

# 4. PREPARE RESPONSE FOR BETA-TYPE MODEL
# Keep original values for plotting
df_mean_plot <- df_mean

# Beta-family models need values strictly inside (0,1), so squeeze boundaries if needed
df_model <- df_mean

if (FAMILY %in% c("beta", "zibeta", "zoibeta")) {
  n <- nrow(df_model)
  df_model$Value <- (df_model$Value * (n - 1) + 0.5) / n
  cat(sprintf("Applied boundary squeeze to df_mean: range now [%.6f, %.6f]\n",
              min(df_model$Value), max(df_model$Value)))
}

# 5. FIT GLMM ON df_mean
cat(sprintf("\n--- Fitting GLMM on df_mean: family = %s ---\n", FAMILY))

fam <- switch(
  FAMILY,
  zoibeta = glmmTMB::beta_family(link = "logit"),
  zibeta  = glmmTMB::beta_family(link = "logit"),
  beta    = glmmTMB::beta_family(link = "logit"),
  stop("Unknown FAMILY. Choose: zoibeta, zibeta, beta")
)

zi_formula <- switch(
  FAMILY,
  zoibeta = ~ Genotype * SubAbbrev,
  zibeta  = ~ Genotype * SubAbbrev,
  beta    = ~ 0
)

m <- glmmTMB(
  Value ~ Genotype * SubAbbrev + (1 | MouseID),
  ziformula = zi_formula,
  family    = fam,
  data      = df_model
)

print(summary(m))

# 6. ANOVA + PAIRWISE
cat("\n--- ANOVA (Wald Chi-square, conditional mean component) ---\n")
print(car::Anova(m, type = 3))

cat("\n--- Pairwise Comparisons (Tukey, conditional mean) ---\n")
emm <- emmeans(m, ~ Genotype * SubAbbrev, component = "cond")
pw  <- as.data.frame(pairs(emm, adjust = "tukey"))
print(pw)

cat("\n--- Group means (response/probability scale) ---\n")
emm_resp <- summary(emm, type = "response")
print(emm_resp)

# 7. DHARMa DIAGNOSTICS
cat("\n--- DHARMa Diagnostics ---\n")
sim_res <- simulateResiduals(m, n = 500, plot = FALSE)

par(mfrow = c(2, 2), mar = c(4, 4, 3, 1))
plotQQunif(sim_res, main = sprintf("%s — DHARMa Q-Q", FEATURE))
plotResiduals(sim_res, main = sprintf("%s — Residuals vs Fitted", FEATURE))
plotResiduals(sim_res, form = df_model$Genotype,
              main = sprintf("%s — Residuals by Genotype", FEATURE))
plotResiduals(sim_res, form = df_model$SubAbbrev,
              main = sprintf("%s — Residuals by Substance", FEATURE))

cat("\nKolmogorov-Smirnov (uniformity):\n")
print(testUniformity(sim_res))
cat("\nDispersion test:\n")
print(testDispersion(sim_res))
cat("\nZero-inflation test:\n")
print(testZeroInflation(sim_res))

# 8. VIOLIN / BEESWARM PLOT ON df_mean
cat("Group levels:", paste(levels(df_mean_plot$Group), collapse = ", "), "\n")

pw_sig <- pw %>% filter(p.value < 0.05)

sig_brackets <- lapply(seq_len(nrow(pw_sig)), function(i) {
  groups <- trimws(strsplit(as.character(pw_sig$contrast[i]), " - ")[[1]])
  stars  <- ifelse(pw_sig$p.value[i] < 0.001, "***",
                   ifelse(pw_sig$p.value[i] < 0.01, "**", "*"))
  list(comparisons = groups, label = stars)
})

p_violin <- ggplot(df_mean_plot, aes(x = Group, y = Value, fill = Group)) +
  geom_violin(trim = TRUE, alpha = 0.6, color = NA, width = 0.8) +
  geom_beeswarm(aes(color = Group), size = 2.5, alpha = 0.8, cex = 2) +
  stat_summary(fun = mean, geom = "crossbar",
               width = 0.4, fatten = 2,
               color = "black", linewidth = 0.8) +
  scale_fill_manual(values = group_colors, drop = FALSE) +
  scale_color_manual(values = group_colors, drop = FALSE) +
  labs(
    title = sprintf("%s | %g–%g hr | mean per mouse", FEATURE, HOUR_BIN[1], HOUR_BIN[2]),
    x = NULL,
    y = FEATURE
  ) +
  theme_classic(base_size = 16) +
  theme(
    plot.title      = element_text(face = "bold", size = 16, hjust = 0.5),
    axis.title.y    = element_text(face = "bold", size = 15),
    axis.text.x     = element_text(face = "bold", size = 13, color = "black"),
    axis.text.y     = element_text(face = "bold", size = 13, color = "black"),
    axis.line       = element_line(linewidth = 1),
    axis.ticks      = element_line(linewidth = 0.8),
    legend.position = "none"
  )

if (length(sig_brackets) > 0) {
  for (i in seq_along(sig_brackets)) {
    p_violin <- p_violin +
      geom_signif(
        comparisons = list(sig_brackets[[i]]$comparisons),
        annotations = sig_brackets[[i]]$label,
        textsize    = 6,
        tip_length  = 0.02,
        color       = "black",
        step_increase = 0.08
      )
  }
}

print(p_violin)

cat("\n====== DONE ======\n")
cat("NOTE: Model was fit on df_mean to match LMEM preprocessing.\n")
cat("NOTE: Violin/beeswarm plot also uses df_mean (one point per mouse x condition).\n")
cat("NOTE: DHARMa residuals should look uniform, not normal.\n")
