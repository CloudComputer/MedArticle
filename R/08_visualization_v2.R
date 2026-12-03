# ==============================================================================
# 08_visualization_v2.R - 可视化
# 生成图表：基线特征图、年龄分布图、信号图、年龄热图、数据量对比图
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)
library(ggplot2)
library(scales)

message("[Viz] 开始生成可视化图表...")

# 设置输出目录
output_dir <- file.path(PATH_DATA_PRO, "figures")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# 加载结果数据
baseline_results <- readRDS(file.path(PATH_DATA_PRO, "baseline_results.rds"))
signal_results <- readRDS(file.path(PATH_DATA_PRO, "signal_results.rds"))
clinical_results <- readRDS(file.path(PATH_DATA_PRO, "clinical_results.rds"))
subgroup_results <- readRDS(file.path(PATH_DATA_PRO, "subgroup_results.rds"))

# 药物列表与标签（与 00_config.R 保持一致）
drugs <- names(DRUG_DEFINITIONS)
drug_labels <- sapply(drugs, function(d) DRUG_DEFINITIONS[[d]]$label)
drug_colors <- c(Perampanel = "#E41A1C", Lacosamide = "#377EB8", Brivaracetam = "#4DAF4A")

# ------------------------------------------------------------------------------
# 1. 基线特征柱状图
# 报告数 N 从 baseline_results[[drug]]$n_reports 动态读取
# ------------------------------------------------------------------------------
message("\n[Viz] 1. 生成基线特征柱状图...")

report_data <- data.table(
  Drug = drug_labels[drugs],
  N = sapply(drugs, function(d) baseline_results[[d]]$n_reports)
)
report_data[, Drug := factor(Drug, levels = drug_labels[drugs])]

p1 <- ggplot(report_data, aes(x = Drug, y = N, fill = Drug)) +
  geom_bar(stat = "identity", width = 0.6) +
  geom_text(aes(label = N), vjust = -0.5, size = 4) +
  scale_fill_manual(values = drug_colors) +
  labs(title = "各药物报告数",
       x = "药物", y = "报告数 (N)") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none",
        plot.title = element_text(hjust = 0.5, face = "bold"))

ggsave(file.path(output_dir, "fig1_report_counts.png"), p1,
       width = 6, height = 5, dpi = 300)
message("  保存: fig1_report_counts.png")

# ------------------------------------------------------------------------------
# 2. 年龄分布图
# 从 faers_<drug>_filtered_all.rds 读取 demo 年龄
# ------------------------------------------------------------------------------
message("\n[Viz] 2. 生成年龄分布图...")

age_data <- list()
for (drug in drugs) {
  path <- file.path(PATH_DATA_PRO, paste0("faers_", drug, "_filtered_all.rds"))
  if (!file.exists(path)) {
    path <- file.path(PATH_DATA_PRO, paste0("faers_", drug, "_filtered.rds"))
  }
  if (file.exists(path)) {
    data <- readRDS(path)
    age_data[[drug]] <- data$demo[, .(Drug = DRUG_DEFINITIONS[[drug]]$label, age = age_in_years)]
    message(sprintf("  加载年龄数据: %s (%s)", DRUG_DEFINITIONS[[drug]]$label, basename(path)))
  } else {
    message(sprintf("  警告: 未找到 %s 的年龄数据，跳过", DRUG_DEFINITIONS[[drug]]$label))
  }
}
age_dt <- rbindlist(age_data)

if (!is.null(age_dt) && nrow(age_dt) > 0) {
  age_dt[, Drug := factor(Drug, levels = drug_labels[drugs])]

  p2 <- ggplot(age_dt, aes(x = Drug, y = age, fill = Drug)) +
    geom_boxplot(width = 0.6, outlier.shape = 21) +
    scale_fill_manual(values = drug_colors) +
    labs(title = "年龄分布",
         x = "药物", y = "年龄 (岁)") +
    theme_minimal(base_size = 12) +
    theme(legend.position = "none",
          plot.title = element_text(hjust = 0.5, face = "bold"))

  ggsave(file.path(output_dir, "fig2_age_distribution.png"), p2,
         width = 6, height = 5, dpi = 300)
  message("  保存: fig2_age_distribution.png")
} else {
  message("  警告: 无可用年龄数据，跳过 fig2")
}

# ------------------------------------------------------------------------------
# 3. 年龄分层柱状图
# 使用 baseline_results 的 age_groups（全年龄 8 层）动态构建
# ------------------------------------------------------------------------------
message("\n[Viz] 3. 生成年龄分层柱状图...")

