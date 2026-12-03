# ==============================================================================
# 06_signal_detection.R - 核心信号检测
# 利用ROR（报告比值比）和PRR（比例报告比）算法计算信号强度
# 信号判定：ROR置信区间下限 > 1 且 PRR > 2
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

library(faers)
library(data.table)

# ------------------------------------------------------------------------------
# 1. 加载数据
# ------------------------------------------------------------------------------
# 加载全量标准化去重数据（作为背景数据库）
faers_full_path <- file.path(PATH_DATA_INT, "faers_standardized_deduped.rds")
if (!file.exists(faers_full_path)) {
  stop("[Signal] 未找到全量标准化数据，请先运行 03_data_standardize.R")
}
faers_full <- readRDS(faers_full_path)

# 加载筛选后各药物子数据集
load_filtered_data <- function(drug_key) {
  path <- file.path(PATH_DATA_PRO, sprintf("faers_%s_filtered.rds", drug_key))
  if (!file.exists(path)) {
    stop("[Signal] 未找到筛选数据: ", path)
  }
  readRDS(path)
}

faers_perampanel   <- load_filtered_data("perampanel")
faers_lacosamide   <- load_filtered_data("lacosamide")
faers_brivaracetam <- load_filtered_data("brivaracetam")

# ------------------------------------------------------------------------------
# 2. 定义目标事件集
# 基于MedDRA PT构建攻击行为和自杀意念事件集
# ------------------------------------------------------------------------------
# 攻击行为事件集（小写，用于匹配）
aggression_patterns <- tolower(c(
  "aggress", "agitati", "anger", "assault", "belliger",
  "disruptive", "hostil", "impulsiv", "irritab",
  "physical assault", "verbal aggress", "behavioural disorder",
  "conduct disorder", "oppositional", "temper tantrum",
  "threatening behaviour"
))

# 自杀意念事件集
suicidality_patterns <- tolower(c(
  "suicid", "self-injur", "self-injur", "self harm", "self-harm",
  "intentional self", "intentional overdose"
))

# ------------------------------------------------------------------------------
# 3. 筛选目标事件报告
# 从各药物子集中提取包含目标事件的primaryid
# ------------------------------------------------------------------------------
extract_event_ids <- function(faers_obj, event_patterns, event_label) {
  reac_dt <- faers_get(faers_obj, "reac")

  # 匹配meddra_pt（标准化后的首选术语）
  pattern_regex <- paste(event_patterns, collapse = "|")
  matched_ids <- reac_dt[
    grepl(pattern_regex, tolower(meddra_pt)),
    unique(primaryid)
  ]

  message(sprintf("[Signal] %s: 匹配到 %d 条报告", event_label, length(matched_ids)))
  matched_ids
}

# 对每种药物提取攻击行为和自杀意念事件
drug_objs <- list(
  Perampanel   = faers_perampanel,
  Lacosamide   = faers_lacosamide,
  Brivaracetam = faers_brivaracetam
)

event_sets <- list(
  Aggression  = aggression_patterns,
  Suicidality = suicidality_patterns
)

# ------------------------------------------------------------------------------
# 4. 构建四格表并计算ROR/PRR
# ------------------------------------------------------------------------------
# 四格表结构：
# |                   | 目标ADR | 其他ADR |  合计  |
# |-------------------|---------|---------|--------|
# | 目标药物          |   a     |   b     | a+b    |
# | 其他药物          |   c     |   d     | c+d    |
# | 合计              |  a+c    |  b+d    |   n    |

build_contingency_table <- function(faers_drug, faers_full, event_ids) {
  # a: 目标药物 + 目标事件
  drug_ids  <- faers_primaryid(faers_drug)
  full_ids  <- faers_primaryid(faers_full)

  a <- length(intersect(drug_ids, event_ids))
  b <- length(setdiff(drug_ids, event_ids))
  c <- length(setdiff(event_ids, drug_ids))
  d <- length(full_ids) - a - b - c

  data.table(a = a, b = b, c = c, d = d, n = a + b + c + d)
}

# 计算ROR
compute_ror <- function(a, b, c, d, alpha = 0.05) {
  ror <- (a / b) * (d / c)
  log_ror <- log(ror)
  se_log_ror <- sqrt(1/a + 1/b + 1/c + 1/d)
  ci_low  <- exp(stats::qnorm(alpha/2, log_ror, se_log_ror))
  ci_high <- exp(stats::qnorm(1 - alpha/2, log_ror, se_log_ror))

  data.table(ror = ror, ror_ci_low = ci_low, ror_ci_high = ci_high)
}

