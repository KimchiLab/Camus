# Load necessary packages
library(readxl)
library(ggplot2)
library(dplyr)

# Read the data using your specified file path
sessions <- read_excel("C:/Users/fpn6121/OneDrive - Northwestern University/Shared Documents - Kimchi Lab/Animal Research/CamusSessions.xlsx", sheet = "Sessions")

# Set number of bins and bin width for 1 month intervals (18 bins for 18 months)
bin_width <- 1

# Helper function to create colored histogram plots
create_histogram <- function(data, title, fill_color) {
  ggplot(data, aes(x = `Age (mo est)`)) +
    geom_histogram(binwidth = bin_width, color = "black", fill = fill_color) +
    labs(title = title, x = "Age (months)", y = "Count") +
    scale_x_continuous(breaks = seq(0, 18, by = 1)) +
    theme_minimal()
}

# 1. All Sessions
all_sessions <- sessions
plot1 <- create_histogram(all_sessions, "All Sessions", "skyblue")

# 2. 5xFAD x C57BL/6J Strain only
strain_only <- sessions %>% filter(Strain == "5xFAD x C57BL/6J")
plot2 <- create_histogram(strain_only, "5xFAD x C57BL/6J Strain Only", "lightgreen")

# 2A. 5xFAD x C57BL/6J Strain only - None sessions only
strain_only_none <- strain_only %>% filter(Substance == "None")
plot2A <- create_histogram(strain_only_none, "5xFAD x C57BL/6J Strain Only - None Sessions", "lightgreen")

# 3. 5xFAD x C57BL/6J Strain & WT Genotype only - None sessions only
strain_wt <- sessions %>% filter(Strain == "5xFAD x C57BL/6J", Genotype == "WT", Substance == "None")
plot3 <- create_histogram(strain_wt, "5xFAD x C57BL/6J Strain & WT Genotype Only - None Sessions", "lightyellow")

# 4. 5xFAD x C57BL/6J Strain & 5xFAD Genotype only - None sessions only
strain_5xFAD <- sessions %>% filter(Strain == "5xFAD x C57BL/6J", Genotype == "5xFAD", Substance == "None")
plot4 <- create_histogram(strain_5xFAD, "5xFAD x C57BL/6J Strain & 5xFAD Genotype Only - None Sessions", "coral")

# 5A. Just Males for 5xFAD x C57BL/6J Strain & WT Genotype - None sessions only
strain_wt_male <- strain_wt %>% filter(Sex == "M")
plot5A <- create_histogram(strain_wt_male, "5xFAD x C57BL/6J Strain & WT Genotype (Males) - None Sessions", "lightblue")

# 5B. Just Females for 5xFAD x C57BL/6J Strain & WT Genotype - None sessions only
strain_wt_female <- strain_wt %>% filter(Sex == "F")
plot5B <- create_histogram(strain_wt_female, "5xFAD x C57BL/6J Strain & WT Genotype (Females) - None Sessions", "pink")

# 6A. Just Males for 5xFAD x C57BL/6J Strain & 5xFAD Genotype - None sessions only
strain_5xFAD_male <- strain_5xFAD %>% filter(Sex == "M")
plot6A <- create_histogram(strain_5xFAD_male, "5xFAD x C57BL/6J Strain & 5xFAD Genotype (Males) - None Sessions", "lavender")

# 6B. Just Females for 5xFAD x C57BL/6J Strain & 5xFAD Genotype - None sessions only
strain_5xFAD_female <- strain_5xFAD %>% filter(Sex == "F")
plot6B <- create_histogram(strain_5xFAD_female, "5xFAD x C57BL/6J Strain & 5xFAD Genotype (Females) - None Sessions", "peachpuff")

# Plot each histogram
print(plot1)
print(plot2)
print(plot2A)
print(plot3)
print(plot4)
print(plot5A)
print(plot5B)
print(plot6A)
print(plot6B)
