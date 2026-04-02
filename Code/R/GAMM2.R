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
# CHANGES FROM v1:
#   - Increased k for Time_hr smooths (20 -> 40) to pass k-check
#   - Increased k for TimeOfDay_hr (8 -> 12) to pass k-check
#   - Fixed figure margins error in pairwise comparisons (1x1 -> 480x480 px)
#   - Added Beta family option for bounded proportion outcomes
#   - Added explicit reference level setting (WT.Sal or Sal)
#   - Added difference smooth plots for Design B (single-factor)
#   - Added labeled pairwise comparison output
#   - Unified prediction plots for both Design A and B
#
# =============================================================================

library(mgcv)      # Core GAMM engine (bam for large data)
library(itsadug)   # Visualization of GAM smooths + difference curves
library(gratia)    # Modern ggplot2-based GAM diagnostics
library(tidyverse) # Data wrangling

# =============================================================================
# 1. LOAD AND PREPARE DATA
# =============================================================================

csv_path <- "/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus/DataCamus/Summary/GAMM/GAMM_Restrict_Substance_Saline_LPS_E_Coli_LightDark_Dark_Strain_5xFAD_x_C57BL_6J_Geno_20260324-125435.csv"  # <-- UPDATE THIS
df_raw <- read.csv(csv_path, stringsAsFactors = FALSE)

# Quick look
cat(sprintf("Loaded %d rows, %d columns\n", nrow(df_raw), ncol(df_raw)))
cat(sprintf("Features: %s\n", paste(unique(df_raw$Feature), collapse=", ")))
cat(sprintf("Mice: %d unique\n", length(unique(df_raw$MouseID))))

# ---------- Data prep ----------
df_raw <- df_raw %>%
  mutate(
    MouseID = as.factor(MouseID),
    Sex     = as.factor(Sex),
    Feature = as.factor(Feature)
  )

# Check what grouping columns exist
potential_groups <- c("Genotype", "SubAbbrev", "Substance", "AgeBin", 
                      "Strain", "DoseText", "Dose_mg_kg_")
available_groups <- potential_groups[potential_groups %in% names(df_raw)]
cat(sprintf("Available grouping columns: %s\n", paste(available_groups, collapse=", ")))

# Split by feature (fit separate models per feature)
features <- unique(df_raw$Feature)

# =============================================================================
# USER CONFIG — adjust these per analysis
# =============================================================================

# Basis dimensions (increase if k.check still fails)
K_TIME      <- 40   # Was 20; needed for velocity's complex temporal structure
K_CIRCADIAN <- 12   # Was 8; TimeOfDay_hr was underfitting
K_MOUSE     <- 15   # Was 10; allows more individual variation

# Use Beta family for proportion outcomes? (NestLikelihood, NestletPresentMasked)
USE_BETA_FAMILY <- FALSE   # Set TRUE for rigorous bounded-outcome modeling
# Set FALSE for Gaussian (simpler, comparable to v1)

# =============================================================================
# 2. HELPER: Generate labeled pairwise comparison pairs
# =============================================================================

make_pair_labels <- function(levels) {
  pairs <- list()
  k <- 1
  for (i in 1:(length(levels)-1)) {
    for (j in (i+1):length(levels)) {
      pairs[[k]] <- list(
        g1    = levels[i],
        g2    = levels[j],
        label = sprintf("%s vs %s", levels[i], levels[j])
      )
      k <- k + 1
    }
  }
  return(pairs)
}

# =============================================================================
# 3. FIT GAMM MODELS — ONE PER FEATURE
# =============================================================================

results <- list()

