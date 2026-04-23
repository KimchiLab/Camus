# =============================================================================
# CamusLME_AgeBin.R — Linear Mixed Effects Model (AgeBin x Substance)
# =============================================================================
# REQUIREMENTS: install.packages(c("lme4", "lmerTest", "tidyverse", "emmeans", "ggbeeswarm", "ggsignif"))

library(lme4)
library(lmerTest)
library(emmeans)
library(tidyverse)
library(ggbeeswarm)
library(ggsignif)

# =============================================================================
# USER CONFIG
# =============================================================================

csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/Analysis/AAN 2026/AgedWT.csv"

# FEATURE  <- "Velocity"
 FEATURE <- "NestLikelihood" # <-- feature to analyze
# HOUR_BIN <- c(0, 12)     
# HOUR_BIN <- c(12, 24) # <-- hour window to average over
# HOUR_BIN <- c(48, 60)
 HOUR_BIN <- c(60, 72)
BIN_SIZE <- 1            # <-- rebin resolution in hours before collapsing

# Colors: one per group — run levels(df_mean$Group) to confirm exact strings
group_colors <- c(
  " 2- 8mo.Sal"  = "grey60",
  " 2- 8mo.LPS"  = "#D65F5F",
  "18-26mo.Sal"  = "#4878CF",
  "18-26mo.LPS"  = "#B47CC7"
)

# =============================================================================
# 1. LOAD + FILTER TO FEATURE & HOUR WINDOW
# =============================================================================

df_raw <- read.csv(csv_path, stringsAsFactors = FALSE) %>%
  mutate(
    MouseID   = as.factor(MouseID),
    AgeBin    = as.factor(AgeBin),
    SubAbbrev = as.factor(SubAbbrev),
    Feature   = as.factor(Feature)
  )

cat("Available features:", paste(levels(df_raw$Feature), collapse = ", "), "\n")
cat("Available AgeBins:",  paste(levels(df_raw$AgeBin),  collapse = ", "), "\n")

df <- df_raw %>%
  filter(Feature == FEATURE,
         Time_hr >= HOUR_BIN[1],
         Time_hr <= HOUR_BIN[2],
         !is.na(Value)) %>%
  droplevels()

if (nrow(df) == 0) stop(sprintf("No rows for Feature='%s'. Check name above.", FEATURE))

# =============================================================================
# 2. REBIN to BIN_SIZE hours, then COLLAPSE to one mean per mouse x condition
# =============================================================================

df <- df %>%
  mutate(Hour = floor(Time_hr / BIN_SIZE) * BIN_SIZE) %>%
  group_by(MouseID, AgeBin, SubAbbrev, Dose_mg_kg_, Feature, Hour) %>%
  summarise(Value = mean(Value, na.rm = TRUE), .groups = "drop") %>%
  rename(Time_hr = Hour)

df$AgeBin    <- relevel(df$AgeBin,    ref = " 2- 8mo")   # leading space + space before 8
df$SubAbbrev <- relevel(df$SubAbbrev, ref = "Sal")
df$Group     <- interaction(df$AgeBin, df$SubAbbrev)

cat(sprintf("Feature: %s  |  Hours: [%g, %g]  |  BIN_SIZE: %g hr  |  %d bins  |  %d mice\n",
            FEATURE, HOUR_BIN[1], HOUR_BIN[2], BIN_SIZE, nrow(df), n_distinct(df$MouseID)))

df_mean <- df %>%
  group_by(MouseID, AgeBin, SubAbbrev, Group) %>%
  summarise(Value = mean(Value, na.rm = TRUE), .groups = "drop")

cat(sprintf("df_mean: %d rows (one per mouse x condition)  |  %d mice\n",
            nrow(df_mean), n_distinct(df_mean$MouseID)))

# =============================================================================
# 3. RAW DISTRIBUTION CHECK
# =============================================================================

vals <- df_mean$Value
par(mfrow = c(1, 3), mar = c(4, 4, 3, 1))

hist(vals, freq = FALSE, col = "lightsteelblue", border = "white",
     xlab = FEATURE,
     main = sprintf("%s [%g-%g hr]\nDistribution", FEATURE, HOUR_BIN[1], HOUR_BIN[2]))
curve(dnorm(x, mean(vals), sd(vals)), add = TRUE, col = "red", lwd = 2)

