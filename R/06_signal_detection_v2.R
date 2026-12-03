# ==============================================================================
# 06_signal_detection_v2.R - 信号检测：全量数据量对比与Top15 PT统计
# 说明：
#   - 基于未按PT过滤的全量数据 faers_<drug>_filtered_all.rds
#   - 统计各药物报告量、Top15 PT（唯一PRIMARYID计数与占比）
#   - 使用旧PT正则复现修改前数据量（before_N）
#   - 输出数据量对比表 volume_comparison 并保存 signal_results.rds
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)

# 药物列表
drugs <- c("perampanel", "lacosamide", "brivaracetam")

# 旧PT正则常量（用于复现修改前数据量，务必原样保留）
old_target_pts_regex <- "(?i)(aggression|aggressive|anger|hostility|violent|violence|temper|rage|irritability|agitation|suicidal|suicide|self.harm|self-injury|depression|depressed)"

# ------------------------------------------------------------------------------
# 按药物加载全量数据并统计
# ------------------------------------------------------------------------------
per_drug <- list()
volume_rows <- list()

for (drug in drugs) {
  path <- file.path(PATH_DATA_PRO, paste0("faers_", drug, "_filtered_all.rds"))
  if (!file.exists(path)) {
    stop(sprintf("[Signal] 未找到全量数据文件: %s\n请先运行修改后的 01_data_import_v2.R 和 02_data_filter_v2.R 生成该文件。", path))
  }

  data <- readRDS(path)
  demo <- data$demo
  reac <- data$reac
  label <- DRUG_DEFINITIONS[[drug]]$label

  # 报告总数
  n_reports <- nrow(demo)

  # Top15 PT（按唯一PRIMARYID计数）
  top15 <- reac[, .(N = length(unique(PRIMARYID))), by = PT][order(-N)]
  top15 <- head(top15, 15)
  top15[, Pct := round(N / n_reports * 100, 1)]

  # 修改前（旧PT正则）数据量，应复现 114/56/30
  before_N <- reac[grepl(old_target_pts_regex, tolower(PT)), length(unique(PRIMARYID))]

  per_drug[[drug]] <- list(
    drug      = label,
    n_reports = n_reports,
    top15     = top15
  )

  volume_rows[[drug]] <- data.table(
    Drug     = label,
    N_before = before_N,
    N_after  = n_reports,
    Increase = n_reports - before_N
  )

  # 控制台打印
  message(sprintf("\n%s: 总报告数 %d", label, n_reports))
  message("Top15 PT:")
  print(top15)
  message(sprintf("  修改前（旧PT正则）报告数: %d", before_N))
}

# ------------------------------------------------------------------------------
# 数据量对比表
# ------------------------------------------------------------------------------
volume_comparison <- rbindlist(volume_rows)

message("\n数据量对比表（修改前 vs 修改后）:")
print(volume_comparison)

# ------------------------------------------------------------------------------
# 汇总并保存
# ------------------------------------------------------------------------------
signal_results <- list(
  perampanel   = per_drug[["perampanel"]],
  lacosamide   = per_drug[["lacosamide"]],
  brivaracetam = per_drug[["brivaracetam"]],
  volume_comparison = volume_comparison
)

saveRDS(signal_results, file.path(PATH_DATA_PRO, "signal_results.rds"), compress = "gzip")
message(sprintf("\n[Signal] 结果已保存至 %s", file.path(PATH_DATA_PRO, "signal_results.rds")))
