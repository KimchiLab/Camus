# Load necessary libraries
library(ggplot2)
library(ggpubr) # For adding significance stars

# Create a data frame with your updated data
data <- data.frame(
  Group = rep(c("5xFAD-Females", "WT-Females"), times = c(5, 6)),
  Weight = c(21, 23.6, 22.2, 21.4, 22.4, 23.8, 28.1, 27.7, 45, 37.5, 28.1)
)

# Perform a t-test to compare the two groups
t_test_result <- t.test(Weight ~ Group, data = data)

# Create the boxplot with significance stars and centered individual data points
ggplot(data, aes(x = Group, y = Weight, fill = Group)) +
  geom_boxplot(outlier.shape = NA) + # Avoid plotting outliers separately from the data points
  geom_jitter(width = 0.15, size = 2, alpha = 0.6) + # Center data points within box plot
  labs(
    title = "Comparison of Weights between 5xFAD-Females and WT-Females",
    x = "Group",
    y = "Weight (grams)"
  ) +
  theme_minimal() +
  scale_fill_manual(values = c("red", "lightblue")) + # Colors similar to your data table
  stat_compare_means(method = "t.test", label = "p.signif") # Adds significance stars based on the t-test


# Print the result of the t-test
print(t_test_result)

