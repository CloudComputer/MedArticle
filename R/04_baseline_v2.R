# ==============================================================================
# 04_baseline_v2.R - 基线特征描述统计（Table 1）
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)

# 加载筛选后的数据
drugs <- c("perampanel", "lacosamide", "brivaracetam")
data_list <- list()

for (drug in drugs) {
  path <- file.path(PATH_DATA_PRO, paste0("faers_", drug, "_filtered_all.rds"))
  if (file.exists(path)) {
    data_list[[drug]] <- readRDS(path)
    message(sprintf("[Baseline] 加载 %s: %d 条报告",
                    DRUG_DEFINITIONS[[drug]]$label,
                    nrow(data_list[[drug]]$demo)))
  }
}

# ------------------------------------------------------------------------------
# 计算基线特征
# ------------------------------------------------------------------------------
calc_baseline <- function(data, drug_label) {
  demo <- data$demo
  drug <- data$drug
  reac <- data$reac
  outc <- data$outc

  # 性别分布
  sex_dist <- demo[, .N, by = GNDR_COD]
  sex_male <- sex_dist[GNDR_COD == "M", N]
  sex_male <- ifelse(is.na(sex_male), 0, sex_male)
  sex_female <- sex_dist[GNDR_COD == "F", N]
  sex_female <- ifelse(is.na(sex_female), 0, sex_female)

  # 年龄统计
  age_mean <- demo[, mean(age_in_years, na.rm = TRUE)]
  age_sd <- demo[, sd(age_in_years, na.rm = TRUE)]
  age_median <- demo[, median(age_in_years, na.rm = TRUE)]
  age_range <- demo[, paste(range(age_in_years, na.rm = TRUE), collapse = "-")]

  # 年龄分层（全年龄 8 层，单一事实来源 AGE_GROUPS）
  age_group <- classify_age_group(demo$age_in_years)
  age_groups <- setNames(
    vapply(names(AGE_GROUPS), function(k) sum(age_group == k, na.rm = TRUE), integer(1)),
    names(AGE_GROUPS)
  )

  # 报告者国家（前5）
  reporter_countries <- demo[, .N, by = OCCR_COUNTRY][order(-N)][1:5]

  # 严重结局（基于OUTC_COD）
  # OUTC_COD: DE=Death, LT=Life Threatening, HO=Hospitalization,
  #           DS=Disability, RI=Required Intervention
  serious_codes <- c("DE", "LT", "HO", "DS", "RI")
  serious_count <- outc[toupper(OUTC_COD) %in% serious_codes, length(unique(PRIMARYID))]

  # 不良反应类型分布
  reac_dist <- reac[, .N, by = PT][order(-N)][1:10]

  list(
    drug = drug_label,
    n_reports = nrow(demo),
    n_male = sex_male,
    n_female = sex_female,
    pct_male = round(sex_male / nrow(demo) * 100, 1),
    age_mean = round(age_mean, 1),
    age_sd = round(age_sd, 1),
    age_median = round(age_median, 1),
    age_range = age_range,
    age_groups = age_groups,
    n_serious = serious_count,
    top_reactions = reac_dist,
    top_countries = reporter_countries
  )
}

# 计算各药物的基线特征
baseline_results <- lapply(names(data_list), function(drug) {
  calc_baseline(data_list[[drug]], DRUG_DEFINITIONS[[drug]]$label)
})
names(baseline_results) <- names(data_list)

# ------------------------------------------------------------------------------
# 输出Table 1
# ------------------------------------------------------------------------------
message("\n")
message(strrep("=", 80))
message("Table 1. 基线特征")
message(strrep("=", 80))

# 表头
cat(sprintf("%-20s %15s %15s %15s\n", "特征", "Perampanel", "Lacosamide", "Brivaracetam"))
cat(strrep("-", 65), "\n")

# 报告数
cat(sprintf("%-20s %15d %15d %15d\n", "报告数 (N)",
            baseline_results$perampanel$n_reports,
            baseline_results$lacosamide$n_reports,
            baseline_results$brivaracetam$n_reports))

# 性别
cat(sprintf("%-20s %15s %15s %15s\n", "性别, n (%)", "", "", ""))
cat(sprintf("  %-18s %15s %15s %15s\n", "男性",
            sprintf("%d (%.1f%%)", baseline_results$perampanel$n_male, baseline_results$perampanel$pct_male),
            sprintf("%d (%.1f%%)", baseline_results$lacosamide$n_male, baseline_results$lacosamide$pct_male),
            sprintf("%d (%.1f%%)", baseline_results$brivaracetam$n_male, baseline_results$brivaracetam$pct_male)))
cat(sprintf("  %-18s %15d %15d %15d\n", "女性",
            baseline_results$perampanel$n_female,
            baseline_results$lacosamide$n_female,
            baseline_results$brivaracetam$n_female))

# 年龄
cat(sprintf("%-20s %15s %15s %15s\n", "年龄 (岁)", "", "", ""))
cat(sprintf("  %-18s %15s %15s %15s\n", "均值 ± 标准差",
            sprintf("%.1f ± %.1f", baseline_results$perampanel$age_mean, baseline_results$perampanel$age_sd),
            sprintf("%.1f ± %.1f", baseline_results$lacosamide$age_mean, baseline_results$lacosamide$age_sd),
            sprintf("%.1f ± %.1f", baseline_results$brivaracetam$age_mean, baseline_results$brivaracetam$age_sd)))
cat(sprintf("  %-18s %15s %15s %15s\n", "中位数",
            sprintf("%.1f", baseline_results$perampanel$age_median),
            sprintf("%.1f", baseline_results$lacosamide$age_median),
            sprintf("%.1f", baseline_results$brivaracetam$age_median)))
cat(sprintf("  %-18s %15s %15s %15s\n", "范围",
            baseline_results$perampanel$age_range,
            baseline_results$lacosamide$age_range,
            baseline_results$brivaracetam$age_range))

# 年龄分层（全年龄 8 层）
cat(sprintf("%-20s %15s %15s %15s\n", "年龄分层, n", "", "", ""))
for (k in names(AGE_GROUPS)) {
  cat(sprintf("  %-18s %15d %15d %15d\n", AGE_GROUPS[[k]]$label_cn,
              baseline_results$perampanel$age_groups[[k]],
              baseline_results$lacosamide$age_groups[[k]],
              baseline_results$brivaracetam$age_groups[[k]]))
}

# 严重结局
cat(sprintf("%-20s %15d %15d %15d\n", "严重结局, n",
            baseline_results$perampanel$n_serious,
            baseline_results$lacosamide$n_serious,
            baseline_results$brivaracetam$n_serious))

cat("\n")

# ------------------------------------------------------------------------------
# 输出常见不良反应
# ------------------------------------------------------------------------------
message("\n")
message(strrep("=", 80))
message("常见不良反应 (Top 10)")
message(strrep("=", 80))

for (drug in names(baseline_results)) {
  message(sprintf("\n%s:", baseline_results[[drug]]$drug))
  top_reac <- baseline_results[[drug]]$top_reactions
  for (i in seq_len(nrow(top_reac))) {
    cat(sprintf("  %2d. %-50s %5d\n", i, top_reac$PT[i], top_reac$N[i]))
  }
}

# 保存结果
saveRDS(baseline_results, file.path(PATH_DATA_PRO, "baseline_results.rds"), compress = "gzip")
message("\n[Baseline] 结果已保存至 data/processed/baseline_results.rds")
