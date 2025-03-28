# Install/load necessary libraries ----
if(!require(ordinal)){install.packages("ordinal")}
if(!require(car)){install.packages("car")}
if(!require(RVAideMemoire)){install.packages("RVAideMemoire")} # for Anova.clmm
if(!require(lmerTest)){install.packages("lmerTest")}
if(!require(multcomp)){install.packages("multcomp")}
if(!require(emmeans)){install.packages("emmeans")}

## Load necessary libraries ----
library(readxl)     # For reading Excel files
library(dplyr)      # For data manipulation
library(tidyr)      # For data reshaping
library(ordinal)    # For cumulative link mixed models (clmm)
library(emmeans)    # For estimated marginal means
library(lmerTest)
library(ggpubr)      # Publication-friendly plot theme
library(ggplot2)    # For plotting

# Load Data ----
# Define the file path
file_path <- "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\MouseColony.xlsx"

# Load the nest score data from the appropriate sheet
NestScores <- read_excel(file_path, sheet = "Camus Nest Checks Images")

# Generate Different data frames ---- 
# Reshape the data into long format
NestScores_long_DayQuant_NestOrd <- NestScores %>%
  pivot_longer(cols = starts_with("NestDay"), 
               names_to = "Day", 
               values_to = "NestScore") %>%
  mutate(
    Day = as.numeric(gsub("NestDay", "", Day)),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group),
    NestScore = as.ordered(NestScore)  # Important for ordinal modeling
  )

# Reshape the data into long format
NestScores_long_DayQuant_NestQuant <- NestScores %>%
  pivot_longer(cols = starts_with("NestDay"), 
               names_to = "Day", 
               values_to = "NestScore") %>%
  mutate(
    Day = as.numeric(gsub("NestDay", "", Day)),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group),
    # NestScore = as.ordered(NestScore)  # Important for ordinal modeling
  )

# Reshape the data into long format
NestScores_long_DayFactor_NestOrd <- NestScores %>%
  pivot_longer(cols = starts_with("NestDay"), 
               names_to = "Day", 
               values_to = "NestScore") %>%
  mutate(
    Day = as.factor(gsub("NestDay", "", Day)),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group),
    NestScore = as.ordered(NestScore)  # Important for ordinal modeling
  )

# Reshape the data into long format
NestScores_long_DayFactor_NestQuant <- NestScores %>%
  pivot_longer(cols = starts_with("NestDay"), 
               names_to = "Day", 
               values_to = "NestScore") %>%
  mutate(
    Day = as.factor(gsub("NestDay", "", Day)),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group),
    # NestScore = as.ordered(NestScore)  # Important for ordinal modeling
  )

# Reshape the data into long format
NestScores_long_DayOrd_NestOrd <- NestScores %>%
  pivot_longer(cols = starts_with("NestDay"), 
               names_to = "Day", 
               values_to = "NestScore") %>%
  mutate(
    Day = as.ordered(gsub("NestDay", "", Day)),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group),
    NestScore = as.ordered(NestScore)  # Important for ordinal modeling
  )

# Reshape the data into long format
NestScores_long_DayOrd_NestQuant <- NestScores %>%
  pivot_longer(cols = starts_with("NestDay"), 
               names_to = "Day", 
               values_to = "NestScore") %>%
  mutate(
    Day = as.ordered(gsub("NestDay", "", Day)),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group),
    # NestScore = as.ordered(NestScore)  # Important for ordinal modeling
  )


# Fit models ----
## Fit regular linear model ----
# Create a list of the dataframe names
df_list <- list(
  # NestScores_long_DayQuant_NestOrd,
  NestScores_long_DayQuant_NestQuant,
  # NestScores_long_DayFactor_NestOrd,
  NestScores_long_DayFactor_NestQuant,
  # NestScores_long_DayOrd_NestOrd,
  NestScores_long_DayOrd_NestQuant
)

# Create a list to store the models
model_list <- list()
df_names <- c(
  # "DayQuant_NestOrd",
  "DayQuant_NestQuant",
  # "DayFactor_NestOrd",
  "DayFactor_NestQuant",
  # "DayOrd_NestOrd",
  "DayOrd_NestQuant"
)

