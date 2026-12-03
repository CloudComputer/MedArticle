# ==============================================================================
# 05_clinical_features_v2.R - 临床特征分层分析
# 分析内容：严重程度、潜伏期(TTO)、停药转归(去激发)
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)

message("[Clinical] 开始临床特征分析...")

# 加载筛选后的数据
drugs <- c("perampanel", "lacosamide", "brivaracetam")
data_list <- list()

for (drug in drugs) {
  path <- file.path(PATH_DATA_PRO, paste0("faers_", drug, "_filtered_all.rds"))
  if (file.exists(path)) {
    data_list[[drug]] <- readRDS(path)
  }
}

# ------------------------------------------------------------------------------
# 1. 严重程度分析
# ------------------------------------------------------------------------------
message("\n[Clinical] 1. 严重程度分析...")

analyze_severity <- function(data, drug_label) {
  demo <- data$demo
  outc <- data$outc

  # OUTC_COD含义：
  # DE = Death (死亡)
  # LT = Life Threatening (危及生命)
  # HO = Hospitalization (住院)
  # DS = Disability (残疾)
  # RI = Required Intervention (需要干预)
  # OT = Other (其他)

  # 统计各类严重结局的报告数
  severity_counts <- outc[, .(
    n_reports = length(unique(PRIMARYID))
  ), by = OUTC_COD]

  # 添加描述
  severity_desc <- data.table(
    OUTC_COD = c("DE", "LT", "HO", "DS", "RI", "OT"),
    Description = c("死亡", "危及生命", "住院", "残疾", "需要干预", "其他")
  )
  severity_counts <- merge(severity_counts, severity_desc, by = "OUTC_COD", all.x = TRUE)

  # 计算有严重结局的报告数（排除OT）
  serious_codes <- c("DE", "LT", "HO", "DS", "RI")
  n_serious <- outc[toupper(OUTC_COD) %in% serious_codes, length(unique(PRIMARYID))]
  n_total <- nrow(demo)

  list(
    drug = drug_label,
    n_total = n_total,
    n_serious = n_serious,
    pct_serious = round(n_serious / n_total * 100, 1),
    severity_detail = severity_counts[order(-n_reports)]
  )
}

severity_results <- lapply(names(data_list), function(drug) {
  analyze_severity(data_list[[drug]], DRUG_DEFINITIONS[[drug]]$label)
})
names(severity_results) <- names(data_list)

# 输出严重程度结果
message("\n严重程度分布:")
for (drug in names(severity_results)) {
  res <- severity_results[[drug]]
  message(sprintf("\n%s: %d/%d (%.1f%%) 严重结局",
                  res$drug, res$n_serious, res$n_total, res$pct_serious))
  if (nrow(res$severity_detail) > 0) {
    for (i in seq_len(nrow(res$severity_detail))) {
      row <- res$severity_detail[i]
      desc <- ifelse(is.na(row$Description), row$OUTC_COD, row$Description)
      message(sprintf("  - %s: %d", desc, row$n_reports))
    }
  }
}

# ------------------------------------------------------------------------------
# 2. 潜伏期分析 (Time to Onset, TTO)
# FAERS中EVENT_DT字段记录事件发生日期
# 通过事件日期与报告日期的差异估算潜伏期
# ------------------------------------------------------------------------------
message("\n[Clinical] 2. 潜伏期分析...")

