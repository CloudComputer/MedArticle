# ==============================================================================
# 08_visualization.R - 可视化模块
# 1. 基线特征对比图
# 2. ROR/PRR森林图
# 3. TTO时间分布图
# 4. 信号检测热力图
# 5. 亚组分析森林图
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

library(ggplot2)
library(data.table)
library(scales)

# 全局绘图主题
theme_publication <- theme_minimal(base_size = 12) +
  theme(
    panel.grid.minor = element_blank(),
    legend.position = "bottom",
    plot.title = element_text(face = "bold", hjust = 0.5),
    axis.text = element_text(size = 10),
    axis.title = element_text(size = 11)
  )

# 配色方案
drug_colors <- c(
  "Perampanel"   = "#E64B35",
  "Lacosamide"   = "#4DBBD5",
  "Brivaracetam" = "#00A087"
)

event_colors <- c(
  "Aggression"  = "#F39B7F",
  "Suicidality" = "#8491B4"
)

# ------------------------------------------------------------------------------
# 1. 基线特征对比图
# ------------------------------------------------------------------------------
plot_baseline_bar <- function(baseline_results) {
  baseline_path <- file.path(PATH_DATA_PRO, "baseline_results.rds")
  if (!file.exists(baseline_path)) {
    message("[Viz] 未找到基线特征数据，跳过绘图")
    return(invisible(NULL))
  }
  baseline_results <- readRDS(baseline_path)

  # 性别分布对比
  sex_data <- rbindlist(lapply(names(baseline_results), function(d) {
    x <- baseline_results[[d]]
    data.table(
      Drug = d,
      Male = x$sex_male,
      Female = x$sex_female,
      Unknown = x$sex_unknown
    )
  }))

  sex_long <- melt(sex_data, id.vars = "Drug",
                    variable.name = "Sex", value.name = "Count")
  sex_long[, Pct := Count / sum(Count) * 100, by = Drug]

  p_sex <- ggplot(sex_long, aes(x = Drug, y = Pct, fill = Sex)) +
    geom_bar(stat = "identity", position = "stack", width = 0.6) +
    scale_fill_manual(values = c("Male" = "#4DBBD5", "Female" = "#E64B35",
                                  "Unknown" = "grey70")) +
    labs(x = "", y = "Percentage (%)", fill = "Sex",
         title = "Sex Distribution by Drug") +
    theme_publication

  ggsave(file.path(PATH_FIGURES, "fig1_sex_distribution.png"),
         p_sex, width = 6, height = 5, dpi = 300)

  # 年龄分布箱线图
  load_filtered_data <- function(drug_key) {
    path <- file.path(PATH_DATA_PRO, sprintf("faers_%s_filtered.rds", drug_key))
    readRDS(path)
  }

  age_data <- rbindlist(lapply(names(DRUG_DEFINITIONS), function(dk) {
    faers_obj <- load_filtered_data(dk)
    demo_dt <- faers_get(faers_obj, "demo")
    data.table(
      Drug = DRUG_DEFINITIONS[[dk]]$label,
      Age = demo_dt$age_in_years
    )
  }))

  p_age <- ggplot(age_data[!is.na(Age)], aes(x = Drug, y = Age, fill = Drug)) +
    geom_boxplot(width = 0.5, outlier.alpha = 0.3) +
    scale_fill_manual(values = drug_colors) +
    labs(x = "", y = "Age (years)", title = "Age Distribution by Drug") +
    theme_publication + theme(legend.position = "none")

  ggsave(file.path(PATH_FIGURES, "fig2_age_distribution.png"),
         p_age, width = 6, height = 5, dpi = 300)
}

plot_baseline_bar()

