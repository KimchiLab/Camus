# Load necessary libraries
library(ggplot2)
library(ggpubr) # For adding significance stars

# Create a data frame with your updated data for both males and females
data <- data.frame(
  Group = rep(c("5xFAD-Females", "WT-Females", "5xFAD-Males", "WT-Males"), times = c(5, 6, 6, 5)),
  Weight = c(21, 23.6, 22.2, 21.4, 22.4, 23.8, 28.1, 27.7, 45, 37.5, 28.1,
             30.8, 29.7, 29.2, 30.8, 29.9, 31.1, 32.1, 38.2, 33.6, 29.5, 29.9)
)

# Separate comparisons for females and males
females_data <- subset(data, Group %in% c("5xFAD-Females", "WT-Females"))
males_data <- subset(data, Group %in% c("5xFAD-Males", "WT-Males"))

# Perform t-tests for females and males
t_test_females <- t.test(Weight ~ Group, data = females_data)
t_test_males <- t.test(Weight ~ Group, data = males_data)

# Perform ANOVA for all four groups combined
anova_all_groups <- aov(Weight ~ Group, data = data)
summary(anova_all_groups)

# Plot for females
plot_females <- ggplot(females_data, aes(x = Group, y = Weight, fill = Group)) +
  geom_boxplot(outlier.shape = NA) +
  geom_jitter(width = 0.15, size = 2, alpha = 0.6) +
  labs(
    title = "Comparison of Weights between 5xFAD-Females and WT-Females",
    x = "Group",
    y = "Weight (grams)"
  ) +
  theme_minimal() +
  scale_fill_manual(values = c("red", "lightblue")) +
  stat_compare_means(method = "t.test", label = "p.signif")

# Plot for males
plot_males <- ggplot(males_data, aes(x = Group, y = Weight, fill = Group)) +
  geom_boxplot(outlier.shape = NA) +
  geom_jitter(width = 0.15, size = 2, alpha = 0.6) +
  labs(
    title = "Comparison of Weights between 5xFAD-Males and WT-Males",
    x = "Group",
    y = "Weight (grams)"
  ) +
  theme_minimal() +
  scale_fill_manual(values = c("yellow", "green")) +
  stat_compare_means(method = "t.test", label = "p.signif")

# Plot for all four groups
plot_all_groups <- ggplot(data, aes(x = Group, y = Weight, fill = Group)) +
  geom_boxplot(outlier.shape = NA) +
  geom_jitter(width = 0.15, size = 2, alpha = 0.6) +
  labs(
    title = "Comparison of Weights among 5xFAD-Females, WT-Females, 5xFAD-Males, and WT-Males",
    x = "Group",
    y = "Weight (grams)"
  ) +
  theme_minimal() +
  scale_fill_manual(values = c("red", "yellow", "lightblue", "green")) +
  stat_compare_means(method = "anova", label = "p.signif") # Use ANOVA for four-group comparison

# Print plots
print(plot_females)
print(plot_males)
print(plot_all_groups)

# Print the t-test results
print("T-test results for females:")
print(t_test_females)
print("T-test results for males:")
print(t_test_males)
print("ANOVA results for all groups:")
print(summary(anova_all_groups))

