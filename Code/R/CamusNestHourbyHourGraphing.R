# Load necessary libraries
library(readxl)
library(ggplot2)
library(extrafont)

# Load Calibri font if not already installed in R (make sure Calibri is available on your system)
# extrafont::font_import() # Uncomment this line and run once if Calibri is not installed in R
loadfonts(device = "win")  # Use this if on Windows; for other OS, adjust accordingly

# Define a function to create a well-styled plot for each dataset with gender-specific line colors and black points
plot_data <- function(sheet_name, file_path, title, color_line) {
  # Load data from the sheet
  data <- read_excel(file_path, sheet = sheet_name)
  
  # Create a well-styled line plot
  ggplot(data, aes(x = Hour, y = `Possible scores`)) +
    geom_line(color = color_line, size = 1) +        # Use specified color for line
    geom_point(color = "black", size = 2) +          # Black color for individual score points
    labs(title = title,
         x = "Hour",
         y = paste("Nest Scores (1-5)")) +  # Customize y-axis label with title
    theme_minimal(base_size = 14) +                  # Use a larger base font size for readability
    theme(
      text = element_text(family = "Calibri"),                         # Set all text to Calibri font
      plot.title = element_text(size = 18, face = "bold", hjust = 0.5), # Larger, centered, bold title
      axis.title.x = element_text(size = 25, face = "bold"),             # Larger, bold x-axis title
      axis.title.y = element_text(size = 25, face = "bold"),             # Larger, bold y-axis title
      axis.text = element_text(size = 14),                               # Increase axis text size
      panel.grid.major = element_line(color = "grey80", size = 0.5),     # Subtle grid lines
      panel.grid.minor = element_blank()                                 # Remove minor grid lines for clarity
    ) +
    scale_y_continuous(breaks = 1:5) +                                   # Set y-axis breaks for clarity
    scale_x_continuous(breaks = seq(0, 72, by = 6), limits = c(0, 72))   # Set x-axis to 6-hour intervals up to 72
}

# File path to the Excel file
file_path <- "C:/Users/fpn6121/OneDrive - Northwestern University/Shared Documents - Kimchi Lab/Animal Research/Camus Paper/Code Validation/NestingLog_HourbyHour_Tushya.xlsx"

# Generate plots with color customization
# Female plots in shades of red
plot_data("K0040", file_path, "Female 1", color_line = "#D62728")  # Dark red line
plot_data("K0042", file_path, "Female 2", color_line = "#C0392B")  # Darker red line

# Male plots in shades of blue
plot_data("3489", file_path, "Male 1", color_line = "#1F77B4")     # Dark blue line
plot_data("3495", file_path, "Male 2", color_line = "#2874A6")     # Darker blue line

