# CamusGLMM_ZOIB.R — Zero-One Inflated Beta GLMM (Genotype x Substance)
# For bounded proportion outcomes like NestLikelihood, NestletPresentMasked
# that have spikes at 0 and/or 1 — where Gaussian LME residuals look bad.
#
# REQUIREMENTS:
install.packages(c("glmmTMB", "emmeans", "tidyverse", "DHARMa", "ggplot2"))
#
# MODEL FAMILY OPTIONS (set FAMILY below):
#   "zoibeta"  — Zero-One Inflated Beta     : data has spikes at BOTH 0 and 1
#   "zibeta"   — Zero-Inflated Beta         : spike only at 0
#   "beta"     — Beta regression            : strictly (0,1), no boundary mass
#   "ordbeta"  — Ordered Beta (alternative) : handles 0/1 without separate inflation

library(glmmTMB)
library(emmeans)
library(tidyverse)
library(DHARMa)    # Simulation-based residual diagnostics for GLMMs - https://cran.r-project.org/web/packages/DHARMa/DHARMa.pdf


# USER CONFIG
# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125512.csv"  # Congenic 6-12 mo
# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125505.csv" # Congenic 3-6 mo
# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125500.csv"
# csv_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\DataCamus\\Summary\\GAMM\\GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125454.csv"  # F1 3-6 mo

# csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125512.csv"  # Congenic 6-12 mo
# csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_LightDark_Dark_Strain_TauP301S_008169_x_Congenic_W_20260324-125505.csv"  # Congenic 3-6 mo
csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125500.csv"
# csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_TauP301S_008169_x_C57_20260324-125454.csv"  # F1 3-6 mo

FEATURE <- "NestLikelihood" # NestLikelihood, NestletPresentMasked
HOUR_BIN <- c(60, 72)                  # <-- Hour window
FAMILY   <- "zoibeta"                  # <-- See options above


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
  filter(Feature == FEATURE,
         Time_hr >= HOUR_BIN[1],
         Time_hr <= HOUR_BIN[2],
         !is.na(Value)) %>%
  droplevels()

if (nrow(df) == 0) stop(sprintf("No rows for Feature='%s'. Check name above.", FEATURE))

df$Genotype  <- relevel(df$Genotype,  ref = "WT")
df$SubAbbrev <- relevel(df$SubAbbrev, ref = "Sal")

cat(sprintf("Feature: %s  |  Hours: [%g, %g]  |  %d rows  |  %d mice\n",
            FEATURE, HOUR_BIN[1], HOUR_BIN[2], nrow(df), n_distinct(df$MouseID)))

# Report boundary mass (key for choosing family)
cat(sprintf("Values at 0: %d (%.1f%%)  |  Values at 1: %d (%.1f%%)\n",
            sum(df$Value == 0), 100 * mean(df$Value == 0),
            sum(df$Value == 1), 100 * mean(df$Value == 1)))

# 2. RAW DISTRIBUTION CHECK

par(mfrow = c(1, 3), mar = c(4, 4, 3, 1))

vals <- df$Value

hist(vals, freq = FALSE, col = "lightsteelblue", border = "white",
     xlab = FEATURE,
     main = sprintf("%s [%g-%g hr]\nDistribution", FEATURE, HOUR_BIN[1], HOUR_BIN[2]))
curve(dnorm(x, mean(vals), sd(vals)), add = TRUE, col = "red", lwd = 2)

qqnorm(vals, pch = 16, col = "steelblue", cex = 0.5,
       main = sprintf("%s\nQ-Q Plot", FEATURE))
qqline(vals, col = "red", lwd = 2)

df$Group <- interaction(df$Genotype, df$SubAbbrev)
boxplot(Value ~ Group, data = df, col = "lightsteelblue", las = 2,
        ylab = FEATURE, main = sprintf("%s\nBy Group", FEATURE))


# 3. FIT GLMM

cat(sprintf("\n--- Fitting GLMM: family = %s ---\n", FAMILY))

# Beta regression requires strictly (0,1) — squeeze boundary values inward
if (FAMILY %in% c("beta", "zibeta", "zoibeta")) {
  n       <- nrow(df)
  df$Value <- (df$Value * (n - 1) + 0.5) / n   # Smithson & Verkuilen transformation
  cat(sprintf("Applied boundary squeeze: range now [%.4f, %.4f]\n",
              min(df$Value), max(df$Value)))
}

fam <- switch(FAMILY,
              zoibeta = glmmTMB::beta_family(link = "logit"),   # zero-one inflated via ziformula
              zibeta  = glmmTMB::beta_family(link = "logit"),
              beta    = glmmTMB::beta_family(link = "logit"),
              stop("Unknown FAMILY. Choose: zoibeta, zibeta, beta")
)

zi_formula <- switch(FAMILY,
                     zoibeta = ~ Genotype * SubAbbrev,   # model zero inflation
                     zibeta  = ~ Genotype * SubAbbrev,
                     beta    = ~0,                        # no zero inflation
)

m <- glmmTMB(
  Value ~ Genotype * SubAbbrev + (1 | MouseID),
  ziformula = zi_formula,
  family    = fam,
  data      = df
)

print(summary(m))


# 4. ANOVA + PAIRWISE (conditional mean component)

cat("\n--- ANOVA (Wald Chi-square) ---\n")
print(car::Anova(m, type = 3))

cat("\n--- Pairwise Comparisons (Tukey, conditional mean) ---\n")
emm <- emmeans(m, ~ Genotype * SubAbbrev, component = "cond")
print(pairs(emm, adjust = "tukey"))

# Back-transform from logit to probability scale
cat("\n--- Group means (probability scale) ---\n")
print(summary(emm, type = "response"))

# 5. DHARMa DIAGNOSTICS (simulation-based — correct for GLMMs)

cat("\n--- DHARMa Diagnostics ---\n")

sim_res <- simulateResiduals(m, n = 500, plot = FALSE)

par(mfrow = c(2, 2), mar = c(4, 4, 3, 1))

# Panel 1: DHARMa QQ (uniformity test)
plotQQunif(sim_res, main = sprintf("%s — DHARMa Q-Q", FEATURE))

# Panel 2: Residuals vs fitted
plotResiduals(sim_res, main = sprintf("%s — Residuals vs Fitted", FEATURE))

# Panel 3: Residuals vs Genotype
plotResiduals(sim_res, form = df$Genotype,
              main = sprintf("%s — Residuals by Genotype", FEATURE))

# Panel 4: Residuals vs Substance
plotResiduals(sim_res, form = df$SubAbbrev,
              main = sprintf("%s — Residuals by Substance", FEATURE))

# Formal tests
cat("\nKolmogorov-Smirnov (uniformity):\n")
print(testUniformity(sim_res))
cat("\nDispersion test:\n")
print(testDispersion(sim_res))
cat("\nZero-inflation test:\n")
print(testZeroInflation(sim_res))

cat("\n====== DONE ======\n")
cat("NOTE: DHARMa residuals should look UNIFORM (flat Q-Q), not normal.\n")
cat("Red = significant deviation from expected distribution.\n")