# ------------------------------------------------------------------------------
# 2. ROR/PRR森林图
# ------------------------------------------------------------------------------
plot_forest <- function(signal_table_path) {
  if (!file.exists(signal_table_path)) {
    message("[Viz] 未找到信号检测数据，跳过森林图")
    return(invisible(NULL))
  }
  signal_table <- fread(signal_table_path)

  # ROR森林图
  signal_table[, label := paste0(Drug, " - ", Event)]
  signal_table <- signal_table[order(Drug, Event)]

  p_ror <- ggplot(signal_table[!is.na(ROR)],
                   aes(x = ROR, y = reorder(label, ROR), color = Drug)) +
    geom_point(size = 3) +
    geom_errorbarh(aes(xmin = ROR_CI_Low, xmax = ROR_CI_High),
                    height = 0.2, linewidth = 0.8) +
    geom_vline(xintercept = 1, linetype = "dashed", color = "grey40") +
    scale_color_manual(values = drug_colors) +
    scale_x_log10() +
    labs(x = "ROR (95% CI)", y = "", color = "Drug",
         title = "Reporting Odds Ratio (ROR) Forest Plot") +
    theme_publication

  ggsave(file.path(PATH_FIGURES, "fig3_ror_forest.png"),
         p_ror, width = 8, height = 5, dpi = 300)

  # PRR森林图
  p_prr <- ggplot(signal_table[!is.na(PRR)],
                   aes(x = PRR, y = reorder(label, PRR), color = Drug)) +
    geom_point(size = 3) +
    geom_errorbarh(aes(xmin = PRR_CI_Low, xmax = PRR_CI_High),
                    height = 0.2, linewidth = 0.8) +
    geom_vline(xintercept = 2, linetype = "dashed", color = "grey40") +
    scale_color_manual(values = drug_colors) +
    scale_x_log10() +
    labs(x = "PRR (95% CI)", y = "", color = "Drug",
         title = "Proportional Reporting Ratio (PRR) Forest Plot") +
    theme_publication

  ggsave(file.path(PATH_FIGURES, "fig4_prr_forest.png"),
         p_prr, width = 8, height = 5, dpi = 300)
}

plot_forest(file.path(PATH_TABLES, "table5_signal_detection.csv"))

# ------------------------------------------------------------------------------
# 3. TTO时间分布图
# ------------------------------------------------------------------------------
plot_tto <- function() {
  clinical_path <- file.path(PATH_DATA_PRO, "clinical_features.rds")
  if (!file.exists(clinical_path)) {
    message("[Viz] 未找到临床特征数据，跳过TTO图")
    return(invisible(NULL))
  }
  clinical_results <- readRDS(clinical_path)
  tto_results <- clinical_results$tto

  # 合并TTO数据
  tto_data <- rbindlist(lapply(names(tto_results), function(d) {
    x <- tto_results[[d]]
    if (length(x$tto_values) > 0) {
      data.table(Drug = d, TTO_days = x$tto_values)
    } else {
      data.table(Drug = d, TTO_days = numeric(0))
    }
  }))

  if (nrow(tto_data) == 0) {
    message("[Viz] 无有效TTO数据，跳过绘图")
    return(invisible(NULL))
  }

  # 限制TTO在0-365天范围内以改善可视化
  tto_data <- tto_data[TTO_days >= 0 & TTO_days <= 365]

  p_tto <- ggplot(tto_data, aes(x = TTO_days, fill = Drug)) +
    geom_histogram(bins = 50, alpha = 0.7, position = "identity") +
    facet_wrap(~Drug, scales = "free_y", nrow = 3) +
    scale_fill_manual(values = drug_colors) +
    scale_x_continuous(breaks = seq(0, 365, 30)) +
    labs(x = "Time to Onset (days)", y = "Number of Reports",
         fill = "Drug", title = "Distribution of Time to Onset (TTO)") +
    theme_publication + theme(legend.position = "none")

  ggsave(file.path(PATH_FIGURES, "fig5_tto_distribution.png"),
         p_tto, width = 8, height = 8, dpi = 300)
}

plot_tto()

