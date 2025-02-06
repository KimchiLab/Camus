# Load necessary libraries
library(readxl)  # For reading Excel files
library(dplyr)   # For data manipulation
library(tidyr)   # For data reshaping
library(lme4)    # For linear mixed-effects modeling
library(ggplot2) # For visualization
library(magrittr) # For the %>% operator
library(emmeans) # For post-hoc testing

# Define the file path
file_path <- "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\MouseColony.xlsx"

# Load the data from the specified Excel file and sheet
MouseColony <- read_excel(file_path, sheet = "Camus Weight Checks")

# View the structure of the data
str(MouseColony)

# Check the first few rows of the data to confirm it's loaded correctly
head(MouseColony)

# Convert necessary columns to factors and numeric
MouseColony <- MouseColony %>%
  dplyr::mutate(
    Group = as.factor(Group),        # Convert 'Group' to a factor
    ID = as.factor(ID),              # Convert 'ID' to a factor
    Sex = as.factor(Sex),            # Convert 'Sex' to a factor
    WeightDay0 = as.numeric(WeightDay0), # Convert to numeric
    WeightDay1 = as.numeric(WeightDay1), # Convert to numeric
    WeightDay2 = as.numeric(WeightDay2), # Convert to numeric
    WeightDay3 = as.numeric(WeightDay3)  # Convert to numeric
  )

# Reshape the data from wide to long format
MouseColony_long <- MouseColony %>%
  tidyr::pivot_longer(
    cols = starts_with("WeightDay"),   # Select columns that start with "WeightDay"
    names_to = "Day",                  # Create a new column 'Day' from the column names
    values_to = "Weightingrams"        # Create a new column 'Weightingrams' from the values
  )

# Ensure 'Day' is a factor with the correct levels
MouseColony_long <- MouseColony_long %>%
  dplyr::mutate(
    Day = factor(Day, levels = c("WeightDay0", "WeightDay1", "WeightDay2", "WeightDay3"))
  )

# View the structure of the reshaped data
str(MouseColony_long)

# Check the distribution of weights
summary(MouseColony_long$Weightingrams)

# Fit the linear mixed-effects model
model <- lmer(
  Weightingrams ~ Day * Group + Sex + (1 | ID),  # Define the model formula
  data = MouseColony_long                       # Specify the dataset
)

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

