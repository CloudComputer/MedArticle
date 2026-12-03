# ==============================================================================
# 03_data_standardize.R - MedDRA标准化与去重
# 在数据筛选之前必须完成标准化，否则筛选步骤无法使用meddra_pt
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

library(faers)
library(data.table)

# ------------------------------------------------------------------------------
# 1. 加载原始合并数据
# ------------------------------------------------------------------------------
faers_combined_path <- file.path(PATH_DATA_INT, "faers_combined_raw.rds")

if (!file.exists(faers_combined_path)) {
  stop("[Standardize] 未找到合并原始数据，请先运行 01_data_import.R")
}
faers_data <- readRDS(faers_combined_path)

message("[Standardize] 已加载原始数据，报告总数: ",
        length(faers_primaryid(faers_data)))

# ------------------------------------------------------------------------------
# 2. MedDRA标准化
# 将indi和reac表中的PT术语映射到MedDRA标准术语
# ------------------------------------------------------------------------------
if (!faers_data@standardization) {
  # 检查MedDRA路径是否存在
  if (!dir.exists(PATH_MEDDRA)) {
    stop("[Standardize] MedDRA词典路径不存在: ", PATH_MEDDRA,
         "\n请将MedDRA词典放置于 data/external/MedDRA/ 目录下")
  }

  message("[Standardize] 开始MedDRA标准化（此过程可能需要较长时间）...")
  faers_data <- faers_standardize(faers_data, meddra_path = PATH_MEDDRA)
  message("[Standardize] MedDRA标准化完成")
} else {
  message("[Standardize] 数据已完成标准化，跳过此步骤")
}

# ------------------------------------------------------------------------------
# 3. 去重
# 按FDA推荐流程：保留同一caseid的最新报告
# ------------------------------------------------------------------------------
if (!faers_data@deduplication) {
  message("[Standardize] 开始去重处理...")
  faers_data <- faers_dedup(faers_data)
  message("[Standardize] 去重完成，剩余报告数: ",
          length(faers_primaryid(faers_data)))
} else {
  message("[Standardize] 数据已完成去重，跳过此步骤")
}

# ------------------------------------------------------------------------------
# 4. 保存标准化+去重后的数据
# ------------------------------------------------------------------------------
faers_std_path <- file.path(PATH_DATA_INT, "faers_standardized_deduped.rds")
saveRDS(faers_data, faers_std_path, compress = "gzip")
message("[Standardize] 标准化去重数据已保存: ", faers_std_path)

# ------------------------------------------------------------------------------
# 5. 数据质量概览
# ------------------------------------------------------------------------------
demo_dt <- faers_get(faers_data, "demo")
reac_dt <- faers_get(faers_data, "reac")
indi_dt <- faers_get(faers_data, "indi")

message("\n[Standardize] ===== 数据质量概览 =====")
message(sprintf("总报告数: %d", nrow(demo_dt)))
message(sprintf("年龄范围: %.1f - %.1f 岁",
                min(demo_dt$age_in_years, na.rm = TRUE),
                max(demo_dt$age_in_years, na.rm = TRUE)))
message(sprintf("性别分布: 男 %.1f%%, 女 %.1f%%, 未知 %.1f%%",
                100 * mean(demo_dt$sex == "M", na.rm = TRUE),
                100 * mean(demo_dt$sex == "F", na.rm = TRUE),
                100 * mean(is.na(demo_dt$sex) | demo_dt$sex == "", na.rm = TRUE)))
message(sprintf("不良反应记录数: %d", nrow(reac_dt)))
message(sprintf("适应症记录数: %d", nrow(indi_dt)))
