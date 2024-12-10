# Load necessary libraries
library(readxl)  # For reading Excel files
library(dplyr)   # For data manipulation
library(tidyr)   # For data reshaping
library(ordinal) # For ordinal mixed effects modeling
library(ggplot2) # For visualization
library(emmeans)    


# Load the data from Excel file
MouseColony <- read_excel("R-Studio Kimchi Lab/MouseColony.xlsx", sheet = "Camus Nest Checks Images")

# View the structure of the data
str(MouseColony)

# Check the first few rows of the data to confirm it's loaded correctly
head(MouseColony)
# Ensure the magrittr package is loaded for the %>% operator
library(magrittr)

# Convert necessary columns to factors and numeric
MouseColony <- MouseColony %>%
  dplyr::mutate(
    Group = as.factor(Group),        # Convert 'Group' to a factor
    ID = as.factor(ID),              # Convert 'ID' to a factor
    Sex = as.factor(Sex),            # Convert 'Sex' to a factor
    NestDay0 = as.numeric(NestDay0), # Convert 'NestDay0' to numeric
    NestDay1 = as.numeric(NestDay1), # Convert 'NestDay1' to numeric
    NestDay2 = as.numeric(NestDay2), # Convert 'NestDay2' to numeric
    NestDay3 = as.numeric(NestDay3)  # Convert 'NestDay3' to numeric
  )
# Reshape the data from wide to long format
MouseColony_long <- MouseColony %>%
  tidyr::pivot_longer(
    cols = starts_with("NestDay"),   # Select columns that start with "NestDay"
    names_to = "Day",                # Create a new column 'Day' from the column names
    values_to = "NestingScore"       # Create a new column 'NestingScore' from the values
  )

# Ensure 'Day' is a factor with the correct levels and convert 'NestingScore' back to ordered
MouseColony_long <- MouseColony_long %>%
  dplyr::mutate(
    Day = factor(Day, levels = c("NestDay0", "NestDay1", "NestDay2", "NestDay3")),
    NestingScore = as.ordered(NestingScore)  # Convert 'NestingScore' back to an ordered factor
  )

# View the structure of the reshaped data
str(MouseColony_long)
# Check the distribution of NestingScore
table(MouseColony_long$NestingScore)

# Fit the ordinal mixed effects model using ID as random effect and Sex as fixed effect
model <- clmm(
  NestingScore ~ Day * Group + Sex + (1 | ID),  # Define the model formula
  data = MouseColony_long,  # Specify the dataset
  link = "logit"            # Specify the link function
)

summary(model)


#Plotting relationship between variables 
ggplot(MouseColony_long, aes(x = Day, fill = NestingScore)) +
  geom_bar(position = "stack") +  # Change 'position' to 'stack'
  facet_wrap(~ Group + Sex) +    # Facet by Group and Sex
  theme_minimal() +
  labs(
    title = "Nesting Scores Stacked by Day",
    x = "Day",
    y = "Count",
    fill = "Nesting Score"
  ) +
  theme(
    text = element_text(size = 12),
    strip.text = element_text(face = "bold")
  )


# Obtain marginal means 
emms <- emmeans(model, ~ Day * Group * Sex)
summary(emms)  # View the marginal means

