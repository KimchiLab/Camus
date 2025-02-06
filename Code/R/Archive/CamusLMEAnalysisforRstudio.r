# Install necessary packages if they haven't been installed already
if (!requireNamespace("lmerTest", quietly = TRUE)) {
  install.packages("lmerTest")
}

# Load required libraries
library(lmerTest)  # This will load lmerTest, which extends lme4 to provide p-values

# Define the directory containing the data files and the output directory
data_directory <- "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis"
output_directory <- "\\\\fsmresfiles.fsm.northwestern.edu\\fsmresfiles\\Neurology\\Kimchi_Lab\\AnimalProjects\\Camus\\Analysis\\RStudiolmeAnalysis"

# List all files in the directory that start with "TableLmeForR"
file_list <- list.files(path = data_directory, pattern = "^TableLmeForR.*\\.txt$", full.names = TRUE)

# Create a log file to record errors and messages
log_file_path <- file.path(output_directory, "analysis_log.txt")
log_file <- file(log_file_path, open = "wt")

# Loop over each file to perform the analysis
for (file_path in file_list) {
  
  # Extract the base file name (without path) for naming output files
  base_file_name <- basename(file_path)
  
  # Write status to log
  writeLines(paste("Starting analysis for file:", base_file_name), log_file)
  
  # Try-catch block for error handling
  tryCatch({
    # Load the data file
    alldata <- read.csv(file_path, sep = ",")
    
    # Rename 'Value' to 'Resp'
    if ("Value" %in% names(alldata)) {
      alldata$Resp <- alldata$Value
    } else {
      stop("'Value' column not found in data.")
    }
    
    # Preprocess data and convert to appropriate types/units
    genotype <- unique(alldata$Genotype)
    substance <- unique(alldata$Substance)
    
    alldata <- within(alldata, {
      MouseID <- factor(MouseID)
      Genotype <- factor(Genotype, levels = genotype)
      Substance <- factor(Substance, levels = substance)
      LightDark <- factor(LightDark, levels = c("Dark", "Light"))
    })
    
    # Determine response variable based on the file name
    if (grepl("-Nesting", base_file_name, ignore.case = TRUE)) {
      # Use 'Resp' for Nesting analyses
      response_var <- "Resp"
    } else if (grepl("-Velocity", base_file_name, ignore.case = TRUE)) {
      # Use 'RespLog' for Velocity analyses, calculate log of 'Resp'
      if (!is.numeric(alldata$Resp)) {
        stop("'Resp' column is not numeric.")
      }
      alldata$RespLog <- log(alldata$Resp)
      response_var <- "RespLog"
    } else {
      stop("Unknown file type: file name does not indicate '-Nesting' or '-Velocity'")
    }
    
    # Check the number of unique levels in Genotype, Substance, and LightDark
    genotype_levels <- length(unique(alldata$Genotype))
    substance_levels <- length(unique(alldata$Substance))
    lightdark_levels <- length(unique(alldata$LightDark))
    
    # Construct the model formula based on the available levels
    model_formula <- paste0(response_var, " ~ ")
    interactions <- c()
    
    if (genotype_levels > 1) {
      interactions <- c(interactions, "Genotype")
    }
    if (substance_levels > 1) {
      interactions <- c(interactions, "Substance")
    }
    if (lightdark_levels > 1) {
      interactions <- c(interactions, "LightDark")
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
    
    # Fit the linear mixed-effects model using the dynamically constructed formula
    lme_model <- lmer(as.formula(model_formula), data = alldata)
    
    # Perform ANOVA on the model
    anova_result <- anova(lme_model)
    
    # Create a dynamic output file path
    output_file_path <- file.path(output_directory, paste0("lme_model_summary_", base_file_name, ".txt"))
    
    # Use capture.output to save the ANOVA and model summary (with p-values) to the specified network location
    model_summary <- capture.output({
      cat("ANOVA Result:\n")
      print(anova_result)
      cat("\n\nLME Model Summary (with p-values):\n")
      printCoefmat(coef(summary(lme_model)), digits = 4, signif.stars = TRUE)
    })
    
    writeLines(model_summary, output_file_path)
    
    # Write success message to the log
    writeLines(paste("Analysis completed and saved for file:", base_file_name), log_file)
    
  }, error = function(e) {
    # Write error messages to the log file
    writeLines(paste("Error in file:", base_file_name, ":", e$message), log_file)
  })
  
  # Print a message to indicate completion of analysis for the current file
  cat("Analysis attempted for file:", base_file_name, "\n")
}

# Close the log file
close(log_file)

# End of script
