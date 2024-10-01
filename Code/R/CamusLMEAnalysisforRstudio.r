# Install necessary packages if they haven't been installed already
if (!requireNamespace("lme4", quietly = TRUE)) {
  install.packages("lme4")
}

# Load required libraries
library(lme4)

# Step 1: Define the directory containing the data files and the output directory
data_directory <- "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis"
output_directory <- "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\RStudiolmeAnalysis"

# Step 2: List all files in the directory that start with "TableLmeForR"
file_list <- list.files(path = data_directory, pattern = "^TableLmeForR.*\\.txt$", full.names = TRUE)

# Step 3: Create a log file to record errors and messages
log_file_path <- file.path(output_directory, "analysis_log.txt")
log_file <- file(log_file_path, open = "wt")

# Set contrasts if needed
options(contrasts = c("contr.sum", "contr.poly")) # Changes summary results, rather than ANOVA. needed for type III tests. https://rcompanion.org/rcompanion/d_04.html . # key to getting lmerTest::anova() and summary() to agree is to ensure that the global contrasts in R are changed by inputing. https://stats.stackexchange.com/questions/249884/conflicting-results-of-summary-and-anova-for-a-mixed-model-with-interactions

# Step 4: Loop over each file to perform the analysis
for (file_path in file_list) {
  
  # Extract the base file name (without path) for naming output files
  base_file_name <- basename(file_path)
  
  # Step 5: Write status to log
  write(paste("Starting analysis for file:", base_file_name), log_file)
  
  # Step 6: Try-catch block for error handling
  tryCatch({
    # Load the data file
    data <- read.csv(file_path, sep = ",")
    
    # Convert necessary columns to factors (if not already)
    data$MouseID <- as.factor(data$MouseID)
    data$Genotype <- as.factor(data$Genotype)
    data$Substance <- as.factor(data$Substance)
    # data$Day <- as.factor(data$Day)  # Convert 'Day' to a factor if it represents categorical time points
    
    # Check if 'Sex' column exists in the data and convert to factor if present
    if ("Sex" %in% colnames(data)) {
      data$Sex <- as.factor(data$Sex)
    }
    
    # Step 7: Check the number of unique levels in Genotype, Substance, and Sex
    genotype_levels <- length(unique(data$Genotype))
    substance_levels <- length(unique(data$Substance))
    sex_levels <- if ("Sex" %in% colnames(data)) length(unique(data$Sex)) else 0
    
    # Step 8: Construct the model formula based on the available levels
    data$Value_log = log(data$Value)
    model_formula <- "Value_log ~ "
    interactions <- c()
    
    if (genotype_levels > 1) {
      interactions <- c(interactions, "Genotype")
    }
    if (substance_levels > 1) {
      interactions <- c(interactions, "Substance")
    }
    if (sex_levels > 1) {
      interactions <- c(interactions, "Sex")
    }
    
    # Combine interactions with Day
    if (length(interactions) > 0) {
      interaction_formula <- paste(interactions, collapse = " * ")
      model_formula <- paste0(model_formula, interaction_formula, " * Day")
    } else {
      model_formula <- paste0(model_formula, "Day")
    }
    
    # Add the random effect for MouseID
    model_formula <- paste0(model_formula, " + (1 | MouseID)")
    
    # Step 9: Fit the linear mixed-effects model using the dynamically constructed formula
    lme_model <- lmer(as.formula(model_formula), data = data)
    
    # Step 10: Check if the model was successfully created and print summary to console
    if (is.null(lme_model)) {
      stop("Model creation failed.")
    } else {
      print(summary(lme_model))  # Print the summary to the console for debugging
    }
    
    # Step 11: Create a dynamic output file path
    output_file_path <- file.path(output_directory, paste0("lme_model_summary_", base_file_name))
    
    # Step 12: Use capture.output to save the model summary to the specified network location
    model_summary <- capture.output(summary(lme_model))
    write(model_summary, output_file_path, append=TRUE)
    
    # Use capture.output to save the model summary to the specified network location
    anova_summary <- capture.output(anova(lme_model))
    write(anova_summary, output_file_path, append=TRUE)

    # Write success message to the log
    write(paste("Analysis completed and saved for file:", base_file_name), log_file)
    
  }, error = function(e) {
    # Write error messages to the log file
    write(paste("Error in file:", base_file_name, ":", e$message), log_file)
  })
  
  # Print a message to indicate completion of analysis for the current file
  cat("Analysis attempted for file:", base_file_name, "\n")
}

# Close the log file
close(log_file)

# End of script