age_group_data <- rbindlist(lapply(drugs, function(d) {
  b <- baseline_results[[d]]
  data.table(
    Drug = b$drug,
    Age_Group = AGE_GROUP_LABELS_CN[names(b$age_groups)],
    N = as.integer(b$age_groups)
  )
}))
age_group_data[, Drug := factor(Drug, levels = drug_labels[drugs])]
age_group_data[, Age_Group := factor(Age_Group, levels = AGE_GROUP_LABELS_CN)]

p3 <- ggplot(age_group_data, aes(x = Age_Group, y = N, fill = Drug)) +
  geom_bar(stat = "identity", position = position_dodge(width = 0.8), width = 0.7) +
  scale_fill_manual(values = drug_colors) +
  labs(title = "年龄分层报告数",
       x = "年龄分层", y = "报告数 (N)") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(hjust = 0.5, face = "bold"))

ggsave(file.path(output_dir, "fig3_age_groups.png"), p3,
       width = 7, height = 5, dpi = 300)
message("  保存: fig3_age_groups.png")

# ------------------------------------------------------------------------------
# 4. 单药vs联合用药比较图
# ------------------------------------------------------------------------------
message("\n[Viz] 4. 生成单药vs联合用药比较图...")

mono_data <- rbindlist(lapply(drugs, function(d) {
  res <- subgroup_results$monotherapy[[d]]
  data.table(
    Drug = res$drug,
    Type = c("单药治疗", "联合用药"),
    N = c(res$n_monotherapy, res$n_combination)
  )
}))
mono_data[, Drug := factor(Drug, levels = drug_labels[drugs])]
mono_data[, Type := factor(Type, levels = c("单药治疗", "联合用药"))]

p4 <- ggplot(mono_data, aes(x = Drug, y = N, fill = Type)) +
  geom_bar(stat = "identity", position = position_dodge(width = 0.8), width = 0.7) +
  scale_fill_manual(values = c("#66C2A5", "#FC8D62")) +
  labs(title = "单药治疗 vs 联合用药",
       x = "药物", y = "报告数 (N)") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(hjust = 0.5, face = "bold"))

ggsave(file.path(output_dir, "fig4_monotherapy.png"), p4,
       width = 7, height = 5, dpi = 300)
message("  保存: fig4_monotherapy.png")

# ------------------------------------------------------------------------------
# 5. 严重结局比较图（Total 使用动态 N）
# ------------------------------------------------------------------------------
message("\n[Viz] 5. 生成严重结局比较图...")

severity_data <- rbindlist(lapply(drugs, function(d) {
  data.table(
    Drug = baseline_results[[d]]$drug,
    Serious = clinical_results$severity[[d]]$n_serious,
    Total = baseline_results[[d]]$n_reports
  )
}))
severity_data[, Non_Serious := Total - Serious]
severity_data[, Pct_Serious := round(Serious / Total * 100, 1)]
severity_data[, Drug := factor(Drug, levels = drug_labels[drugs])]

p5 <- ggplot(severity_data, aes(x = Drug, y = Pct_Serious, fill = Drug)) +
  geom_bar(stat = "identity", width = 0.6) +
  geom_text(aes(label = sprintf("%.1f%%", Pct_Serious)), vjust = -0.5, size = 4) +
  scale_fill_manual(values = drug_colors) +
  labs(title = "严重结局比例",
       x = "药物", y = "严重结局比例 (%)") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none",
        plot.title = element_text(hjust = 0.5, face = "bold")) +
  ylim(0, max(c(severity_data$Pct_Serious, 10)) * 1.2)

ggsave(file.path(output_dir, "fig5_severity.png"), p5,
       width = 6, height = 5, dpi = 300)
message("  保存: fig5_severity.png")

# ------------------------------------------------------------------------------
# 6. 各药物 Top15 主要不良信号
# ------------------------------------------------------------------------------
message("\n[Viz] 6. 生成各药物 Top15 主要不良信号图...")

if (all(sapply(drugs, function(d) !is.null(signal_results[[d]]$top15)))) {
  top15_list <- lapply(drugs, function(d) {
    dt <- copy(signal_results[[d]]$top15)
    dt[, Drug := DRUG_DEFINITIONS[[d]]$label]
    dt
  })
  top15_dt <- rbindlist(top15_list)
  top15_dt <- top15_dt[order(-N)]
  # 按 N 排序 PT（配合 coord_flip，使每个 facet 内信号强的位于顶部）
  top15_dt[, PT := reorder(PT, N, FUN = mean)]

  p6 <- ggplot(top15_dt, aes(x = PT, y = N, fill = Drug)) +
    geom_bar(stat = "identity") +
    geom_text(aes(label = N), hjust = -0.2, size = 3) +
    coord_flip() +
    facet_wrap(~ Drug, scales = "free_y") +
    scale_fill_manual(values = drug_colors) +
    labs(title = "各药物 Top15 主要不良信号",
         x = "不良信号 (PT)", y = "报告数 (N)") +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(hjust = 0.5, face = "bold"),
          legend.position = "none")

  ggsave(file.path(output_dir, "fig6_top15_signals.png"), p6,
         width = 9, height = 7, dpi = 300)
  message("  保存: fig6_top15_signals.png")
} else {
  message("  警告: signal_results 中缺少 top15 字段，跳过 fig6")
}

