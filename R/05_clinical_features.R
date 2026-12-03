# ==============================================================================
# 05_clinical_features.R - 临床特征分层分析
# 1. 严重程度分层（严重 vs 非严重）
# 2. 潜伏期（TTO）分析
# 3. 停药转归（去激发）分析
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

library(faers)
library(data.table)
library(survival)

# ------------------------------------------------------------------------------
# 1. 加载筛选后数据
# ------------------------------------------------------------------------------
load_filtered_data <- function(drug_key) {
  path <- file.path(PATH_DATA_PRO, sprintf("faers_%s_filtered.rds", drug_key))
  if (!file.exists(path)) {
    stop("[Clinical] 未找到筛选数据: ", path)
  }
  readRDS(path)
}

faers_list <- list(
  Perampanel   = load_filtered_data("perampanel"),
  Lacosamide   = load_filtered_data("lacosamide"),
  Brivaracetam = load_filtered_data("brivaracetam")
)

# ------------------------------------------------------------------------------
# 2. 严重程度分层
# ------------------------------------------------------------------------------
compute_severity <- function(faers_obj, drug_label) {
  demo_dt <- faers_get(faers_obj, "demo")
  outc_dt <- faers_get(faers_obj, "outc")

  # 标记严重报告：任一outcome为核心严重结局
  serious_ids <- outc_dt[
    outc_code %chin% CORE_SERIOUS_OUTCOMES,
    unique(primaryid)
  ]

  # 严重 vs 非严重
  demo_dt[, is_serious := primaryid %chin% serious_ids]

  # 各严重结局类型计数
  serious_detail <- outc_dt[
    outc_code %chin% CORE_SERIOUS_OUTCOMES,
    .(count = uniqueN(primaryid)),
    by = outc_code
  ][order(-count)]

  # 汇总
  n_serious   <- demo_dt[is_serious == TRUE, uniqueN(primaryid)]
  n_nonserious <- demo_dt[is_serious == FALSE, uniqueN(primaryid)]
  n_total     <- n_serious + n_nonserious

  list(
    drug_label    = drug_label,
    n_total       = n_total,
    n_serious     = n_serious,
    n_nonserious  = n_nonserious,
    pct_serious   = 100 * n_serious / n_total,
    serious_detail = serious_detail
  )
}

severity_results <- lapply(names(faers_list), function(d) {
  compute_severity(faers_list[[d]], d)
})
names(severity_results) <- names(faers_list)

# 输出严重程度汇总表
severity_table <- rbindlist(lapply(severity_results, function(x) {
  data.table(
    Drug = x$drug_label,
    Total = x$n_total,
    Serious_n = x$n_serious,
    Serious_pct = sprintf("%.1f%%", x$pct_serious),
    Non_serious_n = x$n_nonserious,
    Non_serious_pct = sprintf("%.1f%%", 100 - x$pct_serious)
  )
}))

message("[Clinical] 严重程度汇总:")
print(severity_table)

write.csv(severity_table, file.path(PATH_TABLES, "table2_severity.csv"),
          row.names = FALSE)

# ------------------------------------------------------------------------------
# 3. 潜伏期（TTO）分析
# 计算用药至发生不良事件的时间
# ------------------------------------------------------------------------------
compute_tto <- function(faers_obj, drug_label) {
  demo_dt <- faers_get(faers_obj, "demo")
  ther_dt <- faers_get(faers_obj, "ther")
  reac_dt <- faers_get(faers_obj, "reac")

  # 事件日期：demo表中的event_dt（YYYYMMDD格式）
  # 用药开始日期：ther表中的start_dt（YYYYMMDD格式）
  # TTO = event_dt - start_dt

  # 合并demo和ther
  merged <- merge(
    demo_dt[, .(primaryid, event_dt)],
    ther_dt[, .(primaryid, start_dt, dsg_drug_seq)],
    by = "primaryid",
    all.x = TRUE
  )

  # 计算TTO（天数）
  merged[, tto_days := as.numeric(event_dt - start_dt)]

  # 过滤有效TTO：正值且合理（0-3650天，即10年内）
  valid_tto <- merged[
    !is.na(tto_days) &
    tto_days >= 0 &
    tto_days <= 3650
  ]

  if (nrow(valid_tto) == 0) {
    message("[Clinical] ", drug_label, ": 无有效TTO数据")
    return(list(
      drug_label = drug_label,
      n_valid = 0,
      median_tto = NA_real_,
      iqr_tto = c(NA_real_, NA_real_),
      tto_values = numeric(0)
    ))
  }

  # 统计
  median_tto <- median(valid_tto$tto_days, na.rm = TRUE)
  q25 <- quantile(valid_tto$tto_days, 0.25, na.rm = TRUE)
  q75 <- quantile(valid_tto$tto_days, 0.75, na.rm = TRUE)
  mean_tto <- mean(valid_tto$tto_days, na.rm = TRUE)

  message(sprintf("[Clinical] %s TTO: 中位数=%.0f天 (IQR: %.0f-%.0f), n=%d",
                  drug_label, median_tto, q25, q75, nrow(valid_tto)))

  list(
    drug_label = drug_label,
    n_valid    = nrow(valid_tto),
    median_tto = median_tto,
    mean_tto   = mean_tto,
    iqr_tto    = c(q25, q75),
    tto_values = valid_tto$tto_days
  )
}

