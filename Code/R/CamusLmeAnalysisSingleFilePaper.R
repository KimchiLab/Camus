dev.off()
rm(list = ls())

#Load necessary libraries
library(lme4)
library(lmerTest)  # For p-values in lme4 models
library(emmeans)
library(ggplot2)
library(ggpubr)  # For publication-friendly graphics
library(dplyr)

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
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Sex * LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Sex * LightDark * Day, col=c("red2", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)

boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Sex * LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Sex * LightDark * Day, col=c("red2", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)


# Linear Mixed-Effects Model
model_log <- lmer(Resp ~ Sex * LightDark * DayFactor + (1 | MouseID), data = subdata)
anova(model_log)  # Type III ANOVA

model <- lmer(Resp ~ Sex * LightDark * DayFactor + (1 | MouseID), data = subdata)
anova(model)  # Type III ANOVA

# Check model fit diagnostics
hist(residuals(model))
qqnorm(residuals(model))
plot(fitted(model), residuals(model))
hist(residuals(model_log))
qqnorm(residuals(model_log))
plot(fitted(model_log), residuals(model_log))

# Emmeans for interaction effects
# emm_specs <- emmeans(model_log, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs <- emmeans(model, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Interaction plot
g <- emmip(
  model_log,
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
    y = "Velocity (Log au)",  # Update y-axis label
    color = "Sex"  # Legend title
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  # Add some space above and below data points for clarity

# Save updated plot
file_name <- paste0("None_WT_Sex_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Final Camus Paper Analysis",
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
emm_specs <- emmeans(model_log, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Define contrast vectors for Sex x LightDark x DayFactor
MD1 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 1
FD1 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Dark Day 1
ML1 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Light Day 1
FL1 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Light Day 1
MD2 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 2
FD2 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)  # Female Dark Day 2
ML2 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)  # Male Light Day 2
FL2 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)  # Female Light Day 2
MD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)  # Male Dark Day 3
FD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)  # Female Dark Day 3
ML3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)  # Male Light Day 3
FL3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)  # Female Light Day 3

# Specify contrasts for pairwise comparisons
post_hoc_c <- contrast(emm_specs, method = list(
  "FD1-MD1" = FD1 - MD1,  "FL1-ML1" = FL1 - ML1, 
  "FD2-MD2" = FD2 - MD2,  "FL2-ML2" = FL2 - ML2, 
  "FD3-MD3" = FD3 - MD3,  "FL3-ML3" = FL3 - ML3
), adjust = "sidak")

# Output post-hoc test results
post_hoc_c




# FEEDING WT-NONE-SEX


# Load data
filename <- "TableLmeForR-None-WT-Feeding.txt"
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

boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Sex * LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Sex * LightDark * Day, col=c("red2", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)

# Linear Mixed-Effects Model
model_log <- lmer(RespLog ~ Sex * LightDark * DayFactor + (1 | MouseID), data = subdata)
anova(model_log)  # Type III ANOVA

# Check model fit diagnostics
hist(residuals(model_log))
qqnorm(residuals(model_log))
plot(fitted(model_log), residuals(model_log))

# Emmeans for interaction effects
emm_specs <- emmeans(model_log, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Interaction plot
g <- emmip(
  model_log,
  Sex ~ LightDark * DayFactor,
  CIs = TRUE,
  dodge = 0.15,
  size = 20,
  pbkrtest.limit = 30000
)

# Customize the plot
colors <- c("blue", "pink")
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
    y = "Feeding (Log au)",  # Update y-axis label
    color = "Sex"  # Legend title
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  # Add some space above and below data points for clarity

# Save updated plot
file_name <- paste0("None_WT_Sex_Feeding_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Final Camus Paper Analysis",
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
emm_specs <- emmeans(model_log, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Define contrast vectors for Sex x LightDark x DayFactor
MD1 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 1
FD1 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Dark Day 1
ML1 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Light Day 1
FL1 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Light Day 1
MD2 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 2
FD2 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)  # Female Dark Day 2
ML2 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)  # Male Light Day 2
FL2 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)  # Female Light Day 2
MD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)  # Male Dark Day 3
FD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)  # Female Dark Day 3
ML3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)  # Male Light Day 3
FL3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)  # Female Light Day 3

