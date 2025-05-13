# ---- Load Necessary Libraries ----
library(lme4)
library(lmerTest)
library(emmeans)
library(ggplot2)
library(ggpubr)
library(dplyr)
library(MASS)
library(glmmTMB)
library(car)
library(patchwork)

# ---- Set Working Directory ----
setwd(r"(\\fsmresfiles.fsm.northwestern.edu\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\Analysis)")

# ---- Configure Environment ----
options(contrasts = c("contr.sum", "contr.poly"))
rm(list = ls())

# ---- Set Analysis Variable ----
analysis_variable <- "NestLikelihood"

# ---- Load and Preprocess Data ----
filename <- paste0("TableLmeForR-Genotype-Natalia-", analysis_variable, ".txt")
cat("Loading data from:", filename, "\n")
alldata <- read.csv(filename)

alldata <- within(alldata, {
  MouseID   <- factor(MouseID)
  Sex       <- factor(Sex, levels = c("F", "M"))
  Genotype  <- factor(Genotype, levels = c("Control", "Ablated"))
  Substance <- factor(Substance, levels = c("None", "Saline"))
  AgeBin    <- factor(AgeBin, levels = c("0-6mo", "6-9mo", "9-17mo"))
  LightDark <- factor(LightDark, levels = c("Dark", "Light"))
  DayFactor <- factor(Day, ordered = TRUE, levels = c("1", "2", "3"))
})

subdata <- alldata %>% filter(Substance == "None")  # Keep all AgeBins

# ---- Raw Data Plot ----
raw_plot <- ggplot(subdata, aes(x = LightDark, y = Value, color = Sex)) +
  geom_boxplot() +
  facet_wrap(~ DayFactor) +
  labs(
    title = paste("Raw", analysis_variable, "Data"),
    x = "Day",
    y = paste(analysis_variable, "Value")
  ) +
  theme_pubr()

ggsave(
  filename = paste0(analysis_variable, "_Raw_Data_Plot_Natalia.png"),
  plot = raw_plot,
  width = 10,
  height = 7
)
print(raw_plot)

# ---- Transformations ----
ihs_transform <- function(y, theta) {
  if (theta <= 0) stop("Theta must be greater than 0")
  log(theta * y + sqrt((theta^2 * y^2) + 1)) / theta
}

optimize_theta <- function(theta, data) {
  response_ihs <- ihs_transform(data$RespShifted, theta)
  model <- glmmTMB(
    response_ihs ~ Genotype + LightDark + DayFactor +
      Genotype:LightDark + Genotype:DayFactor + LightDark:DayFactor +
      (1 | MouseID),
    family = beta_family(link = "logit"),
    data = data
  )
  return(-logLik(model))
}

# ---- Prepare Data for Transformation ----
N <- nrow(subdata)
epsilon <- 0.0001

subdata <- subdata %>%
  mutate(
    Resp         = Value,
    RespShifted  = Value + 0.001,
    Resp_scaled  = (Value * (N - 1) + epsilon) / N
  )

# ---- Optimize Theta ----
opt_result <- optimize(
  f = optimize_theta,
  interval = c(0.01, 10),
  data = subdata
)

theta_optimal <- opt_result$minimum
cat("Optimized Theta:", theta_optimal, "\n")

# ---- Apply Transformations ----
subdata <- subdata %>%
  mutate(
    LogResp     = log(RespShifted),
    SqrtResp    = sqrt(RespShifted),
    InvResp     = 1 / RespShifted,
    LogitResp   = log(Resp_scaled / (1 - Resp_scaled)),
    IHSTransResp = ihs_transform(RespShifted, theta_optimal)
  )

# ---- Visualize Transformations ----
histograms <- list(
  ggplot(subdata, aes(x = RespShifted)) +
    geom_histogram(bins = 30, fill = "skyblue", color = "black") +
    labs(title = "Shifted Data", x = "RespShifted", y = "Count") +
    theme_minimal(),
  ggplot(subdata, aes(x = LogResp)) +
    geom_histogram(bins = 30, fill = "lightgreen", color = "black") +
    labs(title = "Log Transformation") + theme_minimal(),
  ggplot(subdata, aes(x = SqrtResp)) +
    geom_histogram(bins = 30, fill = "coral", color = "black") +
    labs(title = "Square Root Transformation") + theme_minimal(),
  ggplot(subdata, aes(x = InvResp)) +
    geom_histogram(bins = 30, fill = "gold", color = "black") +
    labs(title = "Reciprocal Transformation") + theme_minimal(),
  ggplot(subdata, aes(x = LogitResp)) +
    geom_histogram(bins = 30, fill = "orchid", color = "black") +
    labs(title = "Logit Transformation") + theme_minimal(),
  ggplot(subdata, aes(x = IHSTransResp)) +
    geom_histogram(bins = 30, fill = "steelblue", color = "black") +
    labs(title = "IHS Transformation") + theme_minimal()
)

