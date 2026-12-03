# ==============================================================================
# 02_data_filter_v2.R - 数据筛选（简化版）
# 筛选策略：药物 → 角色(PS+SS)；不按年龄/PT过滤（全年龄+全不良反应保留）
# 注意：此版本直接处理list结构数据，不依赖FAERSascii对象
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)

# ------------------------------------------------------------------------------
# 加载筛选后的FAERS数据
# ------------------------------------------------------------------------------
faers_filtered_path <- file.path(PATH_DATA_INT, "faers_filtered_all.rds")

if (!file.exists(faers_filtered_path)) {
  stop("[Filter] 未找到筛选数据，请先运行 01_data_import_v2.R")
}
faers_data <- readRDS(faers_filtered_path)

# 确保PRIMARYID类型一致（转换为character避免类型不匹配）
for (table_name in names(faers_data)) {
  if (!is.null(faers_data[[table_name]]) && nrow(faers_data[[table_name]]) > 0) {
    if ("PRIMARYID" %in% names(faers_data[[table_name]])) {
      faers_data[[table_name]][, PRIMARYID := as.character(PRIMARYID)]
    }
  }
}

message("[Filter] 已加载数据")
message("  Demo: ", nrow(faers_data$demo), " 行")
message("  Drug: ", nrow(faers_data$drug), " 行")
message("  Reac: ", nrow(faers_data$reac), " 行")

# ------------------------------------------------------------------------------
# 辅助函数：计算年龄（年）
# FAERS中年龄字段：AGE (数值) + AGE_COD (单位)
# 单位：YR=年, MON=月, DY=天, WK=周, HR=时, DEC=十年(×10), SEC=秒(÷31536000)
# ------------------------------------------------------------------------------
calc_age_in_years <- function(age, age_cod) {
  age_years <- fifelse(
    is.na(age) | is.na(age_cod), NA_real_,
    fifelse(toupper(age_cod) == "YR", as.numeric(age),
    fifelse(toupper(age_cod) == "MON", as.numeric(age) / 12,
    fifelse(toupper(age_cod) == "WK", as.numeric(age) / 52,
    fifelse(toupper(age_cod) == "DY", as.numeric(age) / 365,
    fifelse(toupper(age_cod) == "HR", as.numeric(age) / 8760,
    fifelse(toupper(age_cod) == "DEC", as.numeric(age) * 10,
    fifelse(toupper(age_cod) == "SEC", as.numeric(age) / 31536000,
    NA_real_)))))))
  )
  return(age_years)
}

# 添加年龄（年）列到demo表
faers_data$demo[, age_in_years := calc_age_in_years(AGE, AGE_COD)]
# 剔除生物学不可信的年龄（负值/超高龄录入错误）
faers_data$demo[, age_in_years := clamp_implausible_age(age_in_years)]

# ------------------------------------------------------------------------------
# 筛选步骤1：按药物分组
# ------------------------------------------------------------------------------
message("\n[Filter] 步骤1: 按药物分组...")

# 药物匹配函数
filter_by_drug <- function(data, drug_key) {
  drug_dt <- data$drug
  terms   <- DRUG_SEARCH_TERMS[[drug_key]]

  # 小写匹配DRUGNAME
  drug_dt[, drugname_lower := tolower(DRUGNAME)]
  pattern <- paste(terms, collapse = "|")

  matched_primaryids <- drug_dt[
    grepl(pattern, drugname_lower),
    unique(PRIMARYID)
  ]

  message(sprintf("  药物 %s: %d 条报告",
                  DRUG_DEFINITIONS[[drug_key]]$label,
                  length(matched_primaryids)))

  # 返回子数据集
  list(
    demo = data$demo[PRIMARYID %in% matched_primaryids],
    drug = data$drug[PRIMARYID %in% matched_primaryids],
    reac = data$reac[PRIMARYID %in% matched_primaryids],
    indi = data$indi[PRIMARYID %in% matched_primaryids],
    outc = data$outc[PRIMARYID %in% matched_primaryids]
  )
}

