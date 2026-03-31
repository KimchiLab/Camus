# =============================================================================
# CamusGAMM.R — Generalized Additive Mixed Model analysis for Camus data
# =============================================================================
# 
# USAGE:
#   1. Export CSV from MATLAB using CamusExportForGAMM()
#   2. Update csv_path below
#   3. Run this script in RStudio (or source it)
#
# REQUIREMENTS:
#   install.packages(c("mgcv", "itsadug", "tidyverse", "gratia"))
#
# =============================================================================

library(mgcv)      # Core GAMM engine (bam for large data)
library(itsadug)   # Visualization of GAM smooths + difference curves
library(gratia)    # Modern ggplot2-based GAM diagnostics
library(tidyverse) # Data wrangling

# =============================================================================
# 1. LOAD AND PREPARE DATA
# =============================================================================

csv_path <- "path/to/your/GAMM_*.csv"  # <-- UPDATE THIS
df_raw <- read.csv(csv_path, stringsAsFactors = FALSE)

# Quick look
cat(sprintf("Loaded %d rows, %d columns\n", nrow(df_raw), ncol(df_raw)))
cat(sprintf("Features: %s\n", paste(unique(df_raw$Feature), collapse=", ")))
cat(sprintf("Mice: %d unique\n", length(unique(df_raw$MouseID))))

# ---------- Data prep ----------
df_raw <- df_raw %>%
  mutate(
    MouseID    = as.factor(MouseID),
    Sex        = as.factor(Sex),
    Feature    = as.factor(Feature)
  )

# Identify grouping columns dynamically
# (The MATLAB export includes all field_group columns)
# Common patterns:
#   field_group = {'Genotype', 'SubAbbrev'}  -> columns Genotype, SubAbbrev
#   field_group = {'SubAbbrev'}              -> column SubAbbrev
#   field_group = {'AgeBin', 'SubAbbrev'}    -> columns AgeBin, SubAbbrev

# Check what grouping columns exist
potential_groups <- c("Genotype", "SubAbbrev", "Substance", "AgeBin", 
                      "Strain", "DoseText", "Dose_mg_kg_")
available_groups <- potential_groups[potential_groups %in% names(df_raw)]
cat(sprintf("Available grouping columns: %s\n", paste(available_groups, collapse=", ")))

# ---------- Split by feature (fit separate models per feature) ----------
features <- unique(df_raw$Feature)

# =============================================================================
# 2. FIT GAMM MODELS — ONE PER FEATURE
# =============================================================================
# 
# Below are model templates for common experimental designs.
# Uncomment/adapt the one matching your analysis.
#
# KEY CONCEPTS (see teaching section at bottom of script):
#   s(Time_hr, by=Group, k=20)         = separate smooth per group
#   s(Time_hr, MouseID, bs="fs", m=1)  = random smooth per mouse
#   s(TimeOfDay_hr, bs="cc", k=8)      = cyclic smooth for circadian rhythm
#   ti(Time_hr, ..., bs=c("tp","re"))   = tensor interaction (advanced)
#
# The `by=` interaction is how you test Genotype*Substance on the TIME COURSE
# rather than on a collapsed scalar.
# =============================================================================

results <- list()  # Store model results

