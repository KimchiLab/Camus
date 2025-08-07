# 1.–– Load required packages
if(!require(tidyverse))   install.packages("tidyverse")
if(!require(lme4))        install.packages("lme4")
if(!require(lmerTest))    install.packages("lmerTest")
if(!require(glmmTMB))     install.packages("glmmTMB")
if(!require(emmeans))     install.packages("emmeans")

library(tidyverse)
library(lme4)
library(lmerTest)
library(glmmTMB)
library(emmeans)

# Read data (adjust path as needed)
df <- read_csv("C:/Users/fpn6121/OneDrive - Northwestern University/Shared Documents - Kimchi Lab/Animal Research/Camus System/Camus Paper/FirstDraft/Data/NestValidation-20250723-131628.txt")

# Drop rows where either likelihood is missing
df <- df %>% 
  filter(!is.na(NestLikelihood), !is.na(NestletSquareCenter_likelihood))

# –– Check for zeros (zero‐inflation)
prop_zero_nest    <- mean(df$NestLikelihood == 0,    na.rm=TRUE)
prop_zero_nestlet <- mean(df$NestletSquareCenter_likelihood == 0, na.rm=TRUE)

cat("Proportion zero (NestLikelihood):",    round(prop_zero_nest,3),    "\n",
    "Proportion zero (NestletLikelihood):", round(prop_zero_nestlet,3), "\n")

df <- df %>%
  mutate(
    Nest_logit    = qlogis(NestLikelihood),
    Nestlet_logit = qlogis(NestletSquareCenter_likelihood)
  )
# set up Consensus with polynomial contrasts
df$Consensus <- factor(df$Consensus, levels=1:5, ordered=TRUE)
contrasts(df$Consensus) <- contr.poly(5)

# mod1: Nest likelihood ~ Consensus trend + random intercept per Mouse
mod1 <- lmer(Nest_logit    ~ Consensus + (1|Mouse), data = df)

# mod2: Nestlet‐square‐center likelihood ~ Consensus trend + random intercept per Mouse
mod2 <- lmer(Nestlet_logit ~ Consensus + (1|Mouse), data = df)

anova(mod1)     # Tests whether ANY Consensus level means differ in mod1 repeat same for mod2
anova(mod2)

####  — Extract the linear‐trend tests and slope estimates ####

# LPull out just the linear‐trend test (Consensus.L) from each ANOVA
lin_nest    <- anova(mod1)["Consensus.L", ]
lin_nestlet <- anova(mod2)["Consensus.L", ]

cat("\n=== Linear‐trend ANOVA (Consensus.L) ===\n")
print(lin_nest)
print(lin_nestlet)

#  Linear‐trend slope estimates from the fixed‐effects table
coef_nest    <- summary(mod1)$coefficients["Consensus.L", ]
coef_nestlet <- summary(mod2)$coefficients["Consensus.L", ]

cat("\n=== Linear‐trend slope estimates ===\n")
print(coef_nest)
print(coef_nestlet)

# Compute 95% confidence intervals for those slope estimates
# Uses profile‐based CIs (the default for lmer objects)
ci_nest    <- confint(mod1,    parm="Consensus.L", level=0.95)
ci_nestlet <- confint(mod2, parm="Consensus.L", level=0.95)

cat("\n=== 95% CI for Consensus.L ===\n")
print(ci_nest)
print(ci_nestlet)



