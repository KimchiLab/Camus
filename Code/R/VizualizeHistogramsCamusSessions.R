library(readxl)
library(ggplot2)
library(dplyr)

# Optional: start fresh so no stale objects interfere
rm(list = ls())

# --- 1. Load data ---
path <- "/Users/tushyamehta/Library/CloudStorage/OneDrive-NorthwesternUniversity/Shared Documents - Kimchi Lab/Animal Research/CamusSessions.xlsx"
mydata <- read_excel(path, sheet = 1)

# --- 2. Clean + filter + group + bin, all in one pipe ---
mydata <- mydata %>%
  rename(Age  = `Age (mo est)`,
         Dose = `Dose (mg/kg)`) %>%
  mutate(Age = as.numeric(Age),
         Sex = factor(Sex, levels = c("M", "F"))) %>%
  filter(!grepl("Surgery|Widefield|cfos", Substance, ignore.case = TRUE)) %>%
  mutate(Group  = paste(Strain, Genotype, Substance,
                        paste0(Dose, " mg/kg"), sep = " | "),
         AgeBin = floor(Age)) %>%
  group_by(Group) %>%
  filter(n() > 1) %>%
  ungroup()

# --- 3. Plot loop ---
for (g in unique(mydata$Group)) {
  sub    <- filter(mydata, Group == g)
  totals <- count(sub, AgeBin, name = "total")
  ymax   <- max(totals$total)
  
  p <- ggplot(sub, aes(x = AgeBin, fill = Sex)) +
    geom_bar(position = position_stack(reverse = TRUE),
             color = "black", width = 0.8) +
    geom_text(data = totals,
              aes(x = AgeBin, y = total, label = total),
              vjust = -0.5, size = 3.5, inherit.aes = FALSE) +
    scale_fill_manual(values = c("M" = "blue", "F" = "red")) +
    scale_x_continuous(breaks = seq(min(sub$AgeBin), max(sub$AgeBin), 1)) +
    scale_y_continuous(breaks = seq(0, ymax + 1, 1),
                       limits = c(0, ymax + 1)) +
    labs(title = g, x = "Age (months)", y = "n (sessions)") +
    theme_minimal()
  print(p)
}

