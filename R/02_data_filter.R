# ==============================================================================
# 02_data_filter.R - 数据筛选（四重过滤）
# 筛选策略：药物 → 角色(PS) → 年龄(4-17) → 适应症(癫痫)
# 注意：此脚本应在 03_data_standardize.R 之后运行（需要MedDRA标准化后的PT）
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

library(faers)
library(data.table)

# ------------------------------------------------------------------------------
# 前提：加载已标准化+去重的FAERS数据
# 此步骤依赖 03_data_standardize.R 的输出
# ------------------------------------------------------------------------------
faers_std_path <- file.path(PATH_DATA_INT, "faers_standardized_deduped.rds")

if (!file.exists(faers_std_path)) {
  stop("[Filter] 未找到标准化去重数据，请先运行 03_data_standardize.R")
}
faers_data <- readRDS(faers_std_path)
stopifnot(inherits(faers_data, "FAERSascii"))
stopifnot(isTRUE(faers_data@standardization))
stopifnot(isTRUE(faers_data@deduplication))

message("[Filter] 已加载标准化去重数据，报告总数: ",
        length(faers_primaryid(faers_data)))

# ------------------------------------------------------------------------------
# 筛选步骤1：药物筛选（通用名+商品名双重检索）
# ------------------------------------------------------------------------------
filter_by_drug <- function(faers_obj, drug_key) {
  drug_dt <- faers_get(faers_obj, "drug")
  terms   <- DRUG_SEARCH_TERMS[[drug_key]]

  # 小写匹配drugname
  drug_dt[, drugname_lower := tolower(drugname)]

  # 构建匹配模式：任一检索词包含匹配
  pattern <- paste(terms, collapse = "|")
  matched_primaryids <- drug_dt[
    grepl(pattern, drugname_lower),
    unique(primaryid)
  ]

  message(sprintf("[Filter] 药物 %s: 匹配到 %d 条报告",
                  DRUG_DEFINITIONS[[drug_key]]$label,
                  length(matched_primaryids)))

  faers_keep(faers_obj, primaryid = matched_primaryids)
}

# 对三种药物分别筛选
faers_perampanel   <- filter_by_drug(faers_data, "perampanel")
faers_lacosamide   <- filter_by_drug(faers_data, "lacosamide")
faers_brivaracetam <- filter_by_drug(faers_data, "brivaracetam")

# ------------------------------------------------------------------------------
# 筛选步骤2：角色限定 - 仅保留首要怀疑药物(PS)
# ------------------------------------------------------------------------------
filter_by_role <- function(faers_obj, drug_key) {
  drug_dt <- faers_get(faers_obj, "drug")
  terms   <- DRUG_SEARCH_TERMS[[drug_key]]

  # 小写匹配
  drug_dt[, drugname_lower := tolower(drugname)]
  pattern <- paste(terms, collapse = "|")

  # 同时满足：药物名匹配 + 角色为PS
  ps_primaryids <- drug_dt[
    grepl(pattern, drugname_lower) & drug_char == DRUG_ROLE_PS,
    unique(primaryid)
  ]

  message(sprintf("[Filter] 药物 %s (PS角色): %d 条报告",
                  DRUG_DEFINITIONS[[drug_key]]$label,
                  length(ps_primaryids)))

  faers_keep(faers_obj, primaryid = ps_primaryids)
}

faers_perampanel   <- filter_by_role(faers_perampanel, "perampanel")
faers_lacosamide   <- filter_by_role(faers_lacosamide, "lacosamide")
faers_brivaracetam <- filter_by_role(faers_brivaracetam, "brivaracetam")

# ------------------------------------------------------------------------------
# 筛选步骤3：人群限定 - 年龄4-17岁
# ------------------------------------------------------------------------------
filter_by_age <- function(faers_obj, drug_label) {
  demo_dt <- faers_get(faers_obj, "demo")

  # FAERS中年龄字段：age_in_years（标准化后）
  # 部分报告年龄单位可能不同，需过滤
  age_filtered_ids <- demo_dt[
    !is.na(age_in_years) &
    age_in_years >= AGE_MIN &
    age_in_years <= AGE_MAX,
    unique(primaryid)
  ]

  message(sprintf("[Filter] 药物 %s (年龄%d-%d): %d 条报告",
                  drug_label, AGE_MIN, AGE_MAX, length(age_filtered_ids)))

  faers_keep(faers_obj, primaryid = age_filtered_ids)
}

faers_perampanel   <- filter_by_age(faers_perampanel,
                                     DRUG_DEFINITIONS$perampanel$label)
faers_lacosamide   <- filter_by_age(faers_lacosamide,
                                     DRUG_DEFINITIONS$lacosamide$label)
faers_brivaracetam <- filter_by_age(faers_brivaracetam,
                                     DRUG_DEFINITIONS$brivaracetam$label)

# ------------------------------------------------------------------------------
# 筛选步骤4：适应症限定 - 癫痫(Epilepsy/Seizures)
# 基于MedDRA标准化后的PT术语匹配
# ------------------------------------------------------------------------------
filter_by_indication <- function(faers_obj, drug_label) {
  indi_dt <- faers_get(faers_obj, "indi")

  # 标准化后indi表包含 meddra_pt 列
  # 将癫痫相关PT转为小写进行模糊匹配
  epilepsy_patterns <- tolower(c(
    "epilepsy", "seizure", "convuls",
    "lennox", "dravet", "west syndrome",
    "status epilepticus", "epileptic"
  ))
  epilepsy_regex <- paste(epilepsy_patterns, collapse = "|")

  # 匹配meddra_pt或原始indi_pt
  epilepsy_ids <- indi_dt[
    grepl(epilepsy_regex, tolower(meddra_pt)) |
    grepl(epilepsy_regex, tolower(indi_pt)),
    unique(primaryid)
  ]

  message(sprintf("[Filter] 药物 %s (癫痫适应症): %d 条报告",
                  drug_label, length(epilepsy_ids)))

  faers_keep(faers_obj, primaryid = epilepsy_ids)
}

faers_perampanel   <- filter_by_indication(faers_perampanel,
                                            DRUG_DEFINITIONS$perampanel$label)
faers_lacosamide   <- filter_by_indication(faers_lacosamide,
                                            DRUG_DEFINITIONS$lacosamide$label)
faers_brivaracetam <- filter_by_indication(faers_brivaracetam,
                                            DRUG_DEFINITIONS$brivaracetam$label)

# ------------------------------------------------------------------------------
# 保存筛选后的各药物子数据集
# ------------------------------------------------------------------------------
saveRDS(faers_perampanel,
        file.path(PATH_DATA_PRO, "faers_perampanel_filtered.rds"),
        compress = "gzip")
saveRDS(faers_lacosamide,
        file.path(PATH_DATA_PRO, "faers_lacosamide_filtered.rds"),
        compress = "gzip")
saveRDS(faers_brivaracetam,
        file.path(PATH_DATA_PRO, "faers_brivaracetam_filtered.rds"),
        compress = "gzip")

message("[Filter] 筛选完成，各药物子数据集已保存至 data/processed/")
message(sprintf("[Filter] Perampanel:   %d 条报告", length(faers_primaryid(faers_perampanel))))
message(sprintf("[Filter] Lacosamide:   %d 条报告", length(faers_primaryid(faers_lacosamide))))
message(sprintf("[Filter] Brivaracetam: %d 条报告", length(faers_primaryid(faers_brivaracetam))))