# ------------------------------------------------------------------------------
# 7. 主要不良信号 × 年龄组热图
# ------------------------------------------------------------------------------
message("\n[Viz] 7. 生成主要不良信号×年龄组热图...")

if (!is.null(subgroup_results$top15_age)) {
  age_signal_list <- lapply(drugs, function(d) {
    dt <- subgroup_results$top15_age[[d]]
    if (is.null(dt)) return(NULL)
    dt <- copy(dt)
    dt[, Drug := DRUG_DEFINITIONS[[d]]$label]
    dt
  })
  age_signal_dt <- rbindlist(age_signal_list)
  # 将 key 映射为中文标签并固定顺序
  age_signal_dt[, Age_Group := AGE_GROUP_LABELS_CN[Age_Group]]
  age_signal_dt[, Age_Group := factor(Age_Group, levels = AGE_GROUP_LABELS_CN)]
  # 按 N 排序 PT
  age_signal_dt[, PT := reorder(PT, N, FUN = mean)]

  p7 <- ggplot(age_signal_dt, aes(x = Age_Group, y = PT, fill = N)) +
    geom_tile(color = "white") +
    facet_wrap(~ Drug, scales = "free_y") +
    scale_fill_gradient(low = "#F7FBFF", high = "#08519C") +
    labs(title = "主要不良信号 × 年龄组",
         x = "年龄组", y = "不良信号 (PT)", fill = "报告数 (N)") +
    theme_minimal(base_size = 11) +
    theme(plot.title = element_text(hjust = 0.5, face = "bold"),
          panel.grid = element_blank())

  ggsave(file.path(output_dir, "fig7_top15_age_heatmap.png"), p7,
         width = 9, height = 7, dpi = 300)
  message("  保存: fig7_top15_age_heatmap.png")
} else {
  message("  警告: subgroup_results 中缺少 top15_age 字段，跳过 fig7")
}

# ------------------------------------------------------------------------------
# 8. 修改前后数据量对比
# ------------------------------------------------------------------------------
message("\n[Viz] 8. 生成修改前后数据量对比图...")

if (!is.null(signal_results$volume_comparison)) {
  vc_dt <- copy(signal_results$volume_comparison)
  vc_long <- melt(vc_dt,
                  id.vars = "Drug",
                  measure.vars = c("N_before", "N_after"),
                  variable.name = "Period",
                  value.name = "N")
  vc_long[, Period := factor(Period,
    levels = c("N_before", "N_after"),
    labels = c("修改前", "修改后"))]

  p8 <- ggplot(vc_long, aes(x = Drug, y = N, fill = Period)) +
    geom_bar(stat = "identity", position = position_dodge(width = 0.8), width = 0.7) +
    scale_fill_manual(values = c("#66C2A5", "#FC8D62")) +
    labs(title = "修改前后数据量对比",
         x = "药物", y = "报告数 (N)") +
    theme_minimal(base_size = 12) +
    theme(plot.title = element_text(hjust = 0.5, face = "bold"))

  ggsave(file.path(output_dir, "fig8_volume_comparison.png"), p8,
         width = 7, height = 5, dpi = 300)
  message("  保存: fig8_volume_comparison.png")
} else {
  message("  警告: signal_results 中缺少 volume_comparison 字段，跳过 fig8")
}

# ------------------------------------------------------------------------------
# 生成汇总报告
# ------------------------------------------------------------------------------
message("\n[Viz] 生成图表汇总...")

message("\n已生成的图表:")
message("  1. fig1_report_counts.png - 各药物报告数")
message("  2. fig2_age_distribution.png - 年龄分布")
message("  3. fig3_age_groups.png - 年龄分层报告数")
message("  4. fig4_monotherapy.png - 单药vs联合用药")
message("  5. fig5_severity.png - 严重结局比例")
message("  6. fig6_top15_signals.png - 各药物 Top15 主要不良信号")
message("  7. fig7_top15_age_heatmap.png - 主要不良信号×年龄组热图")
message("  8. fig8_volume_comparison.png - 修改前后数据量对比")

message(sprintf("\n[Viz] 所有图表已保存至: %s", output_dir))