for (feat in features) {
  
  cat(sprintf("\n====== Fitting GAMM for: %s ======\n", feat))
  
  df <- df_raw %>% filter(Feature == feat) %>% droplevels()
  
  # Remove NaN rows
  df <- df %>% filter(!is.na(Value))
  cat(sprintf("  N rows: %d | N mice: %d\n", nrow(df), length(unique(df$MouseID))))
  
  # ------------------------------------------------------------------
  # DESIGN A: Two-factor (e.g., Genotype × Substance)
  #   Use when field_group = {'Genotype', 'SubAbbrev'}
  # ------------------------------------------------------------------
  if (all(c("Genotype", "SubAbbrev") %in% names(df))) {
    
    df$Genotype  <- as.factor(df$Genotype)
    df$SubAbbrev <- as.factor(df$SubAbbrev)
    
    # Create interaction factor for the smooth
    df$GenoSub <- interaction(df$Genotype, df$SubAbbrev, drop=TRUE)
    
    cat(sprintf("  Groups: %s\n", paste(levels(df$GenoSub), collapse=", ")))
    cat(sprintf("  N per group:\n"))
    print(df %>% group_by(GenoSub) %>% 
            summarise(n_mice = n_distinct(MouseID), n_rows = n(), .groups="drop"))
    
    # --- Model: separate smooth per Genotype×Substance combination ---
    # s(Time_hr, by=GenoSub)        : different temporal trajectory per group
    # s(TimeOfDay_hr, bs="cc", k=8) : shared circadian rhythm
    # s(Time_hr, MouseID, bs="fs")  : random smooth per mouse (accounts for
    #                                  repeated measures & individual variability)
    
    cat("  Fitting model (this may take a few minutes)...\n")
    t0 <- Sys.time()
    
    m <- bam(
      Value ~ GenoSub +                                  # Group means
        s(Time_hr, by=GenoSub, k=20, bs="tp") +          # Group-specific smooths
        s(TimeOfDay_hr, bs="cc", k=8) +                   # Circadian rhythm
        s(Time_hr, MouseID, bs="fs", m=1, k=10),          # Random smooth per mouse
      data    = df,
      knots   = list(TimeOfDay_hr = c(0, 24)),             # Cyclic wrap points
      method  = "fREML",                                   # Fast REML
      discrete = TRUE,                                     # Speed optimization
      nthreads = 4                                         # Parallel (adjust to your cores)
    )
    
    cat(sprintf("  Fit time: %.1f sec\n", as.numeric(Sys.time() - t0, units="secs")))
    
    # --- Model summary ---
    cat("\n  --- MODEL SUMMARY ---\n")
    print(summary(m))
    
    # --- Key question: does the temporal trajectory differ by group? ---
    # The smooth terms table shows whether each group's smooth is significant.
    # To directly test the INTERACTION (does Genotype modulate the Substance effect
    # over time?), we compare smooths using itsadug:
    
    cat("\n  --- PAIRWISE SMOOTH COMPARISONS ---\n")
    # Compare each pair of GenoSub levels
    group_levels <- levels(df$GenoSub)
    for (i in 1:(length(group_levels)-1)) {
      for (j in (i+1):length(group_levels)) {
        cat(sprintf("\n  Comparing: %s vs %s\n", group_levels[i], group_levels[j]))
        tryCatch({
          # Suppress plot output; capture difference data
          tmp_png <- tempfile(fileext=".png")
          png(tmp_png, width=1, height=1)
          diff_obj <- plot_diff(m, view="Time_hr",
                                comp=list(GenoSub=c(group_levels[i], group_levels[j])))
          dev.off()
          unlink(tmp_png)
          
          # Identify where CI excludes zero
          sig_times <- diff_obj$est - 1.96*diff_obj$se > 0 | 
            diff_obj$est + 1.96*diff_obj$se < 0
          if (any(sig_times)) {
            sig_hrs <- diff_obj$Time_hr[sig_times]
            cat(sprintf("    Significant difference at: %.1f - %.1f hr\n",
                        min(sig_hrs), max(sig_hrs)))
          } else {
            cat("    No significant time windows found.\n")
          }
        }, error=function(e) {
          try(dev.off(), silent=TRUE)  # Clean up device if plot_diff errored
          cat(sprintf("    Could not compare: %s\n", e$message))
        })
      }
    }
    
    # ------------------------------------------------------------------
    # DESIGN B: Single-factor (e.g., Substance only, or Dose)
    #   Use when field_group = {'SubAbbrev'} or {'Dose_mg_kg_'}
    # ------------------------------------------------------------------
  } else if ("SubAbbrev" %in% names(df)) {
    
    df$SubAbbrev <- as.factor(df$SubAbbrev)
    
    cat(sprintf("  Groups: %s\n", paste(levels(df$SubAbbrev), collapse=", ")))
    
    m <- bam(
      Value ~ SubAbbrev +
        s(Time_hr, by=SubAbbrev, k=20, bs="tp") +
        s(TimeOfDay_hr, bs="cc", k=8) +
        s(Time_hr, MouseID, bs="fs", m=1, k=10),
      data     = df,
      knots    = list(TimeOfDay_hr = c(0, 24)),
      method   = "fREML",
      discrete = TRUE,
      nthreads = 4
    )
    
    print(summary(m))
    
  } else {
    cat("  No recognized grouping columns found. Skipping.\n")
    next
  }
  
  # ------------------------------------------------------------------
  # 3. DIAGNOSTICS
  # ------------------------------------------------------------------
  
  cat("\n  --- DIAGNOSTICS ---\n")
  
  # Check basis dimension (k) — is it large enough?
  cat("  k-check (if p < 0.05, consider increasing k):\n")
  print(k.check(m))
  
  # Residual checks
  cat(sprintf("  R-sq (adj): %.4f\n", summary(m)$r.sq))
  cat(sprintf("  Deviance explained: %.1f%%\n", summary(m)$dev.expl * 100))
  
  # Store results
  results[[feat]] <- list(
    model   = m,
    data    = df,
    feature = feat,
    summary = summary(m)
  )
  
  # ------------------------------------------------------------------
  # 4. VISUALIZATION
  # ------------------------------------------------------------------
  
  cat("\n  --- GENERATING PLOTS ---\n")
  
  # Plot 1: Fitted smooths per group
  pdf(sprintf("GAMM_%s_smooths.pdf", feat), width=12, height=6)
  
  par(mfrow=c(1,2))
  
  # Raw fitted smooths
  plot(m, shade=TRUE, pages=1, scale=0, 
       main=sprintf("%s: Group smooths", feat))
  
  dev.off()
  cat(sprintf("  Saved: GAMM_%s_smooths.pdf\n", feat))
  
  # Plot 2: Difference smooths (where do groups significantly differ?)
  if (all(c("Genotype", "SubAbbrev") %in% names(df))) {
    pdf(sprintf("GAMM_%s_differences.pdf", feat), width=14, height=10)
    
    group_levels <- levels(df$GenoSub)
    n_groups <- length(group_levels)
    n_pairs <- n_groups * (n_groups - 1) / 2
    par(mfrow = c(ceiling(n_pairs/2), 2))
    
    for (i in 1:(n_groups-1)) {
      for (j in (i+1):n_groups) {
        tryCatch({
          plot_diff(m, view="Time_hr",
                    comp=list(GenoSub=c(group_levels[i], group_levels[j])),
                    main=sprintf("%s vs %s", group_levels[i], group_levels[j]),
                    xlab="Time (hr)", ylab="Difference",
                    mark.diff=TRUE)  # Highlights where CI excludes zero
        }, error=function(e) {
          cat(sprintf("    Could not plot %s vs %s: %s\n", 
                      group_levels[i], group_levels[j], e$message))
        })
      }
    }
    
    dev.off()
    cat(sprintf("  Saved: GAMM_%s_differences.pdf\n", feat))
  }
  
  # Plot 3: Predicted values overlaid on raw data (using gratia)
  # Generate predictions on a fine time grid
  if (all(c("Genotype", "SubAbbrev") %in% names(df))) {
    pdf(sprintf("GAMM_%s_fitted_vs_raw.pdf", feat), width=12, height=6)
    
    newdata <- expand.grid(
      Time_hr       = seq(min(df$Time_hr), max(df$Time_hr), by=0.5),
      TimeOfDay_hr  = 12,  # Fix circadian at midpoint
      GenoSub       = levels(df$GenoSub),
      MouseID       = levels(df$MouseID)[1]  # Dummy mouse for population-level
    )
    # Exclude random effect for population-level prediction
    newdata$pred <- predict(m, newdata=newdata, exclude="s(Time_hr,MouseID)", 
                            type="response")
    
    p <- ggplot() +
      # Raw data (thin, transparent)
      geom_line(data=df, aes(x=Time_hr, y=Value, group=MouseID, color=GenoSub),
                alpha=0.1, linewidth=0.3) +
      # Model predictions (thick)
      geom_line(data=newdata, aes(x=Time_hr, y=pred, color=GenoSub),
                linewidth=1.5) +
      facet_wrap(~GenoSub) +
      labs(title=sprintf("%s: GAMM fits vs raw traces", feat),
           x="Time (hr)", y=feat) +
      theme_minimal(base_size=14) +
      theme(legend.position="bottom")
    print(p)
    
    dev.off()
    cat(sprintf("  Saved: GAMM_%s_fitted_vs_raw.pdf\n", feat))
    
  } else if ("SubAbbrev" %in% names(df)) {
    pdf(sprintf("GAMM_%s_fitted_vs_raw.pdf", feat), width=12, height=6)
    
    newdata <- expand.grid(
      Time_hr       = seq(min(df$Time_hr), max(df$Time_hr), by=0.5),
      TimeOfDay_hr  = 12,
      SubAbbrev     = levels(df$SubAbbrev),
      MouseID       = levels(df$MouseID)[1]
    )
    newdata$pred <- predict(m, newdata=newdata, exclude="s(Time_hr,MouseID)",
                            type="response")
    
    p <- ggplot() +
      geom_line(data=df, aes(x=Time_hr, y=Value, group=MouseID, color=SubAbbrev),
                alpha=0.1, linewidth=0.3) +
      geom_line(data=newdata, aes(x=Time_hr, y=pred, color=SubAbbrev),
                linewidth=1.5) +
      facet_wrap(~SubAbbrev) +
      labs(title=sprintf("%s: GAMM fits vs raw traces", feat),
           x="Time (hr)", y=feat) +
      theme_minimal(base_size=14) +
      theme(legend.position="bottom")
    print(p)
    
    dev.off()
    cat(sprintf("  Saved: GAMM_%s_fitted_vs_raw.pdf\n", feat))
  }
  
}