# Specify contrasts for pairwise comparisons
post_hoc_c <- contrast(emm_specs, method = list(
  "FD1-MD1" = FD1 - MD1,  "FL1-ML1" = FL1 - ML1, 
  "FD2-MD2" = FD2 - MD2,  "FL2-ML2" = FL2 - ML2, 
  "FD3-MD3" = FD3 - MD3,  "FL3-ML3" = FL3 - ML3
), adjust = "sidak")

# Output post-hoc test results
post_hoc_c







# DRINKING WT-NONE-SEX


# Load data
filename <- "TableLmeForR-None-WT-Drinking.txt"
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
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Sex * LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("red3", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Sex * LightDark * Day, col=c("red2", "blue", "pink", "lightblue"), data = subdata, notch=TRUE, cex.axis=0.5)

# Linear Mixed-Effects Model
model_log <- lmer(RespLog ~ Sex * LightDark * DayFactor + (1 | MouseID), data = subdata)
anova(model_log)  # Type III ANOVA

# Check model fit diagnostics
hist(residuals(model_log))
qqnorm(residuals(model_log))
plot(fitted(model_log), residuals(model_log))

# Emmeans for interaction effects
emm_specs <- emmeans(model_log, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Interaction plot
g <- emmip(
  model_log,
  Sex ~ LightDark * DayFactor,
  CIs = TRUE,
  dodge = 0.15,
  size = 20,
  pbkrtest.limit = 30000
)

# Customize the plot
colors <- c("blue", "pink")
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
    y = "Velocity (Log au)",  # Update y-axis label
    color = "Sex"  # Legend title
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  # Add some space above and below data points for clarity

# Save updated plot
file_name <- paste0("None_WT_Sex_Drinking_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Final Camus Paper Analysis",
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
emm_specs <- emmeans(model_log, specs = ~(Sex * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Define contrast vectors for Sex x LightDark x DayFactor
MD1 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 1
FD1 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Dark Day 1
ML1 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # Male Light Day 1
FL1 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)  # Female Light Day 1
MD2 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)  # Male Dark Day 2
FD2 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)  # Female Dark Day 2
ML2 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)  # Male Light Day 2
FL2 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)  # Female Light Day 2
MD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)  # Male Dark Day 3
FD3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)  # Female Dark Day 3
ML3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)  # Male Light Day 3
FL3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)  # Female Light Day 3

# Specify contrasts for pairwise comparisons
post_hoc_c <- contrast(emm_specs, method = list(
  "FD1-MD1" = FD1 - MD1,  "FL1-ML1" = FL1 - ML1, 
  "FD2-MD2" = FD2 - MD2,  "FL2-ML2" = FL2 - ML2, 
  "FD3-MD3" = FD3 - MD3,  "FL3-ML3" = FL3 - ML3
), adjust = "sidak")

# Output post-hoc test results
post_hoc_c






#NestletPresentMasked Age_bin WT None

# Load data
filename <- "TableLmeForR-None-WT-NestletPresentMasked.txt"
print(filename)
alldata <- read.csv(filename)

# Preprocess data
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  AgeBin <- factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo"))  # Adjusted levels
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, levels = c("1", "2", "3"))  # Ensured correct levels
})

# Restrict data to None sessions in WT Genotype
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT")

# Check for levels with no data
print(table(subdata$AgeBin, subdata$LightDark, subdata$DayFactor))

# Ensure factors have valid levels for modeling
subdata <- droplevels(subdata)

# Log-transform the response variable
subdata$Resp <- subdata$Value
subdata$RespLog <- log10(subdata$Resp)

# Visualization: LightDark x Day interaction
boxplot(Resp ~ LightDark * Day, 
        col = c("gray30", "gray70"), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.7, 
        main = "LightDark x Day Interaction",
        ylab = "Response (au)")

# Visualization: AgeBin x LightDark interaction
boxplot(Resp ~ AgeBin * LightDark, 
        col = c("red", "purple", "black"), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.5, 
        main = "AgeBin x LightDark Interaction",
        ylab = "Response (au)")

