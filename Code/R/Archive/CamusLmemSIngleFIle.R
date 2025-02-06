library(lme4)
library(lmerTest) # For p values in lme4: Default type III. Need to install.package("lmerTest") after lme4 updates
library(emmeans)
library(ggplot2)
library(ggpubr) # for publication friendly graphics
library(dplyr)

setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

# Set contrasts if needed
options(contrasts = c("contr.sum", "contr.poly")) # Changes summary results, rather than ANOVA. needed for type III tests. https://rcompanion.org/rcompanion/d_04.html . # key to getting lmerTest::anova() and summary() to agree is to ensure that the global contrasts in R are changed by inputing. https://stats.stackexchange.com/questions/249884/conflicting-results-of-summary-and-anova-for-a-mixed-model-with-interactions

# Camus Injection Data Tall/Long Table
rm(list=ls())


### Genotype x Velocity
filename ="TableLmeForR-Saline-Genotype-Velocity.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Plot Restricted data
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Genotype * LightDark , col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Genotype * LightDark * Day, col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
# model_log <- lmer(RespLog ~ LightDark*Day + (1|MouseID), data = subdata)
model_log <- lmer(RespLog ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

model_log <- lmer(RespLog ~ LightDark*DayFactor + Genotype + Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

file_name <- paste0("Saline_Genotype_Velocity", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Check model fit diagnostics: Log much more normal
hist(residuals(model_log))
qqnorm(residuals(model_log))
plot(fitted(model_log), residuals(model_log))

### Plot model estimate results
emm_specs = emmeans(model_log, specs = ~(Genotype*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip( model_log, Genotype ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15,size =20, pbkrtest.limit = 30000
           ) 
colors = c("gray37", "red")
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
    color = "Genotype"  # Legend title
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  # Add some space above and below data points for clarity
ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   # Width in inches
  height = 8,   # Height in inches
  dpi = 600     # Set a high DPI for better quality
)
final_plot

### Posthoc tests
emm_specs = emmeans(model_log, specs = ~(Genotype*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
WD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
WD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
FD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
WL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
FL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
WD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
FD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
WL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
FL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "FD1-WD1" = FD1-WD1,  "FL1-WL1" = FL1-WL1, 
  "FD2-WD2" = FD2-WD2,  "FL2-WL2" = FL2-WL2, 
  "FD3-WD3" = FD3-WD3,  "FL3-WL3" = FL3-WL3
), adjust = "sidak")
post_hoc_c





### Genotype x Nesting
filename ="TableLmeForR-Saline-Genotype-Nesting.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
hist(alldata$Resp)

### Restrict data
subdata = alldata
# Plot Restricted data
hist(subdata$Resp)
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Genotype * LightDark * Day, col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.7)


### LMEM Model
# Not transformed
model <- lmer(Resp ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Genotype + Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

# Check model fit diagnostics
hist(residuals(model))
qqnorm(residuals(model))
plot(fitted(model), residuals(model))
# If analyze microarray data: would look similar to nest: floor & ceiling


# Define file name for saving the plot
file_name <- paste0("Saline_Genotype_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Genotype*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
# plot(emm_specs, comparisons = TRUE, by = "Genotype")
g = emmip(model, Genotype ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, width = 0.8, pbkrtest.limit = 30000)
colors = c("gray37", "red")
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
    y = "Nesting (au)",  # Update y-axis label to "Nesting (au)"
    color = "Genotype"  # Legend title
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))
final_plot

# Save the plot using ggsave
ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   # Width in inches
  height = 8,   # Height in inches
  dpi = 600     # Set a high DPI for better quality
)

### Posthoc tests
emm_specs = emmeans(model, specs = ~(Genotype*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
WD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
WD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
FD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
WL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
FL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
WD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
FD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
WL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
FL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "FD1-WD1" = FD1-WD1,  "FL1-WL1" = FL1-WL1, 
  "FD2-WD2" = FD2-WD2,  "FL2-WL2" = FL2-WL2, 
  "FD3-WD3" = FD3-WD3,  "FL3-WL3" = FL3-WL3
), adjust = "sidak")
post_hoc_c







### WT X LPS: Velocity
filename ="TableLmeForR-SalLPS-WT-Velocity.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Plot Restricted data
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Substance * LightDark * Day, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Substance * LightDark, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
# model_log <- lmer(RespLog ~ LightDark*Day + (1|MouseID), data = subdata)
model_log <- lmer(RespLog ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

# Save plot
file_name <- paste0("SalLPS_WT_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

### Plot model estimate results
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model_log, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000) 

colors = c("gray30", "green4")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Velocity (Log au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c





### WT X LPS: Nesting
filename ="TableLmeForR-SalLPS-WT-Nesting.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
hist(alldata$Resp)

### Restrict data
subdata = alldata
# Plot Restricted data
hist(subdata$Resp)
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Substance * LightDark * Day, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Substance * LightDark, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)


### LMEM Model
# Not transformed
model <- lmer(Resp ~ LightDark*Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

# Save plot
file_name <- paste0("SalLPS_WT_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)


### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("gray30", "green4")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Nesting (au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)


### Posthoc tests
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c







### 5xFAD LPS: Velocity
filename ="TableLmeForR-SalLPS-5xFAD-Velocity.txt"
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Plot Restricted data
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Substance * LightDark * Day, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Substance * LightDark, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
# model_log <- lmer(RespLog ~ LightDark*Day + (1|MouseID), data = subdata)
model_log <- lmer(RespLog ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

# Save plot
file_name <- paste0("SalLPS_5xFAD_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

### Plot model estimate results
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model_log, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000) 

colors = c("red3", "orange2")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Velocity (Log au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c






### 5xFAD LPS: Nesting
filename ="TableLmeForR-SalLPS-5xFAD-Nesting.txt"
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
hist(alldata$Resp)

### Restrict data
subdata = alldata
# Plot Restricted data
hist(subdata$Resp)
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Substance * LightDark * Day, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Substance * LightDark, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)


### LMEM Model
# Not transformed
model <- lmer(Resp ~ LightDark*Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

# Save plot
file_name <- paste0("SalLPS_5xFAD_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)


### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("red3", "orange2")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Nesting (au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)


### Posthoc tests
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c








### WT x Scopolamine: Velocity
filename ="TableLmeForR-SalScop-WT-Velocity.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalScop_WT_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Substance * LightDark * Day, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Substance * LightDark, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
# model_log <- lmer(RespLog ~ LightDark*Day + (1|MouseID), data = subdata)
model_log <- lmer(RespLog ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

### Plot model estimate results
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model_log, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("gray30", "blue3")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Velocity (Log au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c



### Scop: Nesting
filename ="TableLmeForR-SalScop-WT-Nesting.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)

target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
hist(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalScop_WT_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
hist(subdata$Resp)
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Substance * LightDark * Day, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Substance * LightDark, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)


### LMEM Model
# Not transformed
model <- lmer(Resp ~ LightDark*Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest


### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("gray30", "blue3")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Nesting (au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c




### 5xFAD Scop: Velocity
filename ="TableLmeForR-SalScop-5xFAD-Velocity.txt"
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalScop_5xFAD_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Substance * LightDark * Day, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Substance * LightDark, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
# model_log <- lmer(RespLog ~ LightDark*Day + (1|MouseID), data = subdata)
model_log <- lmer(RespLog ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

### Plot model estimate results
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model_log, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("red3", "purple")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Velocity (Log au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model_log, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c



### 5xFAD Scop: Nesting
filename ="TableLmeForR-SalScop-5xFAD-Nesting.txt"
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
hist(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalScop_5xFAD_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
hist(subdata$Resp)
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Substance * LightDark * Day, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Substance * LightDark, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)


### LMEM Model
# Not transformed
model <- lmer(Resp ~ LightDark*Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance + Substance:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest


### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model, Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("red3", "purple")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Nesting (au)",  
    color = "Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model, specs = ~(Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
SD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
SL1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
LL1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
SD2 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
LD2 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
SL2 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
LL2 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
SD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
LD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
SL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
LL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
post_hoc_c = contrast(emm_specs, method = list(
  "LD1-SD1" = LD1-SD1,  "LL1-SL1" = LL1-SL1, 
  "LD2-SD2" = LD2-SD2,  "LL2-SL2" = LL2-SL2, 
  "LD3-SD3" = LD3-SD3,  "LL3-SL3" = LL3-SL3
), adjust = "sidak")
post_hoc_c













#LPS Genotype 5xFAD interaction - Velocity 
filename ="TableLmeForR-SalLPS-Genotype-Velocity.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalLPS_Genotype_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Substance * LightDark * Day, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Genotype * LightDark * Day, col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Substance * Genotype *LightDark * DayFactor, 
        col=c("gray30", "green4","red3", "pink"), 
        data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
model_log <- lmer(RespLog ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance + Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

### Plot model estimate results
emm_specs = emmeans(model_log, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model_log, Genotype * Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = col=c("gray30", "red3","green4", "orange2")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Velocity (Log au)",  
    color = "Genotype * Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model_log, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
WSD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL1 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL1 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL1 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL1 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
WSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
FSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
WLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
FLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
WSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
FSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
WLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
FLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)

post_hoc_c = contrast(emm_specs, method = list(
  "FLD1-FSD1" = FLD1-FSD1,  "FLD1-WLD1" = FLD1-WLD1, "WLD1-WSD1" = WLD1-WSD1,
  "FLL1-FSL1" = FLL1-FSL1,  "FLL1-WLL1" = FLL1-WLL1, "WLL1-WSL1" = WLL1-WSL1,
  "FLD2-FSD2" = FLD2-FSD2,  "FLD2-WLD2" = FLD2-WLD2, "WLD2-WSD2" = WLD2-WSD2,
  "FLL2-FSL2" = FLL2-FSL2,  "FLL2-WLL2" = FLL2-WLL2, "WLD2-WSD2" = WLL2-WSL2,
  "FLD3-FSD3" = FLD3-FSD3,  "FLD3-WLD3" = FLD3-WLD3, "WLD3-WLS3" = WLD3-WSD3,
  "FLL3-FSL3" = FLL3-FSL3,  "FLL3-WLL3" = FLL3-WLL3, "WLD3-WSD3" = WLL3-WSL3
), adjust = "sidak")
post_hoc_c














#LPS Genotype 5xFAD interaction - Nesting


filename ="TableLmeForR-SalLPS-Genotype-Nesting.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalLPS_Genotype_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Substance * LightDark * Day, col=c("gray30", "green4", "gray70", "green1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Genotype * LightDark * Day, col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Substance * Genotype *LightDark * DayFactor, 
        col=c("gray30", "green4","red3", "pink"), 
        data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
model <- lmer(Resp ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance*Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance + Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model, Genotype * Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = col=c("gray30", "red3","green4", "orange2")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Nesting (au)",  
    color = "Genotype * Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

### Posthoc tests
emm_specs = emmeans(model, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
WSD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL1 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL1 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL1 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL1 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
WSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
FSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
WLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
FLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
WSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
FSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
WLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
FLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)

post_hoc_c = contrast(emm_specs, method = list(
  "FLD1-FSD1" = FLD1-FSD1,  "FLD1-WLD1" = FLD1-WLD1, "WLD1-WSD1" = WLD1-WSD1,
  "FLL1-FSL1" = FLL1-FSL1,  "FLL1-WLL1" = FLL1-WLL1, "WLL1-WSL1" = WLL1-WSL1,
  "FLD2-FSD2" = FLD2-FSD2,  "FLD2-WLD2" = FLD2-WLD2, "WLD2-WSD2" = WLD2-WSD2,
  "FLL2-FSL2" = FLL2-FSL2,  "FLL2-WLL2" = FLL2-WLL2, "WLD2-WSD2" = WLL2-WSL2,
  "FLD3-FSD3" = FLD3-FSD3,  "FLD3-WLD3" = FLD3-WLD3, "WLD3-WLS3" = WLD3-WSD3,
  "FLL3-FSL3" = FLL3-FSL3,  "FLL3-WLL3" = FLL3-WLL3, "WLD3-WSD3" = WLL3-WSL3
), adjust = "sidak")
post_hoc_c




#Scopolamine Genotype 5xFAD interaction - Velocity 

filename ="TableLmeForR-SalScop-Genotype-Velocity.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalScop_Genotype_Velocity_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
boxplot(RespLog ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(RespLog ~ Substance * LightDark * Day, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Genotype * LightDark * Day, col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(RespLog ~ Substance * Genotype *LightDark * DayFactor, 
        col=c("gray30", "blue1","red3", "purple"), 
        data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
model_log <- lmer(RespLog ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance + Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model_log) # Type III default from lmerTest

### Plot model estimate results
emm_specs = emmeans(model_log, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model_log, Genotype * Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = col=c("gray30", "blue1","red3", "purple")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Velocity (Log au)",  
    color = "Genotype * Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)

colors = col=c("gray30", "red3","blue1", "purple")
g + theme_pubr()  + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))


### Posthoc tests
emm_specs = emmeans(model_log, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
WSD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL1 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL1 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL1 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL1 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
WSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
FSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
WLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
FLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
WSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
FSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
WLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
FLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)

post_hoc_c = contrast(emm_specs, method = list(
  "FLD1-FSD1" = FLD1-FSD1,  "FLD1-WLD1" = FLD1-WLD1, "WLD1-WSD1" = WLD1-WSD1,
  "FLL1-FSL1" = FLL1-FSL1,  "FLL1-WLL1" = FLL1-WLL1, "WLL1-WSL1" = WLL1-WSL1,
  "FLD2-FSD2" = FLD2-FSD2,  "FLD2-WLD2" = FLD2-WLD2, "WLD2-WSD2" = WLD2-WSD2,
  "FLL2-FSL2" = FLL2-FSL2,  "FLL2-WLL2" = FLL2-WLL2, "WLD2-WSD2" = WLL2-WSL2,
  "FLD3-FSD3" = FLD3-FSD3,  "FLD3-WLD3" = FLD3-WLD3, "WLD3-WLS3" = WLD3-WSD3,
  "FLL3-FSL3" = FLL3-FSL3,  "FLL3-WLL3" = FLL3-WLL3, "WLD3-WSD3" = WLL3-WSL3
), adjust = "sidak")
post_hoc_c








#Scopolamine Genotype 5xFAD interaction - Nesting  

filename ="TableLmeForR-SalScop-Genotype-Nesting.txt"
print(filename)
alldata = read.csv(filename)

# Rename injections if needed
target = "LPS: Salmonella L5886"
alldata$Substance[alldata$Substance == target] = "LPS:Salmonella"
target = "LPS: E.Coli L2630"
alldata$Substance[alldata$Substance == target] = "LPS:Ecoli"

# Reorder Genotype so WT -> Other order for plotting
genotype = unique(alldata$Genotype)
if (sum(genotype == "WT")) {
  idx_wt = which(genotype == "WT")
  genotype = c(genotype[idx_wt],genotype[1:idx_wt-1],genotype[idx_wt+1:length(genotype)])
  genotype = genotype[!is.na(genotype)]
}
# Reorder substances so None -> Saline -> Other order for plotting. Sort in reverse order of final desired
substance = unique(alldata$Substance)
target = "Saline"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}
target = "None"
if (sum(substance == target)) {
  idx_sub = which(substance == target)
  substance = c(substance[idx_sub],substance[1:idx_sub-1],substance[idx_sub+1:length(substance)])
  substance = substance[!is.na(substance)]
}

# Preprocess data/convert to appropriate types/units
alldata <- within(alldata, {
  MouseID <- factor(MouseID)
  Sex <- factor(Sex, levels = c("F", "M"))
  Genotype <- factor(Genotype, levels = c("WT", "5xFAD"))
  Substance <- factor(Substance, levels = substance)
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, order=TRUE, levels = c("1", "2", "3"))
})

### Explore data
alldata$Resp = alldata$Value
alldata$RespLog = log10(alldata$Resp)

### Restrict data
subdata = alldata

# Save plot
file_name <- paste0("SalScop_Genotype_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Substance * LightDark * Day, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Genotype * LightDark * Day, col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Substance * Genotype *LightDark * DayFactor, 
        col=c("gray30", "red3","blue1", "purple"),
        data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
model <- lmer(Resp ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance + Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
g = emmip(model, Genotype * Substance ~ LightDark * DayFactor, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = col=c("gray30", "blue1","red3", "purple")
final_plot <- g + 
  theme_pubr() +  
  scale_color_manual(values = colors) +  
  theme(
    strip.text.x = element_text(size = 18),  
    axis.title.x = element_blank(),  
    axis.title.y = element_text(size = 20, face = "bold"),  
    axis.text = element_text(size = 16),  
    legend.title = element_text(size = 18, face = "bold"),  
    legend.text = element_text(size = 16),  
    panel.grid.major = element_line(size = 0.5, linetype = 'dashed', color = 'gray'),  
    panel.grid.minor = element_blank()  
  ) + 
  labs(
    title = NULL,  
    x = NULL,  
    y = "Nesting (au)",  
    color = "Genotype * Substance"  
  ) + 
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))  

ggsave(
  filename = output_path,
  plot = final_plot,
  device = "jpeg",
  width = 12,   
  height = 8,   
  dpi = 600     
)
colors = col=c("gray30", "red3","blue1", "purple")
g + theme_pubr()  + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))

### Posthoc tests
emm_specs = emmeans(model, specs = ~(Genotype*Substance*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
emm_specs
WSD1 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD1 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD1 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD1 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL1 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL1 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL1 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL1 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLD2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FSL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
WLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
FLL2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
WSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
FSD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
WLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
FLD3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
WSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
FSL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
WLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
FLL3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)

post_hoc_c = contrast(emm_specs, method = list(
  "FLD1-FSD1" = FLD1-FSD1,  "FLD1-WLD1" = FLD1-WLD1, "WLD1-WSD1" = WLD1-WSD1,
  "FLL1-FSL1" = FLL1-FSL1,  "FLL1-WLL1" = FLL1-WLL1, "WLL1-WSL1" = WLL1-WSL1,
  "FLD2-FSD2" = FLD2-FSD2,  "FLD2-WLD2" = FLD2-WLD2, "WLD2-WSD2" = WLD2-WSD2,
  "FLL2-FSL2" = FLL2-FSL2,  "FLL2-WLL2" = FLL2-WLL2, "WLD2-WSD2" = WLL2-WSL2,
  "FLD3-FSD3" = FLD3-FSD3,  "FLD3-WLD3" = FLD3-WLD3, "WLD3-WLS3" = WLD3-WSD3,
  "FLL3-FSL3" = FLL3-FSL3,  "FLL3-WLL3" = FLL3-WLL3, "WLD3-WSD3" = WLL3-WSL3
), adjust = "sidak")
post_hoc_c




