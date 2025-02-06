dev.off()
rm(list = ls())

#Load necessary libraries
library(lme4)
library(lmerTest)  # For p-values in lme4 models
library(emmeans)
library(ggplot2)
library(ggpubr)  # For publication-friendly graphics
library(dplyr)
library(MASS)

# Set working directory
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

# Set contrasts for type III tests
options(contrasts = c("contr.sum", "contr.poly"))

# Clear workspace
rm(list=ls())


# VELOCITY WT-NONE-SEX


# Load data
filename <- "TableLmeForR-None-WT-Velocity.txt"
print(filename)
alldata <- read.csv(filename)

# Preprocess data
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order = TRUE, levels = c("1", "2", "3"))
})

# Restrict data to None sessions in WT Genotype
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT")

# Log-transform the response variable
subdata$Resp <- subdata$Value
subdata$RespLog <- log10(subdata$Resp)

# Plot Restricted data
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Sex * LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Sex * LightDark * Day, col=c("red2", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)

# Linear Mixed-Effects Model
model <- lmer(Resp ~ Sex + LightDark +  DayFactor + Sex*LightDark*DayFactor + (1 | MouseID), data = subdata)
anova(model)  # Type III ANOVA

# Check model fit diagnostics
hist(residuals(model))
qqnorm(residuals(model))
plot(fitted(model), residuals(model))

# Emmeans for interaction effects
emm_specs <- emmeans(model, specs = ~( Sex + LightDark +  DayFactor + Sex*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)

# Interaction plot
g <- emmip(
  model,
  Sex ~ LightDark * DayFactor,
  CIs = TRUE,
  dodge = 0.15,
  size = 20,
  pbkrtest.limit = 30000
)

# Customize the plot
colors <- c("red", "blue")
final_plot <- g +
  theme_pubr() +  # Apply a clean publication-style theme
  scale_color_manual(values = colors) +  # Custom color palette
  theme(
    strip.text.x = element_text(size = 18),  # Increase facet labels size
    axis.title.x = element_blank(),  # Remove x-axis label
    axis.title.y = element_text(size = 20, face = "bold"),  # Update y-axis label size and style
    axis.text = element_text(size = 16),  # Increase axis labels size
    legend.title = element_text(size = 18, face = "bold"),  # Increase legend title size
    legend.text = element_text(size = 16),  # Increase legend text size
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray37'),  # Add dashed grid lines
    panel.grid.minor = element_blank()  # Remove minor grid lines for a cleaner look
  ) +
  labs(
    title = NULL,  # Remove the title
    x = NULL,  # Remove x-axis label
    y = "Velocity (au)",  # Update y-axis label
    color = "Sex"  # Legend title
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  # Add some space above and below data points for clarity

# Save updated plot
file_name <- paste0("None_WT_Sex_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Final Camus Paper Analysis",
  file_name
)
ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,  # Width in inches
  height = 8,  # Height in inches
  dpi = 600  # High DPI for better quality
)
print(final_plot)

# Generate emmeans for Sex x LightDark x DayFactor
emm_specs <- emmeans(model, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Define contrast vectors for Sex x LightDark x DayFactor
FD1 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 1
MD1 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Dark Day 1
FL1 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Light Day 1
ML1 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Light Day 1
FD2 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 2
MD2 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)  # Female Dark Day 2
FL2 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)  # Male Light Day 2
ML2 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)  # Female Light Day 2
FD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)  # Male Dark Day 3
MD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)  # Female Dark Day 3
FL3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)  # Male Light Day 3
ML3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)  # Female Light Day 3

# Specify contrasts for pairwise comparisons
post_hoc_c <- contrast(emm_specs, method = list(
  "FD1-MD1" = FD1 - MD1,  "FL1-ML1" = FL1 - ML1, 
  "FD2-MD2" = FD2 - MD2,  "FL2-ML2" = FL2 - ML2, 
  "FD3-MD3" = FD3 - MD3,  "FL3-ML3" = FL3 - ML3
), adjust = "sidak")

# Output post-hoc test results
post_hoc_c




