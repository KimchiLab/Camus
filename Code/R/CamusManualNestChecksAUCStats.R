# install.packages(c("readxl","dplyr","pracma","lme4","lmerTest","car"))
library(readxl)
library(dplyr)
library(pracma)      # for trapz()
library(lme4)
library(lmerTest)    # p‑values for lmer()
library(car)         # Type III Anova()

# 1. load your data from the specified Excel sheet
df <- read_excel(
  path  = "C:/Users/fpn6121/OneDrive - Northwestern University/Shared Documents - Kimchi Lab/Animal Research/MouseColony.xlsx",
  sheet = "Camus Nest Checks Images"
)

# 2. ensure the key vars are factors
df <- df %>%
  mutate(
    ID    = factor(ID),
    Sex   = factor(Sex),
    Group = factor(Group)
  )

# 3. compute AUC per mouse over NestDay0–3
df_auc <- df %>%
  rowwise() %>%
  mutate(
    AUC = trapz(x = 0:3,
                y = c(NestDay0, NestDay1, NestDay2, NestDay3))
  ) %>%
  ungroup()

# 4. fit the linear mixed model
mod <- lmer(AUC ~ Group * Sex + (1 | ID),
            data = df_auc)

# 5. inspect results
summary(mod)           # fixed‐effects estimates & p‐values
anova(mod)             # Type I tests via lmerTest
Anova(mod, type = "III")  # Type III tests via car

# Optionally, plot residuals or estimated effects:
# plot(mod)
# library(emmeans); emmeans(mod, ~ Group | Sex)