# Visualization: LightDark effect
boxplot(Resp ~ LightDark, 
        col = c("gray30", "gray70"), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.5, 
        main = "LightDark Effect",
        ylab = "Response (au)")

# Visualization: AgeBin x LightDark x Day interaction
boxplot(Resp ~ interaction(AgeBin, LightDark, DayFactor), 
        col = rep(c("red", "purple", "black","red", "purple", "black","red", "purple", "black"), each = 6), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.5, 
        main = "AgeBin x LightDark x Day Interaction",
        ylab = "Response (au)")

# Linear Mixed-Effects Model
tryCatch({
  model <- lmer(Resp ~ AgeBin * LightDark * DayFactor + (1 | MouseID), data = subdata)
  
  model_glmm <- glmer(Resp ~ AgeBin * LightDark * DayFactor + (1 | MouseID),
                      family = beta(link = "log"), data = subdata)
  summary(model_glmm)
  
  print(anova(model))  # Type III ANOVA
  print(anova(model_glmm))
}, error = function(e) {
  print("Error in model fitting:")
  print(e)
})

# Diagnostics
if (exists("model")) {
  hist(residuals(model), main = "Residuals", xlab = "Residuals")
  qqnorm(residuals(model))
  qqline(residuals(model))
  plot(fitted(model), residuals(model), main = "Fitted vs Residuals", xlab = "Fitted", ylab = "Residuals")
}

# Diagnostics model_glmm
if (exists("model_glmm")) {
  hist(residuals(model_glmm), main = "Residuals", xlab = "Residuals")
  qqnorm(residuals(model_glmm))
  qqline(residuals(model_glmm))
  plot(fitted(model_glmm), residuals(model_glmm), main = "Fitted vs Residuals", xlab = "Fitted", ylab = "Residuals")
}


# Emmeans for interaction effects
if (exists("model")) {
  emm_specs <- emmeans(model, specs = ~(AgeBin * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)
  
  # Interaction plot for AgeBin
  g <- emmip(
    emm_specs,
    AgeBin ~ LightDark * DayFactor,
    CIs = TRUE,
    dodge = 0.15,
    size = 1.5
  )
  
  # Customize the plot
  colors <- c("red", "purple", "black")
  final_plot <- g +
    theme_pubr() +
    scale_color_manual(values = colors, labels = c("0-6mo", "6-9mo", "9-17mo")) +
    theme(
      strip.text.x = element_text(size = 18),
      axis.title.x = element_blank(),
      axis.title.y = element_text(size = 20, face = "bold"),
      axis.text = element_text(size = 16),
      legend.title = element_text(size = 18, face = "bold"),
      legend.text = element_text(size = 16),
      panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray37'),
      panel.grid.minor = element_blank()
    ) +
    labs(
      title = NULL,
      x = NULL,
      y = "NestletPresenceMasked (au)",
      color = "Age Bin"
    ) +
    scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))
  
  # Save updated plot
  file_name <- paste0("None_WT_AgeBin_NestletPresentMasked_", Sys.Date(), ".jpeg")
  output_path <- file.path(
    "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Final Camus Paper Analysis",
    file_name
  )
  ggsave(
    filename = output_path,
    plot = final_plot,
    device = "jpeg",
    width = 12,
    height = 8,
    dpi = 600
  )
  print(final_plot)
}



# Generate emmeans for AgeBin x LightDark x DayFactor
emm_specs <- emmeans(model, specs = ~(AgeBin * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Define contrast vectors for AgeBin x LightDark x DayFactor (3 AgeBins x 2 LightDark x 3 Days)
AB1D1 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Dark Day 1
AB2D1 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Dark Day 1
AB3D1 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin3 Dark Day 1
AB1L1 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Light Day 1
AB2L1 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Light Day 1
AB3L1 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin3 Light Day 1
AB1D2 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Dark Day 2
AB2D2 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Dark Day 2
AB3D2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin3 Dark Day 2
AB1L2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Light Day 2
AB2L2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Light Day 2
AB3L2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)  # AgeBin3 Light Day 2
AB1D3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)  # AgeBin1 Dark Day 3
AB2D3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)  # AgeBin2 Dark Day 3
AB3D3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)  # AgeBin3 Dark Day 3
AB1L3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)  # AgeBin1 Light Day 3
AB2L3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)  # AgeBin2 Light Day 3
AB3L3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)  # AgeBin3 Light Day 3

