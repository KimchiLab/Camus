# Load necessary libraries
library(readxl)   # For reading Excel files
library(dplyr)    # For data manipulation
library(tidyr)    # For reshaping data
library(lme4)     # For linear mixed-effects modeling
library(lmerTest) # For ANOVA on lmer models with Satterthwaite's df
library(emmeans)  # For estimated marginal means (post-hoc tests)
library(ggplot2)  # For plotting

# Define the file path (update this to your local/network environment)
file_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\MouseColony.xlsx"

# Load the dataset from the specified Excel sheet
MouseColony <- read_excel(file_path, sheet = "Camus Weight Checks")

# View structure and preview
str(MouseColony)
head(MouseColony)

# Convert to long format for modeling
MouseColony_long <- MouseColony %>%
  pivot_longer(
    cols = starts_with("Weight (g) Day"),
    names_to = "Day",
    values_to = "Weightingrams"
  ) %>%
  # Clean the Day column (e.g., convert "Weight (g) Day 0" to just 0)
  mutate(
    Day = gsub("Weight \\(g\\) Day ", "", Day),
    Day = as.numeric(Day),
    ID = as.factor(ID),
    Sex = as.factor(Sex),
    Group = as.factor(Group)
  )

# Confirm structure of the reshaped data
glimpse(MouseColony_long)

# Fit the linear mixed-effects model
model <- lmer(
  Weightingrams ~ Day * Group + Sex + (1 | ID),
  data = MouseColony_long
)

# View model summary
summary(model)

# Run ANOVA with Satterthwaite approximation for p-values
anova_results <- anova(model)
print(anova_results)

# Post-hoc pairwise comparisons for Group*Day interaction
emmeans_results <- emmeans(model, ~ Group * Day)
pairwise_contrasts <- contrast(emmeans_results, method = "pairwise", adjust = "sidak")

# Print post-hoc results
summary(pairwise_contrasts)

# Optional: Plot estimated marginal means
emmip(model, Group ~ Day, CIs = TRUE) +
  labs(title = "Estimated Marginal Means of Weight Over Time",
       y = "Weight (g)", x = "Day")


# Display the model summary
summary(model)

# Use emmeans to compute marginal means for the variables of interest
emms <- emmeans(model, ~ Day * Group * Sex)
summary(emms)

# Convert emmeans to a data frame
emms_df <- as.data.frame(emms)

# Split data by Sex
emms_male <- emms_df %>% filter(Sex == "M")
emms_female <- emms_df %>% filter(Sex == "F")

# Plot for Males
ggplot(emms_male, aes(x = Day, y = emmean, color = Group)) +
  geom_point(position = position_dodge(0.2), size = 3) +
  geom_errorbar(aes(ymin = lower.CL, ymax = upper.CL), 
                width = 0.2, position = position_dodge(0.2)) +
  theme_minimal() +
  labs(
    title = "Estimated Marginal Means of Weight (Males)",
    x = "Day",
    y = "Weight (grams)",
    color = "Group"
  ) +
  theme(
    text = element_text(size = 12),
    plot.title = element_text(face = "bold", hjust = 0.5)
  )

# Plot for Females
ggplot(emms_female, aes(x = Day, y = emmean, color = Group)) +
  geom_point(position = position_dodge(0.2), size = 3) +
  geom_errorbar(aes(ymin = lower.CL, ymax = upper.CL), 
                width = 0.2, position = position_dodge(0.2)) +
  theme_minimal() +
  labs(
    title = "Estimated Marginal Means of Weight (Females)",
    x = "Day",
    y = "Weight (grams)",
    color = "Group"
  ) +
  theme(
    text = element_text(size = 12),
    plot.title = element_text(face = "bold", hjust = 0.5)
  )

