# ---- Load Necessary Libraries ----
# We load all required packages for data manipulation, modeling, and plotting
library(dplyr)        # Data wrangling
library(lubridate)    # Parse time durations
library(ggplot2)      # Core plotting
library(ggpubr)       # Publication-ready themes and stat_compare_means
library(patchwork)    # Combine multiple ggplots

# ---- Set Working Directory ----
# Change to your analysis folder
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis)")

# ---- Configure R Environment ----
# Use sum contrasts and clear workspace
options(contrasts = c("contr.sum", "contr.poly"))
rm(list = ls())

# ---- Define Analysis Variable ----
# The column in your dataset representing the response
# analysis_variable <- "NestletPresentMasked"
analysis_variable <- "NestLikelihood"

# ---- Load and Factor Data ----
# Read in the raw table and set factor levels
filename <- paste0("TableLmeForR-None-Genotype-", analysis_variable, ".txt")
cat("Loading data from:", filename, "\n")
alldata <- read.csv(filename)

alldata <- alldata %>%
  mutate(
    MouseID   = factor(MouseID),
    Sex       = factor(Sex, levels = c("F", "M")),
    Genotype  = factor(Genotype, levels = c("WT", "5xFAD")),
    Substance = factor(Substance, levels = c("None", "Saline")),
    AgeBin    = factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo")),
    LightDark = factor(LightDark, levels = c("Dark", "Light")),
    DayFactor = factor(Day, order = TRUE, levels = c("1", "2", "3"))
  ) %>%
  filter(Substance == "None")  # keep only untreated mice

# ---- Step 1: Plot Raw Data ----
# Visualize raw 'Value' by Light/Dark status, faceted by AgeBin and Day
data_counts <- alldata %>%
  group_by(AgeBin, DayFactor, LightDark, Genotype) %>%
  summarise(n = n(), .groups = "drop")

raw_plot <- ggplot(alldata, aes(x = LightDark, y = Value, color = Genotype)) +
  geom_boxplot(outlier.shape = NA, size = 1.2, width = 0.6) +           # thicker boxplot borders
  geom_jitter(shape = 21, fill = NA, size = 1.5, stroke = 0.5,         # hollow circles, smaller
              position = position_jitter(width = 0.15), alpha = 0.7) +
  geom_text(data = data_counts,
            aes(label = paste0("n=", n), x = LightDark, y = max(alldata$Value) * 1.02),
            position = position_dodge(width = 0.6), size = 3, vjust = 0) +  # add n labels above boxes
  facet_grid(AgeBin ~ DayFactor) +                                      # grid of age × day
  scale_color_manual(values = c("WT" = "black", "5xFAD" = "purple")) +
  theme_pubr(base_size = 14, legend = "right") +                       # clean theme
  theme(
    axis.title    = element_text(face = "bold", size = 16),            # bold axis titles
    axis.text     = element_text(size = 14),                             # tick labels
    legend.title  = element_text(face = "bold", size = 14),            # legend title
    legend.text   = element_text(size = 12),                             # legend text
    strip.text    = element_text(face = "bold", size = 14),            # facet labels
    panel.grid    = element_blank()                                      # remove grid
  ) +
  labs(
    title = "Raw Value by Light/Dark, Day, and Age Group",
    x     = "Light vs. Dark",
    y     = paste(analysis_variable, "(raw)"),
    color = "Genotype"
  )

# Save and display
ggsave(
  filename = paste0(analysis_variable, "_Raw_AllAgeBins.png"),
  plot = raw_plot,
  width = 12, height = 8, dpi = 300
)
print(raw_plot)

# ---- Step 2: Compute AUC per Mouse over 72 h ----
# Each row covers a 30-min bin; AUC (Value·hours) = sum(Value) × 0.5 h
bin_width_h <- 0.5  # hours per bin

auc_df <- alldata %>%
  group_by(AgeBin, MouseID, Genotype) %>%
  summarise(
    AUC = sum(Value) * bin_width_h,
    .groups = "drop"
  )

# ---- Step 3: Statistical Tests per Age Group ----
# For each AgeBin, perform a t-test and linear model ANOVA for Genotype effect
test_results <- lapply(levels(auc_df$AgeBin), function(age) {
  df_sub <- filter(auc_df, AgeBin == age)
  ttest <- t.test(AUC ~ Genotype, data = df_sub)
  lm_mod <- lm(AUC ~ Genotype, data = df_sub)
  list(
    AgeBin    = age,
    t_test    = ttest,
    anova_lm  = anova(lm_mod)
  )
})

# Print test summaries
for (res in test_results) {
  cat("\n=== Results for AgeBin:", res$AgeBin, "===\n")
  print(res$t_test)
  cat("ANOVA for linear model:\n")
  print(res$anova_lm)
}

# ---- Step 4: Professional Clustered Bar Graph with SE ----
dodge <- position_dodge(width = 0.7)

# Build the plot
auc_bar <- ggplot(auc_df, aes(x = AgeBin, y = AUC, fill = Genotype)) +
  # Bar heights = group means
  stat_summary(
    fun = mean,
    geom = "col",
    position = dodge,
    width = 0.6,
    alpha = 0.9
  ) +
  
  # Error bars = mean ± SE
  stat_summary(
    fun.data = mean_se,
    geom = "errorbar",
    position = dodge,
    width = 0.15,
    size = 1
  ) +
  
  # Individual data points: hollow center with bold outline
  geom_jitter(
    aes(color = Genotype),
    fill = "white",            # white center
    shape = 21,                 # circle with fill + border
    stroke = 1.2,               # bold outline
    size = 2.6,
    alpha = 0.9,
    position = position_jitterdodge(jitter.width = 0.1, dodge.width = 0.7),
    show.legend = FALSE
  ) +
  
  # Custom color scales
  scale_fill_manual(
    name = "Genotype",
    values = c("WT" = "gray20", "5xFAD" = "#CBA6F7")
  ) +
  scale_color_manual(
    values = c("WT" = "gray20", "5xFAD" = "#CBA6F7")
  ) +
  
  # Labels and theme
  labs(
    title = "",
    x     = "Age Group",
    y     = "AUC (value \u00B7 hours)",
    fill  = "Genotype"
  ) +
  theme_pubr(base_size = 14, border = TRUE) +
  theme(
    axis.title.x     = element_text(size = 30, face = "bold"),
    axis.title.y     = element_text(size = 30, face = "bold"),
    axis.text.x      = element_text(size = 26, face = "bold"),
    axis.text.y      = element_text(size = 26),
    legend.title     = element_text(size = 30, face = "bold"),
    legend.text      = element_text(size = 26),
    panel.grid.major = element_blank(),
    panel.grid.minor = element_blank()
  )

# Print the plot
print(auc_bar)


# Save and display
ggsave(
  filename = paste0(analysis_variable, "_AUC_Bar_AllAgeBins.png"),
  plot = auc_bar,
  width = 10, height = 10, dpi = 1000
)