# ------------------------------------------------------------------------------
# 4. 信号检测热力图
# ------------------------------------------------------------------------------
plot_signal_heatmap <- function(signal_table_path) {
  if (!file.exists(signal_table_path)) {
    message("[Viz] 未找到信号检测数据，跳过热力图")
    return(invisible(NULL))
  }
  signal_table <- fread(signal_table_path)

  # ROR热力图
  heatmap_data <- signal_table[!is.na(ROR), .(Drug, Event, ROR)]

  if (nrow(heatmap_data) == 0) {
    message("[Viz] 无有效ROR数据，跳过热力图")
    return(invisible(NULL))
  }

  p_heatmap <- ggplot(heatmap_data, aes(x = Event, y = Drug, fill = ROR)) +
    geom_tile(color = "white", linewidth = 1) +
    geom_text(aes(label = sprintf("%.2f", ROR)), size = 4) +
    scale_fill_gradient2(low = "white", mid = "#F39B7F", high = "#E64B35",
                          midpoint = 1, trans = "log10") +
    labs(x = "", y = "", fill = "ROR",
         title = "Signal Strength Heatmap (ROR)") +
    theme_publication +
    theme(axis.text.x = element_text(angle = 30, hjust = 1))

  ggsave(file.path(PATH_FIGURES, "fig6_signal_heatmap.png"),
         p_heatmap, width = 7, height = 4, dpi = 300)
}

plot_signal_heatmap(file.path(PATH_TABLES, "table5_signal_detection.csv"))

# ------------------------------------------------------------------------------
# 5. 亚组分析森林图
# ------------------------------------------------------------------------------
plot_subgroup_forest <- function() {
  subgroup_path <- file.path(PATH_DATA_PRO, "subgroup_results.rds")
  if (!file.exists(subgroup_path)) {
    message("[Viz] 未找到亚组分析数据，跳过亚组森林图")
    return(invisible(NULL))
  }
  subgroup_results <- readRDS(subgroup_path)

  # 年龄分层森林图
  age_table <- subgroup_results$age
  if (!is.null(age_table) && nrow(age_table) > 0) {
    age_table[, label := paste0(Drug, "\n", Subgroup, " - ", Event)]
    age_table <- age_table[order(Drug, Subgroup, Event)]

    p_age_forest <- ggplot(age_table[!is.na(ROR)],
                             aes(x = ROR, y = reorder(label, ROR),
                                 color = Drug, shape = Event)) +
      geom_point(size = 3) +
      geom_errorbarh(aes(xmin = ROR_CI_Low, xmax = ROR_CI_High),
                      height = 0.2, linewidth = 0.8) +
      geom_vline(xintercept = 1, linetype = "dashed", color = "grey40") +
      scale_color_manual(values = drug_colors) +
      scale_x_log10() +
      labs(x = "ROR (95% CI)", y = "", color = "Drug", shape = "Event",
           title = "Age-Stratified ROR Forest Plot") +
      theme_publication

    ggsave(file.path(PATH_FIGURES, "fig7_age_subgroup_forest.png"),
           p_age_forest, width = 10, height = 8, dpi = 300)
  }

  # 单药vs联合森林图
  therapy_table <- subgroup_results$therapy
  if (!is.null(therapy_table) && nrow(therapy_table) > 0) {
    therapy_table[, label := paste0(Drug, "\n", Subgroup, " - ", Event)]
    therapy_table <- therapy_table[order(Drug, Subgroup, Event)]

    p_therapy_forest <- ggplot(therapy_table[!is.na(ROR)],
                                aes(x = ROR, y = reorder(label, ROR),
                                    color = Drug, shape = Subgroup)) +
      geom_point(size = 3) +
      geom_errorbarh(aes(xmin = ROR_CI_Low, xmax = ROR_CI_High),
                      height = 0.2, linewidth = 0.8) +
      geom_vline(xintercept = 1, linetype = "dashed", color = "grey40") +
      scale_color_manual(values = drug_colors) +
      scale_x_log10() +
      labs(x = "ROR (95% CI)", y = "", color = "Drug", shape = "Therapy",
           title = "Monotherapy vs Combination ROR Forest Plot") +
      theme_publication

    ggsave(file.path(PATH_FIGURES, "fig8_therapy_subgroup_forest.png"),
           p_therapy_forest, width = 10, height = 6, dpi = 300)
  }
}

plot_subgroup_forest()

message("[Viz] 所有可视化图表已保存至 output/figures/")