# Run models for each dataframe
for (i in 1:length(df_list)) {
  cat("\n\n------------------------------\n")
  cat("Model for:", df_names[i], "\n")
  cat("------------------------------\n")
  
  # Fit the model
  model <- lmer(
    NestScore ~ Group + Sex + Day + Group:Day + (1 | ID),
    data = df_list[[i]]
  )
  
  # Store the model
  model_list[[df_names[i]]] <- model
  
  # Print summary and ANOVA
  # print(summary(model))
  print(anova(model))
}

# Use a specific model for further diagnostics
idx_select = 1
cat("\n\n------------------------------\nModel for:", df_names[idx_select], "\n------------------------------\n")
model <- model_list[[idx_select]]
summary(model)
anova(model)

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



## Fit ordinal mixed model ----
# Create a list of the dataframe names
df_list <- list(
  NestScores_long_DayQuant_NestOrd,
  # NestScores_long_DayQuant_NestQuant,
  NestScores_long_DayFactor_NestOrd,
  # NestScores_long_DayFactor_NestQuant,
  NestScores_long_DayOrd_NestOrd
  # NestScores_long_DayOrd_NestQuant
)

# Create a list to store the models
model_list <- list()
df_names <- c(
  "DayQuant_NestOrd",
  # "DayQuant_NestQuant",
  "DayFactor_NestOrd",
  # "DayFactor_NestQuant",
  "DayOrd_NestOrd"
  # "DayOrd_NestQuant"
)

# Run models for each dataframe
for (i in 1:length(df_list)) {
  cat("\n\n------------------------------\n")
  cat("Model for:", df_names[i], "\n")
  cat("------------------------------\n")
  
  # Fit the model
  # clmm2 is older and planned for deprecation
  model <- clmm(
    NestScore ~ Group + Sex + Day + Group:Day + (1 | ID),
    data = df_list[[i]]
  )
  
  # Store the model
  model_list[[df_names[i]]] <- model
  
  # Check model convergence and fit
  print(model$convergence)
  # Print summary and ANOVA
  print(summary(model))
  # print(anova(model))
  print(Anova.clmm(model))
}

# Use a specific model for further diagnostics
idx_select = 2
cat("\n\n------------------------------\nModel for:", df_names[idx_select], "\n------------------------------\n")
model <- model_list[[idx_select]]
summary(model)
# anova(model) # doesn't work with clmm objects
Anova.clmm(model)

## Residual diagnostics
hist(residuals(model), # doesn't work with clmm objects
     main = "Histogram of Residuals",
     xlab = "Residuals")
qqnorm(residuals(model)) # doesn't work with clmm objects
qqline(residuals(model), col = "red") # doesn't work with clmm objects
plot(fitted(model), residuals(model),
     xlab = "Fitted values",
     ylab = "Residuals",
     main = "Residuals vs. Fitted values")
abline(h = 0, col = "red", lty = 2)

# Type III ANOVA-like test using Anova.clmm (via car::Anova is not compatible)
# Instead, likelihood ratio tests for fixed effects
# drop1(model, test = "Chisq") # Not clear what this does

# Post-hoc estimated marginal means (EMMs) if needed:
# Doesn't work well if Day is quantitative

# (6) ESTIMATED MARGINAL MEANS & PLOTTING ----------------------------
## Compute emmeans for interaction effects.
emm_specs <- emmeans(model, 
                     specs = ~ Group + Sex + Day + Group:Day, 
                     type = "response",
                     pbkrtest.limit = 30000)
emm_specs

# (7) POST-HOC CONTRASTS =============================================
# Build custom contrast vectors for each group combination.
# Be sure these match the order of factor levels in your data.
# Current factor orders: Sex(F, M), LightDark(Dark, Light), DayFactor(1, 2, 3).

CF0 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SF0 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
CM0 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SM0 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
CF1 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SF1 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
CM1 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SM1 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
CF2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
SF2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
CM2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
SM2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
CF3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
SF3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
CM3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
SM3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)

## Example post-hoc contrasts: comparing C vs S each day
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



















# Visualization: Mean nesting scores over time by group
plot1 <- ggplot(MouseColony_long, aes(x = Day, y = as.numeric(NestingScore), color = Group)) +
  stat_summary(fun = mean, geom = "point", size = 3) +
  stat_summary(fun = mean, geom = "line", aes(group = Group)) +
  facet_wrap(~ Sex) +
  theme_minimal() +
  labs(title = "Mean Nesting Score Over Time", y = "Mean Nesting Score", x = "Day")