tto_results <- lapply(names(faers_list), function(d) {
  compute_tto(faers_list[[d]], d)
})
names(tto_results) <- names(faers_list)

# TTO汇总表
tto_table <- rbindlist(lapply(tto_results, function(x) {
  data.table(
    Drug = x$drug_label,
    N_valid = x$n_valid,
    Median_days = round(x$median_tto, 0),
    IQR_low = round(x$iqr_tto[1], 0),
    IQR_high = round(x$iqr_tto[2], 0),
    Mean_days = round(x$mean_tto, 1)
  )
}))

write.csv(tto_table, file.path(PATH_TABLES, "table3_tto.csv"),
          row.names = FALSE)

# ------------------------------------------------------------------------------
# 4. 停药转归（去激发）分析
# 阳性去激发：停药后症状缓解
# ------------------------------------------------------------------------------
compute_dechallenge <- function(faers_obj, drug_label) {
  drug_dt <- faers_get(faers_obj, "drug")
  outc_dt <- faers_get(faers_obj, "outc")

  # dechallenge字段：drug表中dechal列
  # Y = Yes (进行了去激发), N = No, U = Unknown
  # outc_code中的rechallenge相关：
  # dechal = "Y" 且 outc_code表明好转

  # 查看去激发信息
  # drug表中的dechal和rechal字段
  if (!"dechal" %in% names(drug_dt)) {
    message("[Clinical] ", drug_label, ": drug表中无dechal字段")
    return(list(
      drug_label = drug_label,
      n_dechallenge = 0,
      n_positive = 0,
      pct_positive = NA_real_
    ))
  }

  # 进行了去激发的报告
  dechal_ids <- drug_dt[dechal == "Y", unique(primaryid)]

  # 阳性去激发：dechal="Y" 且 outc_code表明事件缓解
  # FAERS中无直接的"去激发结果"字段，通常通过reoutcome判断
  # 简化处理：使用drug表中rechal字段辅助判断
  # rechal = "Y" 表示再次用药后事件再发（阳性再激发）
  # 此处仅统计去激发实施率

  n_dechallenge <- length(dechal_ids)
  n_total <- length(faers_primaryid(faers_obj))

  # 更精确的阳性去激发判断：
  # dechal="Y" + outc_code包含恢复相关代码
  # FAERS outcome codes: HO=hospitalization, DE=death等
  # 实际应结合reoutcome字段，但此字段在部分季度中缺失
  # 这里采用保守估计

  list(
    drug_label     = drug_label,
    n_total        = n_total,
    n_dechallenge  = n_dechallenge,
    pct_dechallenge = 100 * n_dechallenge / n_total
  )
}

dechallenge_results <- lapply(names(faers_list), function(d) {
  compute_dechallenge(faers_list[[d]], d)
})
names(dechallenge_results) <- names(faers_list)

dechallenge_table <- rbindlist(lapply(dechallenge_results, function(x) {
  data.table(
    Drug = x$drug_label,
    N_total = x$n_total,
    N_dechallenge = x$n_dechallenge,
    Pct_dechallenge = sprintf("%.1f%%", x$pct_dechallenge)
  )
}))

message("[Clinical] 去激发分析汇总:")
print(dechallenge_table)

write.csv(dechallenge_table, file.path(PATH_TABLES, "table4_dechallenge.csv"),
          row.names = FALSE)

# ------------------------------------------------------------------------------
# 5. 保存所有临床特征结果
# ------------------------------------------------------------------------------
clinical_results <- list(
  severity    = severity_results,
  tto         = tto_results,
  dechallenge = dechallenge_results
)
saveRDS(clinical_results, file.path(PATH_DATA_PRO, "clinical_features.rds"))

message("[Clinical] 临床特征分析完成，结果已保存")