# Specify contrasts for pairwise comparisons
post_hoc_c <- contrast(emm_specs, method = list(
  "AB2D1-AB1D1" = AB2D1 - AB1D1, "AB3D1-AB2D1" = AB3D1 - AB2D1, 
  "AB1L1-AB1D1" = AB1L1 - AB1D1, "AB2L1-AB2D1" = AB2L1 - AB2D1, 
  "AB3L1-AB3D1" = AB3L1 - AB3D1, "AB1D2-AB1D1" = AB1D2 - AB1D1, 
  "AB2D2-AB2D1" = AB2D2 - AB2D1, "AB3D2-AB3D1" = AB3D2 - AB3D1, 
  "AB1L2-AB1D2" = AB1L2 - AB1D2, "AB2L2-AB2D2" = AB2L2 - AB2D2, 
  "AB3L2-AB3D2" = AB3L2 - AB3D2, "AB1D3-AB1D2" = AB1D3 - AB1D2, 
  "AB2D3-AB2D2" = AB2D3 - AB2D2, "AB3D3-AB3D2" = AB3D3 - AB3D2, 
  "AB1L3-AB1D3" = AB1L3 - AB1D3, "AB2L3-AB2D3" = AB2L3 - AB2D3, 
  "AB3L3-AB3D3" = AB3L3 - AB3D3
), adjust = "sidak")

# Output post-hoc test results
print(post_hoc_c)










#NestLikelihood None WT AgeBin

## Load data
filename <- "TableLmeForR-None-WT-NestLikelihood.txt"
print(filename)
alldata <- read.csv(filename)

# Preprocess data
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  AgeBin <- factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo"))  # Adjusted levels
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, levels = c("1", "2", "3"))  # Ensured correct levels
})

# Restrict data to None sessions in WT Genotype
subdata <- alldata %>%
  filter(Substance == "None" & Genotype == "WT")

# Check for levels with no data
print(table(subdata$AgeBin, subdata$LightDark, subdata$DayFactor))

# Ensure factors have valid levels for modeling
subdata <- droplevels(subdata)

# Log-transform the response variable
subdata$Resp <- subdata$Value
subdata$RespLog <- log10(subdata$Resp)

# Visualization: LightDark x Day interaction
boxplot(Resp ~ LightDark * Day, 
        col = c("gray30", "gray70"), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.7, 
        main = "LightDark x Day Interaction",
        ylab = "Response (au)")

# Visualization: AgeBin x LightDark interaction
boxplot(Resp ~ AgeBin * LightDark, 
        col = c("red", "purple", "black"), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.5, 
        main = "AgeBin x LightDark Interaction",
        ylab = "Response (au)")

# Visualization: LightDark effect
boxplot(Resp ~ LightDark, 
        col = c("gray30", "gray70"), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.5, 
        main = "LightDark Effect",
        ylab = "Response (au)")

# Visualization: AgeBin x LightDark x Day interaction
boxplot(Resp ~ interaction(AgeBin, LightDark, DayFactor), 
        col = rep(c("red", "purple", "black","red", "purple", "black","red", "purple", "black"), each = 6), 
        data = subdata, 
        notch = FALSE, 
        cex.axis = 0.5, 
        main = "AgeBin x LightDark x Day Interaction",
        ylab = "Response (au)")

# Linear Mixed-Effects Model
tryCatch({
  model <- lmer(Resp ~ AgeBin * LightDark * DayFactor + (1 | MouseID), data = subdata)
  print(anova(model))  # Type III ANOVA
}, error = function(e) {
  print("Error in model fitting:")
  print(e)
})

# Diagnostics
if (exists("model")) {
  hist(residuals(model), main = "Residuals", xlab = "Residuals")
  qqnorm(residuals(model))
  qqline(residuals(model))
  plot(fitted(model), residuals(model), main = "Fitted vs Residuals", xlab = "Fitted", ylab = "Residuals")
}