# =============================================================================
# 5. SUMMARY TABLE ACROSS ALL FEATURES
# =============================================================================

cat("\n\n====== SUMMARY ACROSS FEATURES ======\n")
summary_rows <- list()
for (feat in names(results)) {
  s <- results[[feat]]$summary
  
  # Extract smooth term p-values
  smooth_table <- as.data.frame(s$s.table)
  
  cat(sprintf("\n--- %s ---\n", feat))
  cat(sprintf("  R-sq: %.4f | Dev.expl: %.1f%%\n", s$r.sq, s$dev.expl*100))
  cat("  Smooth terms:\n")
  print(smooth_table)
  
  # Parametric terms (group mean differences)
  cat("  Parametric terms:\n")
  print(as.data.frame(s$p.table))
}

cat("\n====== DONE ======\n")
cat("Check PDF files in your working directory for visualizations.\n")
cat("Key outputs:\n")
cat("  - *_smooths.pdf     : Fitted smooth curves per group\n")
cat("  - *_differences.pdf : Where groups significantly differ over time\n")
cat("  - *_fitted_vs_raw.pdf : Model predictions overlaid on raw traces\n")

# =============================================================================
# 6. EXPORT RESULTS TO CSV (for bringing back to MATLAB if desired)
# =============================================================================

export_gamm_results <- function(results, output_prefix="GAMM_results") {
  
  # A) Smooth term significance
  all_smooths <- data.frame()
  for (feat in names(results)) {
    s <- results[[feat]]$summary
    st <- as.data.frame(s$s.table)
    st$Feature <- feat
    st$Term <- rownames(st)
    st$R_sq <- s$r.sq
    st$DevExpl <- s$dev.expl
    all_smooths <- rbind(all_smooths, st)
  }
  write.csv(all_smooths, sprintf("%s_smooth_terms.csv", output_prefix), row.names=FALSE)
  cat(sprintf("Saved: %s_smooth_terms.csv\n", output_prefix))
  
  # B) Parametric term significance (group mean differences)
  all_param <- data.frame()
  for (feat in names(results)) {
    s <- results[[feat]]$summary
    pt <- as.data.frame(s$p.table)
    pt$Feature <- feat
    pt$Term <- rownames(pt)
    all_param <- rbind(all_param, pt)
  }
  write.csv(all_param, sprintf("%s_parametric_terms.csv", output_prefix), row.names=FALSE)
  cat(sprintf("Saved: %s_parametric_terms.csv\n", output_prefix))
}

export_gamm_results(results)