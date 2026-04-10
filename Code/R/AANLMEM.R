# CamusLME.R — Linear Mixed Effects Model (Genotype x Substance)
# REQUIREMENTS: install.packages(c("lme4", "lmerTest", "tidyverse", "emmeans"))

library(lme4)
library(lmerTest)
library(emmeans)
library(tidyverse)


# USER CONFIG — only these two control everything downstream

# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125512.csv"  # Congenic 6-12 mo
# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125505.csv" # Congenic 3-6 mo
# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125500.csv"
# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125454.csv"  # F1 3-6 mo

# csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125512.csv"  # Congenic 6-12 mo
# csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125505.csv"  # Congenic 3-6 mo
csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125500.csv"
# csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125454.csv"  # F1 3-6 mo



FEATURE  <- "Velocity"     # <-- Single feature to analyze
HOUR_BIN <- c(60, 72)                   # <-- Hour window e.g. c(6, 30)

# 1. LOAD, FILTER TO FEATURE + HOUR BIN
df_raw <- read.csv(csv_path, stringsAsFactors = FALSE) %>%
  mutate(
    MouseID   = as.factor(MouseID),
    Genotype  = as.factor(Genotype),
    SubAbbrev = as.factor(SubAbbrev),
    Feature   = as.factor(Feature)
  )

# Show available features so user can verify name exactly
cat("Available features:", paste(levels(df_raw$Feature), collapse = ", "), "\n")

# Filter to this feature and hour window
df <- df_raw %>%
  filter(Feature == FEATURE,
         Time_hr >= HOUR_BIN[1],
         Time_hr <= HOUR_BIN[2],
         !is.na(Value)) %>%
  droplevels()

if (nrow(df) == 0) stop(sprintf("No rows found for Feature='%s'. Check name above.", FEATURE))

df$Genotype  <- relevel(df$Genotype,  ref = "WT")
df$SubAbbrev <- relevel(df$SubAbbrev, ref = "Sal")

cat(sprintf("Feature: %s  |  Hours: [%g, %g]  |  %d rows  |  %d mice\n",
            FEATURE, HOUR_BIN[1], HOUR_BIN[2], nrow(df), n_distinct(df$MouseID)))

# 2. RAW DISTRIBUTION CHECK (values are FEATURE values)
vals <- df$Value

par(mfrow = c(1, 3), mar = c(4, 4, 3, 1))

hist(vals, freq = FALSE, col = "lightsteelblue", border = "white",
     xlab = FEATURE,
     main = sprintf("%s [%g-%g hr]\nDistribution", FEATURE, HOUR_BIN[1], HOUR_BIN[2]))
curve(dnorm(x, mean(vals), sd(vals)), add = TRUE, col = "red", lwd = 2)

qqnorm(vals, pch = 16, col = "steelblue", cex = 0.5,
       main = sprintf("%s\nQ-Q Plot", FEATURE))
qqline(vals, col = "red", lwd = 2)

df$Group <- interaction(df$Genotype, df$SubAbbrev)
boxplot(Value ~ Group, data = df, col = "lightsteelblue", las = 2,
        ylab = FEATURE,
        main = sprintf("%s\nBy Group", FEATURE))

sw <- shapiro.test(sample(vals, min(5000, length(vals))))
cat(sprintf("Shapiro-Wilk: W=%.4f, p=%.4f  %s\n", sw$statistic, sw$p.value,
            ifelse(sw$p.value < 0.05, "-> NON-NORMAL", "-> Normal OK")))

# 3. FIT LME (Value = FEATURE values, filtered above)
cat(sprintf("\n--- LME: %s ~ Genotype * SubAbbrev + (1|MouseID) ---\n", FEATURE))

m <- lmer(Value ~ Genotype * SubAbbrev + (1 | MouseID), data = df, REML = FALSE)
print(summary(m))

# 4. ANOVA + PAIRWISE
cat("\n--- ANOVA (Type III, Satterthwaite) ---\n")
print(anova(m, type = 3))

cat("\n--- Pairwise Comparisons (Tukey) ---\n")
print(pairs(emmeans(m, ~ Genotype * SubAbbrev), adjust = "tukey"))


# 5. DIAGNOSTICS (residuals of FEATURE model)
par(mfrow = c(2, 2), mar = c(4, 4, 3, 1))

r   <- residuals(m)
fit <- fitted(m)

plot(r, pch = 16, col = "steelblue", cex = 0.5,
     xlab = "Observation", ylab = "Residuals",
     main = sprintf("%s — Residuals", FEATURE))
abline(h = 0, col = "red", lty = 2)

hist(r, freq = FALSE, col = "lightsteelblue", border = "white",
     xlab = "Residuals", main = sprintf("%s — Residual Histogram", FEATURE))
curve(dnorm(x, mean(r), sd(r)), add = TRUE, col = "red", lwd = 2)

qqnorm(r, pch = 16, col = "steelblue", cex = 0.5,
       main = sprintf("%s — Residual Q-Q", FEATURE))
qqline(r, col = "red", lwd = 2)

plot(fit, r, pch = 16, col = "steelblue", cex = 0.5,
     xlab = "Fitted Values", ylab = "Residuals",
     main = sprintf("%s — Fitted vs Residuals", FEATURE))
abline(h = 0, col = "red", lty = 2)

cat("\n====== DONE ======\n")

