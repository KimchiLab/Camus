# Load necessary libraries
library(readxl)   # For reading Excel files
library(dplyr)    # For data manipulation
library(tidyr)    # For data reshaping
library(ordinal)  # For ordinal mixed-effects modeling
library(ggplot2)  # For visualization
library(emmeans)  # For marginal means and post-hoc tests

# Define the file path
file_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\MouseColony.xlsx"

# Load the data from the specified Excel file and sheet
MouseColony <- read_excel(file_path, sheet = "Camus Nest Checks Images")

# Convert necessary columns to factors and numeric
MouseColony <- MouseColony %>%
  mutate(
    Group = as.factor(Group),       # Convert 'Group' to a factor
    ID = as.factor(ID),             # Convert 'ID' to a factor
    Sex = as.factor(Sex),           # Convert 'Sex' to a factor
    NestDay0 = as.numeric(NestDay0), 
    NestDay1 = as.numeric(NestDay1), 
    NestDay2 = as.numeric(NestDay2), 
    NestDay3 = as.numeric(NestDay3)
  )

# Reshape data from wide to long format for proper analysis
MouseColony_long <- MouseColony %>%
  pivot_longer(
    cols = starts_with("NestDay"),   # Select columns that start with "NestDay"
    names_to = "Day",                # Create a new column 'Day' from the column names
    values_to = "NestingScore"        # Create a new column 'NestingScore' from the values
  ) %>%
  mutate(
    Day = factor(Day, levels = c("NestDay0", "NestDay1", "NestDay2", "NestDay3")),
    NestingScore = as.ordered(NestingScore)  # Convert 'NestingScore' to an ordered factor
  )

# Check data structure and distribution
str(MouseColony_long)
table(MouseColony_long$NestingScore)

# Fit the ordinal mixed-effects model using clmm (frequentist approach)
ord_model <- clmm(
  NestingScore ~  Group + Day + Sex + (1 | ID),  
  data = MouseColony_long,
  link = "logit"
)

# Display model summary
summary(ord_model)

# Obtain estimated marginal means (emmeans)
emms <- emmeans(ord_model, ~ Group * Sex)
summary(emms)

# Perform pairwise comparisons with Bonferroni correction
pairs(emms, adjust = "bonferroni")


# Visualization: Mean nesting scores over time by group
plot1 <- ggplot(MouseColony_long, aes(x = Day, y = as.numeric(NestingScore), color = Group)) +
  stat_summary(fun = mean, geom = "point", size = 3) +
  stat_summary(fun = mean, geom = "line", aes(group = Group)) +
  facet_wrap(~ Sex) +
  theme_minimal() +
  labs(title = "Mean Nesting Score Over Time", y = "Mean Nesting Score", x = "Day")