qqnorm(vals, pch = 16, col = "steelblue", cex = 0.5,
       main = sprintf("%s\nQ-Q Plot", FEATURE))
qqline(vals, col = "red", lwd = 2)

boxplot(Value ~ Group, data = df_mean, col = "lightsteelblue", las = 2,
        ylab = FEATURE, main = sprintf("%s\nBy Group", FEATURE))

sw <- shapiro.test(sample(vals, min(5000, length(vals))))
cat(sprintf("Shapiro-Wilk: W=%.4f, p=%.4f  %s\n", sw$statistic, sw$p.value,
            ifelse(sw$p.value < 0.05, "-> NON-NORMAL", "-> Normal OK")))

# =============================================================================
# 4. FIT LME
# =============================================================================

cat(sprintf("\n--- LME: %s ~ AgeBin * SubAbbrev + (1|MouseID) ---\n", FEATURE))
m <- lmer(Value ~ AgeBin * SubAbbrev + (1 | MouseID), data = df_mean, REML = FALSE)
print(summary(m))

# =============================================================================
# 5. ANOVA + PAIRWISE
# =============================================================================

cat("\n--- ANOVA (Type III, Satterthwaite) ---\n")
print(anova(m, type = 3))

cat("\n--- Pairwise Comparisons (Tukey) ---\n")
print(pairs(emmeans(m, ~ AgeBin * SubAbbrev), adjust = "tukey"))

# =============================================================================
# 6. DIAGNOSTICS
# =============================================================================

par(mfrow = c(2, 2), mar = c(4, 4, 3, 1))
r   <- residuals(m)
fit <- fitted(m)

plot(r, pch = 16, col = "steelblue", cex = 0.6,
     xlab = "Observation", ylab = "Residuals",
     main = sprintf("%s — Residuals", FEATURE))
abline(h = 0, col = "red", lty = 2)

hist(r, freq = FALSE, col = "lightsteelblue", border = "white",
     xlab = "Residuals", main = sprintf("%s — Residual Histogram", FEATURE))
curve(dnorm(x, mean(r), sd(r)), add = TRUE, col = "red", lwd = 2)

qqnorm(r, pch = 16, col = "steelblue", cex = 0.6,
       main = sprintf("%s — Residual Q-Q", FEATURE))
qqline(r, col = "red", lwd = 2)

plot(fit, r, pch = 16, col = "steelblue", cex = 0.6,
     xlab = "Fitted Values", ylab = "Residuals",
     main = sprintf("%s — Fitted vs Residuals", FEATURE))
abline(h = 0, col = "red", lty = 2)

# =============================================================================
# 7. POSTER VIOLIN PLOT
# =============================================================================

cat("Group levels:", paste(levels(df_mean$Group), collapse = ", "), "\n")

pw     <- as.data.frame(pairs(emmeans(m, ~ AgeBin * SubAbbrev), adjust = "tukey"))
pw_sig <- pw[pw$p.value < 0.05, ]

sig_brackets <- lapply(seq_len(nrow(pw_sig)), function(i) {
  groups <- trimws(strsplit(as.character(pw_sig$contrast[i]), " - ")[[1]])
  stars  <- ifelse(pw_sig$p.value[i] < 0.001, "***",
                   ifelse(pw_sig$p.value[i] < 0.01,  "**", "*"))
  list(comparisons = groups, label = stars)
})

p_violin <- ggplot(df_mean, aes(x = Group, y = Value, fill = Group)) +
  
  geom_violin(trim = TRUE, alpha = 0.6, color = NA, width = 0.8) +
  
  geom_beeswarm(aes(color = Group), size = 2.5, alpha = 0.8, cex = 2) +
  
  stat_summary(fun = mean, geom = "crossbar",
               width = 0.4, fatten = 2,
               color = "black", linewidth = 0.8) +
  
  scale_fill_manual(values  = group_colors) +
  scale_color_manual(values = group_colors) +
  
  labs(
    title = sprintf("%s  |  %g-%g hr  |  mean per mouse", FEATURE, HOUR_BIN[1], HOUR_BIN[2]),
    x     = NULL,
    y     = FEATURE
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
  for (br in sig_brackets) {
    p_violin <- p_violin +
      geom_signif(comparisons = list(br$comparisons),
                  annotations = br$label,
                  textsize    = 6,
                  tip_length  = 0.02,
                  color       = "black")
  }
}

print(p_violin)
cat("\n====== DONE ======\n")