# Emmeans for interaction effects
if (exists("model")) {
  emm_specs <- emmeans(model, specs = ~(AgeBin * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)
  
  # Interaction plot for AgeBin
  g <- emmip(
    emm_specs,
    AgeBin ~ LightDark * DayFactor,
    CIs = TRUE,
    dodge = 0.15,
    size = 1.5
  )
  
  # Customize the plot
  colors <- c("red", "purple", "black")
  final_plot <- g +
    theme_pubr() +
    scale_color_manual(values = colors, labels = c("0-6mo", "6-9mo", "9-17mo")) +
    theme(
      strip.text.x = element_text(size = 18),
      axis.title.x = element_blank(),
      axis.title.y = element_text(size = 20, face = "bold"),
      axis.text = element_text(size = 16),
      legend.title = element_text(size = 18, face = "bold"),
      legend.text = element_text(size = 16),
      panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray37'),
      panel.grid.minor = element_blank()
    ) +
    labs(
      title = NULL,
      x = NULL,
      y = "NestLikelihood (au)",
      color = "Age Bin"
    ) +
    scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))
  
  # Save updated plot
  file_name <- paste0("None_WT_AgeBin_NestLikelihood_", Sys.Date(), ".jpeg")
  output_path <- file.path(
    "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Final Camus Paper Analysis",
    file_name
  )
  ggsave(
    filename = output_path,
    plot = final_plot,
    device = "jpeg",
    width = 12,
    height = 8,
    dpi = 600
  )
  print(final_plot)
}



# Generate emmeans for AgeBin x LightDark x DayFactor
emm_specs <- emmeans(model, specs = ~(AgeBin * LightDark * DayFactor), type = "response", pbkrtest.limit = 30000)

# Define contrast vectors for AgeBin x LightDark x DayFactor (3 AgeBins x 2 LightDark x 3 Days)
AB1D1 <- c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Dark Day 1
AB2D1 <- c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Dark Day 1
AB3D1 <- c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin3 Dark Day 1
AB1L1 <- c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Light Day 1
AB2L1 <- c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Light Day 1
AB3L1 <- c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin3 Light Day 1
AB1D2 <- c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Dark Day 2
AB2D2 <- c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Dark Day 2
AB3D2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin3 Dark Day 2
AB1L2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)  # AgeBin1 Light Day 2
AB2L2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)  # AgeBin2 Light Day 2
AB3L2 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)  # AgeBin3 Light Day 2
AB1D3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)  # AgeBin1 Dark Day 3
AB2D3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)  # AgeBin2 Dark Day 3
AB3D3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)  # AgeBin3 Dark Day 3
AB1L3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)  # AgeBin1 Light Day 3
AB2L3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)  # AgeBin2 Light Day 3
AB3L3 <- c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)  # AgeBin3 Light Day 3

# Specify contrasts for pairwise comparisons
post_hoc_c <- contrast(emm_specs, method = list(
  "AB2D1-AB1D1" = AB2D1 - AB1D1, "AB3D1-AB2D1" = AB3D1 - AB2D1, 
  "AB1L1-AB1D1" = AB1L1 - AB1D1, "AB2L1-AB2D1" = AB2L1 - AB2D1, 
  "AB3L1-AB3D1" = AB3L1 - AB3D1, "AB1D2-AB1D1" = AB1D2 - AB1D1, 
  "AB2D2-AB2D1" = AB2D2 - AB2D1, "AB3D2-AB3D1" = AB3D2 - AB3D1, 
  "AB1L2-AB1D2" = AB1L2 - AB1D2, "AB2L2-AB2D2" = AB2L2 - AB2D2, 
  "AB3L2-AB3D2" = AB3L2 - AB3D2, "AB1D3-AB1D2" = AB1D3 - AB1D2, 
  "AB2D3-AB2D2" = AB2D3 - AB2D2, "AB3D3-AB3D2" = AB3D3 - AB3D2, 
  "AB1L3-AB1D3" = AB1L3 - AB1D3, "AB2L3-AB2D3" = AB2L3 - AB2D3, 
  "AB3L3-AB3D3" = AB3L3 - AB3D3
), adjust = "sidak")

# Output post-hoc test results
print(post_hoc_c)