combined_histograms <- wrap_plots(histograms, ncol = 2)

ggsave(
  filename = paste0(analysis_variable, "_Transformed_Data_Histograms_Natalia.png"),
  plot = combined_histograms,
  width = 14,
  height = 10
)
print(combined_histograms)

# ---- Fit Models ----
models <- list(
  "IHS" = glmmTMB(
    IHSTransResp ~ Genotype + LightDark + DayFactor +
      Genotype:LightDark + Genotype:DayFactor + LightDark:DayFactor +
      (1 | MouseID),
    family = beta_family(link = "logit"),
    data = subdata
  )
)

# ---- Diagnostics ----
for (name in names(models)) {
  model <- models[[name]]
  residuals <- resid(model, type = "pearson")
  fitted_vals <- predict(model, type = "response")
  
  png(paste0(analysis_variable, "_", name, "_Diagnostics_Natalia.png"), width = 800, height = 600)
  par(mfrow = c(1, 3))
  hist(residuals, main = paste("Residuals Histogram (", name, ")"), xlab = "Residuals")
  qqnorm(residuals)
  qqline(residuals, col = "red")
  plot(fitted_vals, residuals,
       main = paste("Residuals vs Fitted (", name, ")"),
       xlab = "Fitted", ylab = "Residuals")
  abline(h = 0, col = "red")
  dev.off()
}

# ---- Type III ANOVA ----
selected_model <- models[["IHS"]]
anova_results <- car::Anova(selected_model, type = "III")
print(anova_results)

write.csv(anova_results, paste0(analysis_variable, "_IHS_ANOVA_Natalia.csv"))

# ---- Contrasts and EMMeans ----
interaction_pairs <- list(
  Genotype_LightDark = c("Genotype", "LightDark"),
  Genotype_DayFactor = c("Genotype", "DayFactor"),
  LightDark_DayFactor = c("LightDark", "DayFactor")
)

custom_contrasts <- list(
  Genotype_LightDark = list(
    "Control vs Ablated in Dark" = c(1, -1, 0, 0),
    "Control vs Ablated in Light" = c(0, 0, 1, -1),
    "Control Dark vs Light" = c(1, 0, -1, 0),
    "Ablated Dark vs Light" = c(0, 1, 0, -1)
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

# ---- Loop for EMMeans and Contrasts ----
for (name in names(interaction_pairs)) {
  vars <- interaction_pairs[[name]]
  emm <- emmeans(selected_model, as.formula(paste("~", paste(vars, collapse = "*"))))
  
  write.csv(as.data.frame(emm),
            paste0(analysis_variable, "_EMMeans_", name, "_Natalia.csv"))
  
  contrast_res <- contrast(emm, method = custom_contrasts[[name]], adjust = "sidak")
  write.csv(as.data.frame(contrast_res),
            paste0(analysis_variable, "_Contrasts_", name, "_Natalia.csv"))
  print(contrast_res)
}

# ---- Plot EMMeans ----
emmip_plot <- emmip(
  selected_model,
  Genotype ~ LightDark * DayFactor,
  CIs = TRUE, dodge = 0.15
)

final_plot <- emmip_plot +
  theme_pubr() +
  scale_color_manual(values = c("black", "#BF00FF")) +
  theme(
    axis.title.x = element_blank(),
    axis.title.y = element_text(size = 30, face = "bold"),
    axis.text = element_text(size = 28, face = "bold"),
    legend.title = element_text(size = 30),
    legend.text = element_text(size = 28)
  ) +
  labs(
    y = "Nest Likelihood (IHS)",
    color = "Genotype"
  )

ggsave(
  filename = paste0(analysis_variable, "_IHS_Interaction_Plot_Natalia.png"),
  plot = final_plot,
  width = 10,
  height = 6.5,
  dpi = 1200
)

print(final_plot)
