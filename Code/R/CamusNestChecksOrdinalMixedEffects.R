# Load necessary libraries
library(readxl)     # For reading Excel files
library(dplyr)      # For data manipulation
library(tidyr)      # For data reshaping
library(ordinal)    # For cumulative link mixed models (clmm)
library(emmeans)    # For estimated marginal means

# Define the file path
file_path <- "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\MouseColony.xlsx"

# Load the nest score data from the appropriate sheet
NestScores <- read_excel(file_path, sheet = "Camus Nest Checks Images")

# Reshape the data into long format
NestScores_long <- NestScores %>%
  pivot_longer(cols = starts_with("NestDay"), 
               names_to = "Day", 
               values_to = "NestScore") %>%
  mutate(
    Day = as.factor(Day),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group),
    NestScore = as.ordered(NestScore)  # Important for ordinal modeling
  )

# Fit ordinal mixed model
model_ordinal <- clmm(
  NestScore ~  Group + Sex + (1 | ID),
  data = NestScores_long
)

# Summary of the model
summary(model_ordinal)

# Type III ANOVA-like test using Anova.clmm (via car::Anova is not compatible)
# Instead, likelihood ratio tests for fixed effects
drop1(model_ordinal, test = "Chisq")

# Post-hoc estimated marginal means (EMMs) if needed:
emm <- emmeans(model_ordinal, ~ Sex * Group)
pairs(emm, adjust = "sidak")



# Visualization: Mean nesting scores over time by group
plot1 <- ggplot(MouseColony_long, aes(x = Day, y = as.numeric(NestingScore), color = Group)) +
  stat_summary(fun = mean, geom = "point", size = 3) +
  stat_summary(fun = mean, geom = "line", aes(group = Group)) +
  facet_wrap(~ Sex) +
  theme_minimal() +
  labs(title = "Mean Nesting Score Over Time", y = "Mean Nesting Score", x = "Day")