for (feat in features) {
  
  cat(sprintf("\n====== Fitting GAMM for: %s ======\n", feat))
  
  df <- df_raw %>% filter(Feature == feat) %>% droplevels()
  df <- df %>% filter(!is.na(Value))
  cat(sprintf("  N rows: %d | N mice: %d\n", nrow(df), length(unique(df$MouseID))))
  
  # ---------- Determine family ----------
  is_proportion <- feat %in% c("NestLikelihood", "NestletPresentMasked")
  if (USE_BETA_FAMILY && is_proportion) {
    # Clamp to open interval (0,1) for Beta regression
    df$Value <- pmin(pmax(df$Value, 0.001), 0.999)
    fam <- betar(link="logit")
    cat("  Family: Beta (logit link)\n")
  } else {
    fam <- gaussian()
    cat("  Family: Gaussian (identity link)\n")
  }
  
  # ---------- Detect design type and set reference ----------
  design <- "none"
  group_var <- NULL
  group_levels <- NULL
  
  # ------------------------------------------------------------------
  # DESIGN A: Two-factor (e.g., Genotype x Substance)
  # ------------------------------------------------------------------
  if (all(c("Genotype", "SubAbbrev") %in% names(df))) {
    design <- "two_factor"
    
    df$Genotype  <- as.factor(df$Genotype)
    df$SubAbbrev <- as.factor(df$SubAbbrev)
    df$GenoSub   <- interaction(df$Genotype, df$SubAbbrev, drop=TRUE)
    
    # Set reference level: prefer WT.Sal if it exists
    lvls <- levels(df$GenoSub)
    ref_candidates <- c("WT.Sal", "WT.Saline")
    ref <- intersect(ref_candidates, lvls)
    if (length(ref) > 0) {
      df$GenoSub <- relevel(df$GenoSub, ref=ref[1])
      cat(sprintf("  Reference level: %s\n", ref[1]))
    }
    
    group_var <- "GenoSub"
    group_levels <- levels(df$GenoSub)
    cat(sprintf("  Groups: %s\n", paste(group_levels, collapse=", ")))
    print(df %>% group_by(GenoSub) %>% 
            summarise(n_mice = n_distinct(MouseID), n_rows = n(), .groups="drop"))
    
    cat("  Fitting model...\n")
    t0 <- Sys.time()
    
    m <- bam(
      Value ~ GenoSub +
        s(Time_hr, by=GenoSub, k=K_TIME, bs="tp") +
        s(TimeOfDay_hr, bs="cc", k=K_CIRCADIAN) +
        s(Time_hr, MouseID, bs="fs", m=1, k=K_MOUSE),
      family   = fam,
      data     = df,
      knots    = list(TimeOfDay_hr = c(0, 24)),
      method   = "fREML",
      discrete = TRUE
    )
    
    cat(sprintf("  Fit time: %.1f sec\n", as.numeric(Sys.time() - t0, units="secs")))
    
    # ------------------------------------------------------------------
    # DESIGN B: Single-factor (e.g., Substance only)
    # ------------------------------------------------------------------
  } else if ("SubAbbrev" %in% names(df)) {
    design <- "single_factor"
    
    df$SubAbbrev <- as.factor(df$SubAbbrev)
    
    # Set reference: prefer Sal/Saline
    lvls <- levels(df$SubAbbrev)
    ref_candidates <- c("Sal", "Saline")
    ref <- intersect(ref_candidates, lvls)
    if (length(ref) > 0) {
      df$SubAbbrev <- relevel(df$SubAbbrev, ref=ref[1])
      cat(sprintf("  Reference level: %s\n", ref[1]))
    }
    
    group_var <- "SubAbbrev"
    group_levels <- levels(df$SubAbbrev)
    cat(sprintf("  Groups: %s\n", paste(group_levels, collapse=", ")))
    
    cat("  Fitting model...\n")
    t0 <- Sys.time()
    
    m <- bam(
      Value ~ SubAbbrev +
        s(Time_hr, by=SubAbbrev, k=K_TIME, bs="tp") +
        s(TimeOfDay_hr, bs="cc", k=K_CIRCADIAN) +
        s(Time_hr, MouseID, bs="fs", m=1, k=K_MOUSE),
      family   = fam,
      data     = df,
      knots    = list(TimeOfDay_hr = c(0, 24)),
      method   = "fREML",
      discrete = TRUE
    )
    
    cat(sprintf("  Fit time: %.1f sec\n", as.numeric(Sys.time() - t0, units="secs")))
    
  } else {
    cat("  No recognized grouping columns found. Skipping.\n")
    next
  }
  
  # ------------------------------------------------------------------
  # 4. MODEL SUMMARY
  # ------------------------------------------------------------------
  
  cat("\n  --- MODEL SUMMARY ---\n")
  print(summary(m))
  
  # ------------------------------------------------------------------
  # 5. PAIRWISE SMOOTH COMPARISONS (labeled, both designs)
  # ------------------------------------------------------------------
  
  if (length(group_levels) >= 2) {
    cat("\n  --- PAIRWISE SMOOTH COMPARISONS ---\n")
    
    pairs <- make_pair_labels(group_levels)
    
    for (p in pairs) {
      cat(sprintf("\n  [%s]\n", p$label))
      tryCatch({
        # Suppress plot output; capture difference data
        tmp_png <- tempfile(fileext=".png")
        png(tmp_png, width=480, height=480)
        
        comp_list <- list()
        comp_list[[group_var]] <- c(p$g1, p$g2)
        
        diff_obj <- plot_diff(m, view="Time_hr", comp=comp_list)
        dev.off()
        unlink(tmp_png)
        
      }, error=function(e) {
        try(dev.off(), silent=TRUE)
        cat(sprintf("    Could not compare: %s\n", e$message))
      })
    }
  }
  
  # ------------------------------------------------------------------
  # 6. DIAGNOSTICS
  # ------------------------------------------------------------------
  
  cat("\n  --- DIAGNOSTICS ---\n")
  
  cat("  k-check (if p < 0.05, consider increasing k):\n")
  print(k.check(m))
  
  cat(sprintf("  R-sq (adj): %.4f\n", summary(m)$r.sq))
  cat(sprintf("  Deviance explained: %.1f%%\n", summary(m)$dev.expl * 100))
  
  # Store results
  results[[feat]] <- list(
    model        = m,
    data         = df,
    feature      = feat,
    summary      = summary(m),
    design       = design,
    group_var    = group_var,
    group_levels = group_levels
  )
  
  # ------------------------------------------------------------------
  # 7. VISUALIZATION
  # ------------------------------------------------------------------
  
  cat("\n  --- GENERATING PLOTS ---\n")
  
  # Plot 1: Fitted smooths per group
  pdf(sprintf("GAMM_%s_smooths.pdf", feat), width=12, height=8)
  plot(m, shade=TRUE, pages=1, scale=0, 
       main=sprintf("%s: Group smooths", feat))
  dev.off()
  cat(sprintf("  Saved: GAMM_%s_smooths.pdf\n", feat))
  
  # Plot 2: Difference smooths (all designs with 2+ groups)
  if (length(group_levels) >= 2) {
    pairs <- make_pair_labels(group_levels)
    n_pairs <- length(pairs)
    
    ncol_plot <- min(2, n_pairs)
    nrow_plot <- ceiling(n_pairs / ncol_plot)
    
    pdf(sprintf("GAMM_%s_differences.pdf", feat), 
        width=7*ncol_plot, height=5*nrow_plot)
    par(mfrow=c(nrow_plot, ncol_plot), mar=c(4, 4, 3, 1))
    
    for (p in pairs) {
      tryCatch({
        comp_list <- list()
        comp_list[[group_var]] <- c(p$g1, p$g2)
        
        plot_diff(m, view="Time_hr",
                  comp=comp_list,
                  main=p$label,
                  xlab="Time (hr)", ylab="Difference",
                  mark.diff=TRUE)
      }, error=function(e) {
        plot.new()
        text(0.5, 0.5, sprintf("%s\n(plot failed: %s)", p$label, e$message),
             cex=0.8)
      })
    }
    
    dev.off()
    cat(sprintf("  Saved: GAMM_%s_differences.pdf\n", feat))
  }
  
  # Plot 3: Predicted values overlaid on raw data (unified for both designs)
  tryCatch({
    pdf(sprintf("GAMM_%s_fitted_vs_raw.pdf", feat), width=12, height=6)
    
    # Build prediction grid
    newdata_base <- expand.grid(
      Time_hr      = seq(min(df$Time_hr), max(df$Time_hr), by=0.5),
      TimeOfDay_hr = 12
    )
    
    # Expand for all groups
    newdata_all <- do.call(rbind, lapply(group_levels, function(g) {
      nd <- newdata_base
      nd[[group_var]] <- factor(g, levels=group_levels)
      nd$MouseID     <- factor(levels(df$MouseID)[1], levels=levels(df$MouseID))
      nd
    }))
    
    # Population-level predictions (exclude random smooth)
    newdata_all$pred <- predict(m, newdata=newdata_all,
                                exclude="s(Time_hr,MouseID)",
                                type="response")
    
    p <- ggplot() +
      geom_line(data=df, 
                aes(x=Time_hr, y=Value, group=MouseID, 
                    color=.data[[group_var]]),
                alpha=0.1, linewidth=0.3) +
      geom_line(data=newdata_all, 
                aes(x=Time_hr, y=pred, color=.data[[group_var]]),
                linewidth=1.5) +
      facet_wrap(as.formula(paste("~", group_var))) +
      labs(title=sprintf("%s: GAMM fits vs raw traces", feat),
           x="Time (hr)", y=feat) +
      theme_minimal(base_size=14) +
      theme(legend.position="bottom")
    print(p)
    
    dev.off()
    cat(sprintf("  Saved: GAMM_%s_fitted_vs_raw.pdf\n", feat))
  }, error=function(e) {
    try(dev.off(), silent=TRUE)
    cat(sprintf("  Plot 3 failed: %s\n", e$message))
  })
  
}

# =============================================================================
# 8. SUMMARY TABLE ACROSS ALL FEATURES
# =============================================================================

cat("\n\n====== SUMMARY ACROSS FEATURES ======\n")
for (feat in names(results)) {
  s <- results[[feat]]$summary
  
  smooth_table <- as.data.frame(s$s.table)
  
  cat(sprintf("\n--- %s ---\n", feat))
  cat(sprintf("  R-sq: %.4f | Dev.expl: %.1f%%\n", s$r.sq, s$dev.expl*100))
  cat("  Smooth terms:\n")
  print(smooth_table)
  cat("  Parametric terms:\n")
  print(as.data.frame(s$p.table))
}

cat("\n====== DONE ======\n")
cat("Check PDF files in your working directory for visualizations.\n")
cat("Key outputs:\n")
cat("  - *_smooths.pdf       : Fitted smooth curves per group\n")
cat("  - *_differences.pdf   : Where groups significantly differ over time\n")
cat("  - *_fitted_vs_raw.pdf : Model predictions overlaid on raw traces\n")

# =============================================================================
# 9. EXPORT RESULTS TO CSV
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