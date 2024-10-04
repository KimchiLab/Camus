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


### Velocity
filename ="TableLmeForR-Saline-Genotype-Velocity.txt"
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
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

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





### Nesting
filename ="TableLmeForR-Saline-Genotype-Nesting.txt"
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

model <- lmer(Resp ~ LightDark*DayFactor + Genotype + Genotype:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Genotype + Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

# Define file name for saving the plot
file_name <- paste0("Saline_Genotype_Nesting_", Sys.Date(), ".jpeg")
output_path <- file.path(
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

### Plot model estimate results
emm_specs = emmeans(model, specs = ~(Genotype*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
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






### LPS: Velocity
filename ="TableLmeForR-SalLPS-WT-Velocity.txt"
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
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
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






### LPS: Nesting
filename ="TableLmeForR-SalLPS-WT-Nesting.txt"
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
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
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








### Scop: Velocity
filename ="TableLmeForR-SalScop-WT-Velocity.txt"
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
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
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

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance*Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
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
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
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
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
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

model_log <- lmer(RespLog ~ LightDark*DayFactor + Substance*Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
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
  "\\\\fsmresfiles\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\Fig\\SfnDeliriumPosterFigures2024", 
  file_name
)

# Plot Restricted data
boxplot(Resp ~ LightDark * Day, col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.7)
boxplot(Resp ~ Substance * LightDark * Day, col=c("gray30", "blue4", "gray70", "blue1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Genotype * LightDark * Day, col=c("gray30", "red3", "gray70", "red1"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ LightDark , col=c("gray30", "gray70"), data = subdata, notch=TRUE, cex.axis=0.5)
boxplot(Resp ~ Substance * Genotype *LightDark * DayFactor, 
        colors = col=c("gray30", "red3","blue1", "purple")
        data = subdata, notch=TRUE, cex.axis=0.5)

### LMEM Model
model <- lmer(Resp ~ LightDark*DayFactor + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*DayFactor + Substance*Genotype + Substance:Genotype:LightDark:DayFactor + (1|MouseID), data = subdata)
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




### Prior code

# Check model fit diagnostics: Log much more normal
plot(fitted(model_log), residuals(model_log))
hist(residuals(model_log))
qqnorm(residuals(model_log))


# Not transformed
model <- lmer(Resp ~ LightDark*Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*Day + Genotype + Genotype:LightDark:Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

# Check model fit diagnostics: Log much more normal
plot(fitted(model), residuals(model))
hist(residuals(model))
qqnorm(residuals(model))







### Prior code

# Check model fit diagnostics: Log much more normal
plot(fitted(model_log), residuals(model_log))
hist(residuals(model_log))
qqnorm(residuals(model_log))


# Not transformed
model <- lmer(Resp ~ LightDark*Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

model <- lmer(Resp ~ LightDark*Day + Genotype + Genotype:LightDark:Day + (1|MouseID), data = subdata)
anova(model) # Type III default from lmerTest

# Check model fit diagnostics: Log much more normal
plot(fitted(model), residuals(model))
hist(residuals(model))
qqnorm(residuals(model))


## Plotting functions and post-hoc tests

### Plot results
# emm_specs = emmeans(model_log, specs = ~(Sex*Genotype*Substance), type = "response", pbkrtest.limit = 30000)
# emm_specs = emmeans(model_log, specs = ~(Substance*DurMin), type = "response", pbkrtest.limit = 30000)
# emm_specs = emmeans(model_log, specs = ~(Sex*LightDark), type = "response", pbkrtest.limit = 30000)
# emm_specs = emmeans(model_log, specs = ~(Sex*LightDark), type = "response", pbkrtest.limit = 30000)
emm_specs = emmeans(model_log, specs = ~(Genotype*LightDark*DayFactor), type = "response", pbkrtest.limit = 30000)
# plot(emm_specs)
# plot(emm_specs, comparisons = TRUE, by = "Substance")
# plot(emm_specs, comparisons = TRUE, by = "Genotype")
plot(emm_specs, comparisons = TRUE, by = "LightDark")

g = emmip(model_log, Day ~ LightDark * Genotype, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("red", "blue", "brown", "pink")
# g = emmip(model_log, ~ Substance * DurMin, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
# g = emmip(model_log, Substance ~ Genotype * Sex, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
# g = emmip(model_log, Genotype ~ Substance, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
g = emmip(model_log, Genotype ~ Sex * LightDark, CIs = TRUE, dodge = 0.15, pbkrtest.limit = 30000)
colors = c("black", "purple")
g + theme_pubr()  + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))

# colors = c("#377EB8", "#984EA3")
# g = emmip(model, Wave ~ Fiber, CIs = TRUE, dodge = 0.2, xlab = "Region", ylab = "Linear Mixed Effects Model Transient Rate (/sec)", tlab = "Wavelength", CIarg = list(lwd=1, alpha=0.75))
# # g + theme_bw() + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))
# g + theme_pubr() + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))

# Post-hoc tests:
# emm_specs = emmeans(model_log, specs = ~(Sex*LightDark), type = "response", pbkrtest.limit = 25000)
emm_specs = emmeans(model_log, specs = ~(Genotype*LightDark*DayFactor), type = "response", pbkrtest.limit = 25000)
plot(emm_specs)
emm_specs
# FD = c(1, 0, 0, 0)
# MD = c(0, 1, 0, 0)
# FL = c(0, 0, 1, 0)
# ML = c(0, 0, 0, 1)

# FD = c(1, 0, 0, 0)
# WD = c(0, 1, 0, 0)
# FL = c(0, 0, 1, 0)
# WL = c(0, 0, 0, 1)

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
post_hoc_c = contrast(emm_specs, method = list("FL1-WL1" = FL1-WL1, "FL2-WL2" = FL2-WL2, "FL3-WL3" = FL3-WL3
), adjust = "sidak")
post_hoc_c


FDW = c(1, 0, 0, 0, 0, 0, 0, 0)
MDW = c(0, 1, 0, 0, 0, 0, 0, 0)
FLW = c(0, 0, 1, 0, 0, 0, 0, 0)
MLW = c(0, 0, 0, 1, 0, 0, 0, 0)
FD5 = c(0, 0, 0, 0, 1, 0, 0, 0)
MD5 = c(0, 0, 0, 0, 0, 1, 0, 0)
FL5 = c(0, 0, 0, 0, 0, 0, 1, 0)
ML5 = c(0, 0, 0, 0, 0, 0, 0, 1)
FDW_FLW = c(1, 0, -1, 0, 0, 0, 0, 0)
MDW_MLW = c(0, 1, 0, -1, 0, 0, 0, 0)
FD5_FL5 = c(0, 0, 0, 0, 1, 0, -1, 0)
MD5_ML5 = c(0, 0, 0, 0, 0, 1, 0, -1)
post_hoc_c = contrast(emm_specs, method = list("FDW-FLW" = FDW-FLW, "MDW-MLW" = MDW-MLW,
                                               "FDW-MDW" = FDW-MDW, "FLW-MLW" = FLW-MLW, 
                                               "FDW_FLW-MDW_MLW" = FDW_FLW-MDW_MLW,
                                               "FD5-F5L" = FD5-FL5, "MD5-ML5" = MD5-ML5,
                                               "FD5-MD5" = FD5-MD5, "FL5-ML5" = FL5-ML5, 
                                               "FD5_FL5-MD5_ML5" = FD5_FL5-MD5_ML5), adjust = "sidak")
post_hoc_c







# ### Prior code
# 
# g = emmip(model, Wave ~ Fiber, CIs = TRUE, dodge = 0.2, xlab = "Region", ylab = "Linear Mixed Effects Model Transient Rate (/sec)", tlab = "Wavelength", CIarg = list(lwd=1, alpha=0.75))
# # g + theme_bw() + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))
# g + theme_pubr() + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))
# # g_pts = ggplot(data = mydata, mapping = aes(x=Fiber:Wave, y=TransientRate, color=Wave)) + geom_point(size=2) + theme_bw() + scale_color_manual(values=colors)
# # g_pts + theme_pubr()
# 
# file_fig_prefix = paste0(file_prefix, "-", str_resp)
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# # Post-hoc tests:
# emm_specs = emmeans(model, specs = ~(Fiber*Wave), type = "response", pbkrtest.limit = 25000)
# plot(emm_specs)
# plot(emm_specs, comparisons = TRUE, by = "Fiber")
# plot(emm_specs, comparisons = TRUE, by = "Wave")
# emm_specs
# AS = c(1, 0, 0, 0, 0, 0, 0, 0)
# VS = c(0, 1, 0, 0, 0, 0, 0, 0)
# PS = c(0, 0, 1, 0, 0, 0, 0, 0)
# HS = c(0, 0, 0, 1, 0, 0, 0, 0)
# AR = c(0, 0, 0, 0, 1, 0, 0, 0)
# VR = c(0, 0, 0, 0, 0, 1, 0, 0)
# PR = c(0, 0, 0, 0, 0, 0, 1, 0)
# HR = c(0, 0, 0, 0, 0, 0, 0, 1)
# 
# post_hoc_c = contrast(emm_specs, method = list("AS-AR" = AS-AR, "VS-VR" = VS-VR, "PS-PR" = PS-PR, "HS-HR" = HS-HR,
#                                                "AS-VS" = AS-VS, "AS-PS" = AS-PS, "AS-HS" = AS-HS,
#                                                "VS-PS" = VS-PS, "VS-HS" = VS-HS, "PS-HS" = PS-HS), adjust = "sidak")
# post_hoc_c
# 
# file_temp <- file(paste0("PostHoc-", str_resp, ".txt"), open = "w+")
# sink(file_temp)
# post_hoc_c
# sink()
# closeAllConnections()
# 
# 
# 
# 
# ### LMEM Model: Specific
# str_resp = 'TransientDur'
# model <- lmer(TransientDur ~ Fiber * Wave + (1|ID), data = mydata)
# anova(model) # Type III default from lmerTest
# 
# # Plot results: Panel = area, x axis = stimulus intensity, colors= stimulus type
# colors = c("#377EB8", "#984EA3")
# g = emmip(model, Wave ~ Fiber, CIs = TRUE, dodge = 0.2, xlab = "Region", ylab = "Linear Mixed Effects Model Transient Rate (/sec)", tlab = "Wavelength", CIarg = list(lwd=1, alpha=0.75))
# # g + theme_bw() + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))
# g + theme_pubr() + scale_color_manual(values=colors) + theme(strip.text.x = element_text(size=18))
# # g_pts = ggplot(data = mydata, mapping = aes(x=Fiber:Wave, y=TransientRate, color=Wave)) + geom_point(size=2) + theme_bw() + scale_color_manual(values=colors)
# # g_pts + theme_pubr()
# 
# file_fig_prefix = paste0(file_prefix, "-", str_resp)
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# # Post-hoc tests:
# emm_specs = emmeans(model, specs = ~(Fiber*Wave), type = "response", pbkrtest.limit = 25000)
# plot(emm_specs)
# plot(emm_specs, comparisons = TRUE, by = "Fiber")
# plot(emm_specs, comparisons = TRUE, by = "Wave")
# emm_specs
# AS = c(1, 0, 0, 0, 0, 0, 0, 0)
# VS = c(0, 1, 0, 0, 0, 0, 0, 0)
# PS = c(0, 0, 1, 0, 0, 0, 0, 0)
# HS = c(0, 0, 0, 1, 0, 0, 0, 0)
# AR = c(0, 0, 0, 0, 1, 0, 0, 0)
# VR = c(0, 0, 0, 0, 0, 1, 0, 0)
# PR = c(0, 0, 0, 0, 0, 0, 1, 0)
# HR = c(0, 0, 0, 0, 0, 0, 0, 1)
# 
# post_hoc_c = contrast(emm_specs, method = list("AS-AR" = AS-AR, "VS-VR" = VS-VR, "PS-PR" = PS-PR, "HS-HR" = HS-HR,
#                                                "AS-VS" = AS-VS, "AS-PS" = AS-PS, "AS-HS" = AS-HS,
#                                                "VS-PS" = VS-PS, "VS-HS" = VS-HS, "PS-HS" = PS-HS), adjust = "sidak")
# post_hoc_c
# 
# file_temp <- file(paste0("PostHoc-", str_resp, ".txt"), open = "w+")
# sink(file_temp)
# post_hoc_c
# sink()
# closeAllConnections()
# 
# 
# 
# 
# 
# # Photometry data: PassiveStim TonesRipplesGratings ------------------------
# rm(list=ls())
# filename ="tbl_lme_PassiveStimTonesRippleGratingInclusive.txt"
# file_prefix = substr(filename, 0, nchar(filename)-4);
# load(file = paste0(file_prefix, ".Rdata"))
# mydata = read.csv(filename)
# 
# # Preprocess data/convert to appropriate types/units
# mydata$Resp_Diff = mydata$Resp_Diff * 100 # Convert to percent from DF/F
# mydata$ID = factor(mydata$ID)
# mydata$idx_level[mydata$str_type=="Silent"]= 0
# mydata$idx_level = factor(mydata$idx_level, order=TRUE, levels=c(0, 1, 2, 3))
# # Set non-ordinal order of factors for display
# mydata$FiberName = factor(mydata$FiberName, levels = c("AC", "VC", "PFC", "Hippo"))
# mydata$str_type = factor(mydata$str_type, levels = c("Silent", "AudRipple", "Tones", "VisGrating"))
# mydata$stim_id = factor(mydata$stim_id)
# 
# ### LMEM Model
# model <- lmer(Resp_Diff ~ str_type:idx_level:FiberName 
#               + str_type:FiberName
#               + FiberName + str_type + str_type:idx_level 
#               + (1|ID) + (1|stim_id), data = mydata)
# # + (1|ID/FiberName) + (1|stim_id), data = mydata) # Get error boundary (singular) fit: see ?isSingular
# # summary(model)
# anova(model) # Type III default from lmerTest
# 
# # Plot results: Panel = area, x axis = stimulus intensity, colors= stimulus type
# colors = c("#999999", "#E31A1C", "#D95F02", "#377EB8")
# g = emmip(model, str_type ~ idx_level | FiberName, CIs = TRUE, dodge = 0.4, xlab = "Stimulus Intensity Levels", ylab = "Linear Mixed Effects Model DF/F %", tlab = "Stimulus Types", CIarg = list(lwd=1, alpha=0.75))
# g + facet_wrap(FiberName ~ 1 | idx_level, nrow = 1) + 
#   theme_bw() + scale_color_manual(values=colors)+ 
#   theme(strip.text.x = element_text(size=18))
# file_fig_prefix = paste0(file_prefix, "-PanelArea")
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# # Plot results: Panel = Stimulus, x axis = stimulus intensity, colors = Area
# colors = c("#4daf4a", "#377eb8", "#984ea3", "#f781bf")
# g = emmip(model, FiberName ~ idx_level | str_type, CIs = TRUE, dodge = 0.4, xlab = "Stimulus Intensity Levels", ylab = "Linear Mixed Effects Model DF/F %", tlab = "Areas", CIarg = list(lwd=1, alpha = 0.75))
# g + facet_wrap(str_type ~ 1 | idx_level, nrow = 1) +
#   theme_bw() + scale_color_manual(values=colors)+
#   theme(strip.text.x = element_text(size=18))
# file_fig_prefix = paste0(file_prefix, "-PanelStim")
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# 
# # Post-hoc tests: Long to run = 1 hour
# tic("emmeans")
# emm_specs = emmeans(model, specs = ~(FiberName:idx_level:str_type), type = "response", pbkrtest.limit = 25000)
# toc() # 3017.66 sec elapsed
# 
# plot(emm_specs)
# plot(emm_specs, comparisons = TRUE, by = "FiberName")
# plot(emm_specs, comparisons = TRUE, by = "str_type")
# emm_specs
# # contrast(emm_specs, method = "pairwise", adjust = "none")
# AS0 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS0 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS0 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS0 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AS1 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS1 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS1 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS1 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AT0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VT0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PT0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HT0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AT1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VT1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PT1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HT1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AT2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VT2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PT2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HT2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AT3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VT3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PT3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HT3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
# AV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
# VV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
# PV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
# HV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
# AV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
# VV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
# PV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
# HV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
# 
# contrast(emm_specs, method = list("AA3-AS0" = AA3-AS0, "AA2-AS0" = AA2-AS0, "AA1-AS0" = AA1-AS0,
#                                   "AT3-AS0" = AT3-AS0, "AT2-AS0" = AT2-AS0, "AT1-AS0" = AT1-AS0,
#                                   "AV3-AS0" = AV3-AS0, "AV2-AS0" = AV2-AS0, "AV1-AS0" = AV1-AS0,
#                                   "VA3-VS0" = VA3-VS0, "VA2-VS0" = VA2-VS0, "VA1-VS0" = VA1-VS0,
#                                   "VT3-VS0" = VT3-VS0, "VT2-VS0" = VT2-VS0, "VT1-VS0" = VT1-VS0,
#                                   "VV3-VS0" = VV3-VS0, "VV2-VS0" = VV2-VS0, "VV1-VS0" = VV1-VS0,
#                                   "PA3-PS0" = PA3-PS0, "PA2-PS0" = PA2-PS0, "PA1-PS0" = PA1-PS0, 
#                                   "PT3-PS0" = PT3-PS0, "PT2-PS0" = PT2-PS0, "PT1-PS0" = PT1-PS0, 
#                                   "PV3-PS0" = PV3-PS0, "PV2-PS0" = PV2-PS0, "PV1-PS0" = PV1-PS0,
#                                   "HA3-HS0" = HA3-HS0, "HA2-HS0" = HA2-HS0, "HA1-HS0" = HA1-HS0, 
#                                   "HT3-HS0" = HT3-HS0, "HT2-HS0" = HT2-HS0, "HT1-HS0" = HT1-HS0, 
#                                   "HV3-HS0" = HV3-HS0, "HV2-HS0" = HV2-HS0, "HV1-HS0" = HV1-HS0), adjust = "sidak")
# 
# contrast(emm_specs, method = list("AA3-VA3" = AA3-VA3, "AA2-VA2" = AA2-VA2, "AA1-VA1" = AA1-VA1,
#                                   "AT3-VT3" = AT3-VT3, "AT2-VT2" = AT2-VT2, "AT1-VT1" = AT1-VT1,
#                                   "AV3-VV3" = AV3-VV3, "AV2-VV2" = AV2-VV2, "AV1-VV1" = AV1-VV1,
#                                   "AA3-PA3" = AA3-PA3, "AA2-PA2" = AA2-PA2, "AA1-PA1" = AA1-PA1,
#                                   "AT3-PT3" = AT3-PT3, "AT2-PT2" = AT2-PT2, "AT1-PT1" = AT1-PT1,
#                                   "AV3-PV3" = AV3-PV3, "AV2-PV2" = AV2-PV2, "AV1-PV1" = AV1-PV1,
#                                   "AA3-HA3" = AA3-HA3, "AA2-HA2" = AA2-HA2, "AA1-HA1" = AA1-HA1, 
#                                   "AT3-HT3" = AT3-HT3, "AT2-HT2" = AT2-HT2, "AT1-HT1" = AT1-HT1, 
#                                   "AV3-HV3" = AV3-HV3, "AV2-HV2" = AV2-HV2, "AV1-HV1" = AV1-HV1, 
#                                   "VA3-PA3" = VA3-PA3, "VA2-PA2" = VA2-PA2, "VA1-PA1" = VA1-PA1,
#                                   "VT3-PT3" = VT3-PT3, "VT2-PT2" = VT2-PT2, "VT1-PT1" = VT1-PT1,
#                                   "VV3-PV3" = VV3-PV3, "VV2-PV2" = VV2-PV2, "VV1-PV1" = VV1-PV1,
#                                   "VA3-HA3" = VA3-HA3, "VA2-HA2" = VA2-HA2, "VA1-HA1" = VA1-HA1, 
#                                   "VT3-HT3" = VT3-HT3, "VT2-HT2" = VT2-HT2, "VT1-HT1" = VT1-HT1, 
#                                   "VV3-HV3" = VV3-HV3, "VV2-HV2" = VV2-HV2, "VV1-HV1" = VV1-HV1, 
#                                   "PA3-HA3" = PA3-HA3, "PA2-HA2" = PA2-HA2, "PA1-HA1" = PA1-HA1, 
#                                   "PT3-HT3" = PT3-HT3, "PT2-HT2" = PT2-HT2, "PT1-HT1" = PT1-HT1, 
#                                   "PV3-HV3" = PV3-HV3, "PV2-HV2" = PV2-HV2, "PV1-HV1" = PV1-HV1, 
#                                   "AS0-VS0" = AS0-VS0, "AS0-PS0" = AS0-PS0, "AS0-HS0" = AS0-HS0, 
#                                   "VS0-PS0" = VS0-PS0, "VS0-HS0" = VS0-HS0, "PS0-HS0" = PS0-HS0), adjust = "sidak")
# 
# # Save data
# save.image(file = paste0(file_prefix, ".Rdata"))
# 
# 
# 
# # Photometry data: PassiveStim RipplesGratingsReward ------------------------
# rm(list=ls())
# filename ="tbl_lme_PassiveStim.txt"
# file_prefix = substr(filename, 0, nchar(filename)-4);
# load(file = paste0(file_prefix, ".Rdata"))
# mydata = read.csv(filename)
# 
# # Preprocess data/convert to appropriate types/units
# mydata$Resp_Diff = mydata$Resp_Diff * 100 # Convert to percent from DF/F
# mydata$ID = factor(mydata$ID)
# mydata$idx_level[mydata$str_type=="Silent"]= 0
# mydata$idx_level[mydata$str_type=="Reward"]= max(mydata$idx_level)
# mydata$idx_level = factor(mydata$idx_level, order=TRUE, levels=c(0, 1, 2, 3))
# # Set non-ordinal order of factors for display
# mydata$FiberName = factor(mydata$FiberName, levels = c("AC", "VC", "PFC", "Hippo"))
# mydata$str_type = factor(mydata$str_type, levels = c("Silent", "AudRipple", "VisGrating", "Reward"))
# mydata$stim_id = factor(mydata$stim_id)
# 
# ### LMEM Model
# model <- lmer(Resp_Diff ~ str_type:idx_level:FiberName 
#               + str_type:FiberName
#               + FiberName + str_type + str_type:idx_level 
#               # + (1|ID), data = mydata) # Still singular, would need to remove stim_id too
#               + (1|ID) + (1|stim_id), data = mydata) # Still singular, would need to remove stim_id too
# # + (1|ID/FiberName) + (1|stim_id), data = mydata) # Get error boundary (singular) fit: see ?isSingular
# # summary(model)
# anova(model) # Type III default from lmerTest
# 
# # Plot results: Panel = area, x axis = stimulus intensity, colors= stimulus type
# colors = c("#999999", "#E31A1C", "#D95F02", "#377EB8")
# g = emmip(model, str_type ~ idx_level | FiberName, CIs = TRUE, dodge = 0.4, xlab = "Stimulus Intensity Levels", ylab = "Linear Mixed Effects Model DF/F %", tlab = "Stimulus Types", CIarg = list(lwd=1, alpha=0.75))
# g + facet_wrap(FiberName ~ 1 | idx_level, nrow = 1) + 
#   theme_bw() + scale_color_manual(values=colors)+ 
#   theme(strip.text.x = element_text(size=18))
# file_fig_prefix = paste0(file_prefix, "-PanelArea")
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# # Plot results: Panel = Stimulus, x axis = stimulus intensity, colors = Area
# colors = c("#4daf4a", "#377eb8", "#984ea3", "#f781bf")
# g = emmip(model, FiberName ~ idx_level | str_type, CIs = TRUE, dodge = 0.4, xlab = "Stimulus Intensity Levels", ylab = "Linear Mixed Effects Model DF/F %", tlab = "Areas", CIarg = list(lwd=1, alpha = 0.75))
# g + facet_wrap(str_type ~ 1 | idx_level, nrow = 1) + 
#   theme_bw() + scale_color_manual(values=colors)+ 
#   theme(strip.text.x = element_text(size=18))
# file_fig_prefix = paste0(file_prefix, "-PanelStim")
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# 
# # Post-hoc tests
# tic("emmeans")
# emm_specs = emmeans(model, specs = ~(FiberName:idx_level:str_type), type = "response", pbkrtest.limit = 25000)
# toc() # 789.95 sec elapsed
# 
# plot(emm_specs)
# plot(emm_specs, comparisons = TRUE, by = "FiberName")
# plot(emm_specs, comparisons = TRUE, by = "str_type")
# emm_specs
# # contrast(emm_specs, method = "pairwise", adjust = "none")
# AS0 = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS0 = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS0 = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS0 = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AS1 = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS1 = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS1 = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS1 = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HA3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HV0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HV1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HV2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HV3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AR0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VR0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PR0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HR0 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# AR1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VR1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PR1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HR1 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
# AR2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
# VR2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
# PR2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
# HR2 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
# AR3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
# VR3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
# PR3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
# HR3 = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
# 
# contrast(emm_specs, method = list("AA3-AS0" = AA3-AS0, "AA2-AS0" = AA2-AS0, "AA1-AS0" = AA1-AS0,
#                                   "AV3-AS0" = AV3-AS0, "AV2-AS0" = AV2-AS0, "AV1-AS0" = AV1-AS0,
#                                   "AR3-AS0" = AR3-AS0, 
#                                   "VA3-VS0" = VA3-VS0, "VA2-VS0" = VA2-VS0, "VA1-VS0" = VA1-VS0,
#                                   "VV3-VS0" = VV3-VS0, "VV2-VS0" = VV2-VS0, "VV1-VS0" = VV1-VS0,
#                                   "VR3-VS0" = VR3-VS0, 
#                                   "PA3-PS0" = PA3-PS0, "PA2-PS0" = PA2-PS0, "PA1-PS0" = PA1-PS0, 
#                                   "PV3-PS0" = PV3-PS0, "PV2-PS0" = PV2-PS0, "PV1-PS0" = PV1-PS0,
#                                   "PR3-PS0" = PR3-PS0, 
#                                   "HA3-HS0" = HA3-HS0, "HA2-HS0" = HA2-HS0, "HA1-HS0" = HA1-HS0, 
#                                   "HV3-HS0" = HV3-HS0, "HV2-HS0" = HV2-HS0, "HV1-HS0" = HV1-HS0, 
#                                   "HR3-HS0" = HR3-HS0), adjust = "sidak")
# 
# contrast(emm_specs, method = list("AA3-VA3" = AA3-VA3, "AA2-VA2" = AA2-VA2, "AA1-VA1" = AA1-VA1,
#                                   "AV3-VV3" = AV3-VV3, "AV2-VV2" = AV2-VV2, "AV1-VV1" = AV1-VV1,
#                                   "AR3-VR3" = AR3-VR3,
#                                   "AA3-PA3" = AA3-PA3, "AA2-PA2" = AA2-PA2, "AA1-PA1" = AA1-PA1,
#                                   "AV3-PV3" = AV3-PV3, "AV2-PV2" = AV2-PV2, "AV1-PV1" = AV1-PV1,
#                                   "AR3-PR3" = AR3-PR3,
#                                   "AA3-HA3" = AA3-HA3, "AA2-HA2" = AA2-HA2, "AA1-HA1" = AA1-HA1, 
#                                   "AV3-HV3" = AV3-HV3, "AV2-HV2" = AV2-HV2, "AV1-HV1" = AV1-HV1, 
#                                   "AR3-HR3" = AR3-HR3,
#                                   "VA3-PA3" = VA3-PA3, "VA2-PA2" = VA2-PA2, "VA1-PA1" = VA1-PA1,
#                                   "VV3-PV3" = VV3-PV3, "VV2-PV2" = VV2-PV2, "VV1-PV1" = VV1-PV1,
#                                   "VR3-PR3" = VR3-PR3,
#                                   "VA3-HA3" = VA3-HA3, "VA2-HA2" = VA2-HA2, "VA1-HA1" = VA1-HA1, 
#                                   "VV3-HV3" = VV3-HV3, "VV2-HV2" = VV2-HV2, "VV1-HV1" = VV1-HV1, 
#                                   "VR3-HR3" = VR3-HR3,
#                                   "PA3-HA3" = PA3-HA3, "PA2-HA2" = PA2-HA2, "PA1-HA1" = PA1-HA1, 
#                                   "PV3-HV3" = PV3-HV3, "PV2-HV2" = PV2-HV2, "PV1-HV1" = PV1-HV1, 
#                                   "PR3-HR3" = PR3-HR3,
#                                   "AS0-VS0" = AS0-VS0, "AS0-PS0" = AS0-PS0, "AS0-HS0" = AS0-HS0, 
#                                   "VS0-PS0" = VS0-PS0, "VS0-HS0" = VS0-HS0, "PS0-HS0" = PS0-HS0), adjust = "sidak")
# 
# # Save data
# save.image(file = paste0(file_prefix, ".Rdata"))
# 
# 
# 
# 
# # Photometry data: Shock/AirPuff ------------------------
# # No multiple levels for stim in this session
# rm(list=ls())
# filename ="tbl_lme_PassiveShockAirPuff.txt"
# file_prefix = substr(filename, 0, nchar(filename)-4);
# load(file = paste0(file_prefix, ".Rdata"))
# mydata = read.csv(filename)
# 
# # Preprocess data/convert to appropriate types/units
# mydata$Resp_Diff = mydata$Resp_Diff * 100 # Convert to percent from DF/F
# mydata$ID = factor(mydata$ID)
# mydata$idx_level[mydata$str_type=="Silent"]= 0
# mydata$idx_level = factor(mydata$idx_level, order=TRUE, levels=c(0, 1, 2, 3))
# # Set non-ordinal order of factors for display
# mydata$FiberName = factor(mydata$FiberName, levels = c("AC", "VC", "PFC", "Hippo"))
# mydata$str_type = factor(mydata$str_type, levels = c("Silent", "AirPuff", "Shock"))
# mydata$stim_id = factor(mydata$stim_id)
# 
# ### LMEM Model
# model <- lmer(Resp_Diff ~ str_type*FiberName + 
#                 # + (1|ID/FiberName), data = mydata) # Singular error
#                 + (1|ID), data = mydata)
# anova(model) # Type III default from lmerTest
# 
# # Plot results: Panel = area, x axis = stimulus type. Colors not working yet
# # colors = c("#4daf4a", "#377eb8", "#984ea3", "#f781bf")
# g = emmip(model, ~ str_type | FiberName, CIs = TRUE, dodge = 0.4, xlab = "Stimulus Types", ylab = "Linear Mixed Effects Model DF/F %", CIarg = list(lwd=1, alpha = 0.75))
# g + facet_wrap(~ FiberName, nrow = 1) + theme_bw() + theme(strip.text.x = element_text(size=18))
# file_fig_prefix = paste0(file_prefix, "-PanelArea")
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# # Plot results: Panel = Stimulus, x axis = stimulus area, colors = not working yet
# g = emmip(model, ~ FiberName | str_type, CIs = TRUE, dodge = 0.4, xlab = "Stimulus Intensity Levels", ylab = "Linear Mixed Effects Model DF/F %", tlab = "Areas", CIarg = list(lwd=1, alpha = 0.75))
# g + facet_wrap(~ str_type, nrow = 1) + 
#   theme_bw() + scale_color_manual(values=colors)+ 
#   theme(strip.text.x = element_text(size=18))
# file_fig_prefix = paste0(file_prefix, "-PanelStim")
# ggsave(paste0(file_fig_prefix, ".pdf"), width=7.5, height=5)
# ggsave(paste0(file_fig_prefix, ".png"), width=7.5, height=5, dpi=300)
# 
# # Post-hoc tests
# tic("emmeans")
# emm_specs = emmeans(model, specs = ~(FiberName:str_type), type = "response", pbkrtest.limit = 25000)
# toc() # 5.64 sec elapsed
# 
# plot(emm_specs)
# plot(emm_specs, comparisons = TRUE, by = "FiberName")
# plot(emm_specs, comparisons = TRUE, by = "str_type")
# # Arrows are suggestive of stat sig: https://cran.r-project.org/web/packages/emmeans/vignettes/comparisons.html
# emm_specs
# # contrast(emm_specs, method = "pairwise", adjust = "none")
# 
# AS = c(1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# VS = c(0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# PS = c(0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0)
# HS = c(0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0)
# AF = c(0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0)
# VF = c(0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0)
# PF = c(0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0)
# HF = c(0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0)
# AK = c(0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0)
# VK = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0)
# PK = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0)
# HK = c(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)
# 
# contrast(emm_specs, method = list("AF-AS" = AF-AS, "AK-AS" = AK-AS, 
#                                   "VF-VS" = VF-VS, "VK-VS" = VK-VS, 
#                                   "PF-PS" = PF-PS, "PK-PS" = PK-PS, 
#                                   "HF-HS" = HF-HS, "HK-HS" = HK-HS), adjust = "sidak")
# 
# contrast(emm_specs, method = list("AF-VF" = AF-VF, "AF-PF" = AF-PF, "AF-HF" = AF-HF, 
#                                   "vF-PF" = VF-PF, "VF-HF" = VF-HF, "PF-HF" = PF-HF, 
#                                   "AK-VK" = AK-VK, "AK-PK" = AK-PK, "AK-HK" = AK-HK, 
#                                   "vK-PK" = VK-PK, "VK-HK" = VK-HK, "PK-HK" = PK-HK, 
#                                   "AS-VS" = AS-VS, "AS-PS" = AS-PS, "AS-HS" = AS-HS, 
#                                   "vS-PS" = VS-PS, "VS-HS" = VS-HS, "PS-HS" = PS-HS), adjust = "sidak")
# 
# # Save data
# save.image(file = paste0(file_prefix, ".Rdata"))