faers_perampanel   <- filter_by_drug(faers_data, "perampanel")
faers_lacosamide   <- filter_by_drug(faers_data, "lacosamide")
faers_brivaracetam <- filter_by_drug(faers_data, "brivaracetam")

# ------------------------------------------------------------------------------
# 筛选步骤2：角色限定 - 保留首要(PS)+次要(SS)怀疑药物
# ROLE_COD: PS = Primary Suspect, SS = Secondary Suspect
# ------------------------------------------------------------------------------
message("\n[Filter] 步骤2: 角色限定(PS+SS)...")

filter_by_role <- function(data, drug_key) {
  drug_dt <- data$drug
  terms   <- DRUG_SEARCH_TERMS[[drug_key]]

  drug_dt[, drugname_lower := tolower(DRUGNAME)]
  pattern <- paste(terms, collapse = "|")

  # 同时满足：药物名匹配 + 角色为PS/SS
  target_primaryids <- drug_dt[
    grepl(pattern, drugname_lower) & toupper(ROLE_COD) %in% DRUG_ROLES,
    unique(PRIMARYID)
  ]

  message(sprintf("  药物 %s (PS+SS): %d 条报告",
                  DRUG_DEFINITIONS[[drug_key]]$label,
                  length(target_primaryids)))

  list(
    demo = data$demo[PRIMARYID %in% target_primaryids],
    drug = data$drug[PRIMARYID %in% target_primaryids],
    reac = data$reac[PRIMARYID %in% target_primaryids],
    indi = data$indi[PRIMARYID %in% target_primaryids],
    outc = data$outc[PRIMARYID %in% target_primaryids]
  )
}

faers_perampanel   <- filter_by_role(faers_perampanel, "perampanel")
faers_lacosamide   <- filter_by_role(faers_lacosamide, "lacosamide")
faers_brivaracetam <- filter_by_role(faers_brivaracetam, "brivaracetam")

# ------------------------------------------------------------------------------
# 保存筛选后的各药物子数据集（全年龄 + 全不良反应 + PS/SS）
# 年龄/PT过滤下沉至下游分析脚本按需进行。
# ------------------------------------------------------------------------------
saveRDS(faers_perampanel,
        file.path(PATH_DATA_PRO, "faers_perampanel_filtered_all.rds"),
        compress = "gzip")
saveRDS(faers_lacosamide,
        file.path(PATH_DATA_PRO, "faers_lacosamide_filtered_all.rds"),
        compress = "gzip")
saveRDS(faers_brivaracetam,
        file.path(PATH_DATA_PRO, "faers_brivaracetam_filtered_all.rds"),
        compress = "gzip")

message("\n[Filter] 筛选完成，各药物子数据集已保存至 data/processed/")
message(sprintf("[Filter] Perampanel:   %d 条报告", nrow(faers_perampanel$demo)))
message(sprintf("[Filter] Lacosamide:   %d 条报告", nrow(faers_lacosamide$demo)))
message(sprintf("[Filter] Brivaracetam: %d 条报告", nrow(faers_brivaracetam$demo)))

# ------------------------------------------------------------------------------
# 数据概览
# ------------------------------------------------------------------------------
message("\n===== 各药物数据概览 =====")
for (drug_name in c("perampanel", "lacosamide", "brivaracetam")) {
  data <- get(paste0("faers_", drug_name))
  message(sprintf("\n%s:", DRUG_DEFINITIONS[[drug_name]]$label))
  message(sprintf("  Demo: %d, Drug: %d, Reac: %d, Indi: %d, Outc: %d",
                  nrow(data$demo), nrow(data$drug), nrow(data$reac),
                  nrow(data$indi), nrow(data$outc)))
  if (nrow(data$demo) > 0) {
    message(sprintf("  年龄范围: %.1f - %.1f 岁",
                    min(data$demo$age_in_years, na.rm=TRUE),
                    max(data$demo$age_in_years, na.rm=TRUE)))
  }
}