analyze_tto <- function(data, drug_label) {
  demo <- data$demo

  # EVENT_DT格式：YYYYMM 或 YYYYMMDD
  # 提取年份和月份
  demo[, event_year := as.integer(substr(as.character(EVENT_DT), 1, 4))]
  demo[, event_month := as.integer(substr(as.character(EVENT_DT), 5, 6))]

  # REPT_DT格式：YYYYMMDD
  demo[, rept_year := as.integer(substr(as.character(REPT_DT), 1, 4))]
  demo[, rept_month := as.integer(substr(as.character(REPT_DT), 5, 6))]

  # 计算大致潜伏期（月份差异）
  demo[!is.na(event_year) & !is.na(rept_year),
       tto_months := (rept_year - event_year) * 12 + (rept_month - event_month)]

  # 过滤异常值（潜伏期应在0-120个月之间）
  demo[tto_months < 0 | tto_months > 120, tto_months := NA]

  tto_stats <- demo[!is.na(tto_months), .(
    n = .N,
    median = median(tto_months),
    q1 = quantile(tto_months, 0.25),
    q3 = quantile(tto_months, 0.75),
    min = min(tto_months),
    max = max(tto_months)
  )]

  list(
    drug = drug_label,
    n_with_tto = ifelse(nrow(tto_stats) > 0, tto_stats$n, 0),
    median_tto = ifelse(nrow(tto_stats) > 0, tto_stats$median, NA),
    q1_tto = ifelse(nrow(tto_stats) > 0, tto_stats$q1, NA),
    q3_tto = ifelse(nrow(tto_stats) > 0, tto_stats$q3, NA),
    range_tto = ifelse(nrow(tto_stats) > 0,
                       sprintf("%.0f-%.0f", tto_stats$min, tto_stats$max), "N/A")
  )
}

tto_results <- lapply(names(data_list), function(drug) {
  analyze_tto(data_list[[drug]], DRUG_DEFINITIONS[[drug]]$label)
})
names(tto_results) <- names(data_list)

# 输出潜伏期结果
message("\n潜伏期分析结果:")
for (drug in names(tto_results)) {
  res <- tto_results[[drug]]
  if (res$n_with_tto > 0) {
    message(sprintf("%s: 中位潜伏期 %.0f 月 (IQR: %.0f-%.0f, 范围: %s 月, n=%d)",
                    res$drug, res$median_tto, res$q1_tto, res$q3_tto,
                    res$range_tto, res$n_with_tto))
  } else {
    message(sprintf("%s: 无有效潜伏期数据", res$drug))
  }
}

# ------------------------------------------------------------------------------
# 3. 停药转归分析 (Dechallenge)
# FAERS中无直接的停药转归信息，通过rpsr表（报告源）间接推断
# ------------------------------------------------------------------------------
message("\n[Clinical] 3. 停药转归分析...")

analyze_dechallenge <- function(data, drug_label) {
  demo <- data$demo
  reac <- data$reac

  # 目标事件（攻击行为 + 自杀相关 PT，来自 00_config 的 PT_AGGRESSION/PT_SUICIDALITY）
  target_pattern <- pt_to_regex(c(PT_AGGRESSION, PT_SUICIDALITY))

  reac[, is_target := grepl(target_pattern, PT)]
  target_reac <- reac[is_target == TRUE]

  # 统计目标事件报告数
  n_target_reports <- target_reac[, length(unique(PRIMARYID))]

  list(
    drug = drug_label,
    n_target_reports = n_target_reports,
    note = "停药转归信息需结合临床资料进一步分析"
  )
}

dechallenge_results <- lapply(names(data_list), function(drug) {
  analyze_dechallenge(data_list[[drug]], DRUG_DEFINITIONS[[drug]]$label)
})
names(dechallenge_results) <- names(data_list)

# 输出停药转归结果
message("\n停药转归分析结果:")
for (drug in names(dechallenge_results)) {
  res <- dechallenge_results[[drug]]
  message(sprintf("%s: %d 份目标事件报告 (%s)",
                  res$drug, res$n_target_reports, res$note))
}

# ------------------------------------------------------------------------------
# 保存结果
# ------------------------------------------------------------------------------
clinical_results <- list(
  severity = severity_results,
  tto = tto_results,
  dechallenge = dechallenge_results
)

saveRDS(clinical_results, file.path(PATH_DATA_PRO, "clinical_results.rds"), compress = "gzip")
message("\n[Clinical] 结果已保存至 data/processed/clinical_results.rds")
