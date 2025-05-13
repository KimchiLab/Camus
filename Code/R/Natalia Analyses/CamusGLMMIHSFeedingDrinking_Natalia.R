# ---- 1) ENVIRONMENT SETUP -------------------------------------------------
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")
rm(list = ls())

library(lme4)
library(lmerTest)
library(emmeans)
library(ggplot2)
library(ggpubr)
library(dplyr)
library(glmmTMB)
library(car)
library(patchwork)

options(contrasts = c("contr.sum", "contr.poly"))

# ---- 2) USER SETTINGS -----------------------------------------------------
analysis_variable <- "Drinking"
small_constant <- 0.001
theta_search_range <- c(0.01, 10)

# ---- 3) LOAD & PREPROCESS DATA -------------------------------------------
filename <- paste0("TableLmeForR-Genotype-Natalia-", analysis_variable, ".txt")
cat("Loading data from:", filename, "\n")

alldata <- read.csv(filename)

alldata <- within(alldata, {
  MouseID   <- factor(MouseID)
  Genotype  <- factor(Genotype, levels = c("Control", "Ablated"))
  Sex       <- factor(Sex, levels = c("F", "M"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, ordered = TRUE, levels = c("1", "2", "3"))
})

subdata <- alldata %>%
  filter(Substance == "None") %>%
  mutate(RespShifted = Value + small_constant)

# ---- 4) RAW DATA VISUAL CHECK --------------------------------------------
raw_plot <- ggplot(subdata, aes(x = LightDark, y = Value, color = Genotype)) +
  geom_boxplot() +
  facet_wrap(~ DayFactor) +
  labs(
    title = paste("Raw", analysis_variable, "Data"),
    x = "Day", y = paste(analysis_variable, "Value")
  ) +
  theme_pubr()

ggsave(paste0(analysis_variable, "_Raw_Data_Plot_Natalia.png"), raw_plot, width = 10, height = 7)
print(raw_plot)

# ---- 5) OPTIMIZE IHS TRANSFORMATION ---------------------------------------
ihs_transform <- function(y, theta) {
  if (theta <= 0) stop("Theta must be > 0.")
  log(theta * y + sqrt((theta^2 * y^2) + 1)) / theta
}

optimize_theta <- function(theta, data) {
  y_ihs <- ihs_transform(data$RespShifted, theta)
  model <- glmmTMB(
    y_ihs ~ Genotype + LightDark + DayFactor +
      Genotype:LightDark + Genotype:DayFactor + LightDark:DayFactor +
      (1 | MouseID),
    family = beta_family(link = "logit"),
    data = data
  )
  -logLik(model)
}

opt_result <- optimize(f = optimize_theta, interval = theta_search_range, data = subdata)
theta_optimal <- opt_result$minimum
cat("\nOptimized Theta for IHS:", theta_optimal, "\n")

# ---- 6) APPLY IHS TRANSFORMATION ------------------------------------------
subdata <- subdata %>%
  mutate(IHSTransResp = ihs_transform(RespShifted, theta_optimal))

ihs_hist <- ggplot(subdata, aes(x = IHSTransResp)) +
  geom_histogram(bins = 30, fill = "steelblue", color = "black") +
  labs(title = paste("Histogram of IHS-Transformed", analysis_variable),
       x = "IHSTransResp", y = "Count") +
  theme_minimal()

ggsave(paste0(analysis_variable, "_IHS_Transformed_Histogram_Natalia.png"),
       ihs_hist, width = 7, height = 5)
print(ihs_hist)

# ---- 7) FIT GLMM MODEL ----------------------------------------------------
model_ihs <- glmmTMB(
  IHSTransResp ~ Genotype + LightDark + DayFactor +
    Genotype:LightDark + Genotype:DayFactor + LightDark:DayFactor +
    (1 | MouseID),
  family = beta_family(link = "logit"),
  data = subdata
)

# ---- 8) DIAGNOSTICS -------------------------------------------------------
residuals_ihs <- resid(model_ihs, type = "pearson")
fitted_vals_ihs <- predict(model_ihs, type = "response")

diag_file <- paste0(analysis_variable, "_IHS_Model_Diagnostics_Natalia.png")
png(diag_file, width = 800, height = 600)
par(mfrow = c(1, 3))
hist(residuals_ihs, main = "Residuals Histogram", xlab = "Residuals")
qqnorm(residuals_ihs); qqline(residuals_ihs, col = "red")
plot(fitted_vals_ihs, residuals_ihs, main = "Residuals vs Fitted",
     xlab = "Fitted", ylab = "Residuals")
abline(h = 0, col = "red")
dev.off()

# ---- 9) ANOVA -------------------------------------------------------------
anova_results <- car::Anova(model_ihs, type = "III")
print(anova_results)
write.csv(as.data.frame(anova_results),
          paste0(analysis_variable, "_IHS_Model_ANOVA_Natalia.csv"))

# ---- 10) POST-HOC CONTRASTS -----------------------------------------------
interaction_pairs <- list(
  Genotype_LightDark = c("Genotype", "LightDark"),
  Genotype_DayFactor = c("Genotype", "DayFactor"),
  LightDark_DayFactor = c("LightDark", "DayFactor")
)

custom_contrasts <- list(
  Genotype_LightDark = list(
    "Control vs Ablated in Dark"  = c(1, -1, 0, 0),
    "Control vs Ablated in Light" = c(0, 0, 1, -1),
    "Control Dark vs Light"       = c(1, 0, -1, 0),
    "Ablated Dark vs Light"       = c(0, 1, 0, -1)
  ),
  Genotype_DayFactor = list(
    "Control vs Ablated Day1" = c(-1, 1, 0, 0, 0, 0),
    "Control vs Ablated Day2" = c(0, 0, -1, 1, 0, 0),
    "Control vs Ablated Day3" = c(0, 0, 0, 0, -1, 1)
  ),
  LightDark_DayFactor = list(
    "D1 vs L1" = c(-1, 1, 0, 0, 0, 0),
    "D2 vs L2" = c(0, 0, -1, 1, 0, 0),
    "D3 vs L3" = c(0, 0, 0, 0, -1, 1),
    "D1 vs D2" = c(1, 0, -1, 0, 0, 0),
    "D1 vs D3" = c(1, 0, 0, 0, -1, 0),
    "D2 vs D3" = c(0, 0, 1, 0, -1, 0),
    "L1 vs L2" = c(0, 1, 0, -1, 0, 0),
    "L1 vs L3" = c(0, 1, 0, 0, 0, -1),
    "L2 vs L3" = c(0, 0, 0, 1, 0, -1)
  )
)

for (name in names(interaction_pairs)) {
  vars <- interaction_pairs[[name]]
  emm <- emmeans(model_ihs, as.formula(paste("~", paste(vars, collapse = "*"))))
  
  write.csv(as.data.frame(emm),
            paste0(analysis_variable, "_EMMeans_", name, "_Natalia.csv"))
  
  pwc <- contrast(emm, method = custom_contrasts[[name]], adjust = "sidak")
  write.csv(as.data.frame(pwc),
            paste0(analysis_variable, "_Contrasts_", name, "_Natalia.csv"))
  print(pwc)
}

# ---- 11) FINAL PLOT -------------------------------------------------------
g <- emmip(
  object  = model_ihs,
  formula = Genotype ~ LightDark * DayFactor,
  CIs     = TRUE,
  dodge   = 0.15
)

final_plot <- g +
  theme_pubr() +
  scale_color_manual(values = c("black", "#BF00FF")) +
  theme(
    strip.text.x     = element_text(size = 28, face = "bold"),
    axis.title.x     = element_blank(),
    axis.title.y     = element_text(size = 30, face = "bold"),
    axis.text        = element_text(size = 28, face = "bold"),
    legend.title     = element_text(size = 30, face = "bold"),
    legend.text      = element_text(size = 28),
    panel.grid.major = element_blank(),
    panel.grid.minor = element_blank()
  ) +
  labs(
    title = NULL,
    x     = "Days",
    y     = "Drinking (IHS-transformed)",
    color = "Genotype (Natalia)"
  ) +
  scale_y_continuous(expand = expansion(mult = c(0.05, 0.1)))

ggsave(
  filename = paste0(analysis_variable, "_IHS_Model_InteractionPlot_Natalia.png"),
  plot = final_plot,
  width = 10,
  height = 6.5,
  dpi = 1200
)

print(final_plot)