# 计算PRR
compute_prr <- function(a, b, c, d, alpha = 0.05) {
  prr <- (a / (a + b)) / (c / (c + d))
  log_prr <- log(prr)
  se_log_prr <- sqrt(1/a - 1/(a+b) + 1/c - 1/(c+d))
  ci_low  <- exp(stats::qnorm(alpha/2, log_prr, se_log_prr))
  ci_high <- exp(stats::qnorm(1 - alpha/2, log_prr, se_log_prr))

  data.table(prr = prr, prr_ci_low = ci_low, prr_ci_high = ci_high)
}

# 信号判定
judge_signal <- function(ror_ci_low, prr, a) {
  if (a < MIN_CASE_COUNT) {
    return("Insufficient cases")
  }
  if (ror_ci_low > ROR_CI_LOWER_THRESHOLD & prr > PRR_THRESHOLD) {
    return("Signal detected")
  } else {
    return("No signal")
  }
}

# ------------------------------------------------------------------------------
# 5. 对所有药物×事件组合执行信号检测
# ------------------------------------------------------------------------------
signal_results <- list()

for (drug_name in names(drug_objs)) {
  for (event_name in names(event_sets)) {
    message(sprintf("[Signal] 计算 %s × %s ...", drug_name, event_name))

    # 提取该药物中目标事件的报告
    event_ids <- extract_event_ids(
      drug_objs[[drug_name]],
      event_sets[[event_name]],
      paste(drug_name, event_name)
    )

    # 构建四格表
    ct <- build_contingency_table(drug_objs[[drug_name]], faers_full, event_ids)

    # 计算ROR和PRR（要求a>=1，否则无法计算）
    if (ct$a >= 1 && ct$b >= 1 && ct$c >= 1 && ct$d >= 1) {
      ror_result <- compute_ror(ct$a, ct$b, ct$c, ct$d)
      prr_result <- compute_prr(ct$a, ct$b, ct$c, ct$d)

      signal_judgment <- judge_signal(ror_result$ror_ci_low,
                                       prr_result$prr,
                                       ct$a)
    } else {
      ror_result <- data.table(ror = NA, ror_ci_low = NA, ror_ci_high = NA)
      prr_result <- data.table(prr = NA, prr_ci_low = NA, prr_ci_high = NA)
      signal_judgment <- "Cannot compute (zero cells)"
    }

    result_row <- cbind(
      data.table(
        Drug = drug_name,
        Event = event_name
      ),
      ct,
      ror_result,
      prr_result,
      data.table(Signal = signal_judgment)
    )

    signal_results[[paste(drug_name, event_name, sep = "_")]] <- result_row
  }
}

# 合并所有结果
signal_table <- rbindlist(signal_results)
setcolorder(signal_table, c("Drug", "Event", "a", "b", "c", "d", "n",
                             "ror", "ror_ci_low", "ror_ci_high",
                             "prr", "prr_ci_low", "prr_ci_high", "Signal"))

message("\n[Signal] ===== 信号检测结果 =====")
print(signal_table)

# 保存
write.csv(signal_table, file.path(PATH_TABLES, "table5_signal_detection.csv"),
          row.names = FALSE)
saveRDS(signal_results, file.path(PATH_DATA_PRO, "signal_detection_results.rds"))

# ------------------------------------------------------------------------------
# 6. 使用faers包内置信号检测方法进行验证
# 对比faers_phv_signal的结果
# ------------------------------------------------------------------------------
message("\n[Signal] 使用faers包内置方法验证...")

for (drug_name in names(drug_objs)) {
  for (event_name in names(event_sets)) {
    message(sprintf("[Signal] faers验证: %s × %s", drug_name, event_name))

    event_ids <- extract_event_ids(
      drug_objs[[drug_name]],
      event_sets[[event_name]],
      paste("verify", drug_name, event_name)
    )

    # 创建仅包含目标事件的子集
    faers_event_subset <- faers_keep(drug_objs[[drug_name]],
                                      primaryid = event_ids)

    tryCatch({
      # 使用faers_phv_signal，仅计算ror和prr
      phv_result <- faers_phv_signal(
        faers_event_subset,
        .events = "meddra_pt",
        .full = faers_full,
        .methods = c("ror", "prr")
      )

      # 筛选目标事件PT
      target_patterns <- event_sets[[event_name]]
      pattern_regex <- paste(target_patterns, collapse = "|")
      phv_target <- phv_result[
        grepl(pattern_regex, tolower(meddra_pt))
      ]

      if (nrow(phv_target) > 0) {
        message(sprintf("[Signal] faers验证结果 (%s × %s):", drug_name, event_name))
        print(phv_target[, .(meddra_pt, a, b, c, d, ror, ror_ci_low, ror_ci_high,
                              prr, prr_ci_low, prr_ci_high)])
      }
    }, error = function(e) {
      message(sprintf("[Signal] faers验证失败: %s", conditionMessage(e)))
    })
  }
}

message("[Signal] 信号检测完成")
