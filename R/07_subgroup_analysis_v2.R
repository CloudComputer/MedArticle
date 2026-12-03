# ==============================================================================
# 07_subgroup_analysis_v2.R - 亚组分析（适配全量数据）
# 分析内容：
#   1. 单药 vs 联合用药（统计有任何不良事件的报告数）
#   2. 主要不良信号（Top15 PT）年龄分层：学龄前(4-5岁)/学龄期(6-11岁)/青春期(12-17岁)
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)

message("[Subgroup] 开始亚组分析...")

# ------------------------------------------------------------------------------
# 加载筛选后的数据
# 优先加载全量数据（faers_<drug>_filtered_all.rds），缺失时回退旧版 filtered
# ------------------------------------------------------------------------------
drugs <- c("perampanel", "lacosamide", "brivaracetam")
data_list <- list()

for (drug in drugs) {
  path_all <- file.path(PATH_DATA_PRO, paste0("faers_", drug, "_filtered_all.rds"))
  path_old <- file.path(PATH_DATA_PRO, paste0("faers_", drug, "_filtered.rds"))
  if (file.exists(path_all)) {
    data_list[[drug]] <- readRDS(path_all)
    message(sprintf("[Subgroup] 加载全量数据: %s (%d 条报告)",
                    DRUG_DEFINITIONS[[drug]]$label, nrow(data_list[[drug]]$demo)))
  } else if (file.exists(path_old)) {
    data_list[[drug]] <- readRDS(path_old)
    message(sprintf("[Subgroup] 未找到 %s，回退加载 %s",
                    basename(path_all), basename(path_old)))
  } else {
    stop(sprintf("[Subgroup] 数据文件缺失: %s", path_all))
  }
}

# 加载信号检测结果，获取各药 top15 PT 列表
signal_results <- readRDS(file.path(PATH_DATA_PRO, "signal_results.rds"))

# ------------------------------------------------------------------------------
# 1. 单药 vs 联合用药分析
# 判断标准：同一报告中是否包含其他抗癫痫药
# 事件统计：统计"有任何不良事件"的报告数（不再限定攻击/自杀事件）
# ------------------------------------------------------------------------------
message("\n[Subgroup] 1. 单药 vs 联合用药分析...")

# 常见抗癫痫药列表
aeds <- c("carbamazepine", "phenytoin", "valproic", "valproate", "lamotrigine",
          "levetiracetam", "topiramate", "zonisamide", "oxcarbazepine",
          "gabapentin", "pregabalin", "phenobarbital", "primidone",
          "ethosuximide", "clonazepam", "clobazam", "felbamate", "rufinamide",
          "eslicarbazepine", "cenobamate", "fosphenytoin")
aed_pattern <- paste(aeds, collapse = "|")

analyze_monotherapy <- function(data, drug_key, drug_label) {
  demo <- data$demo
  drug <- data$drug
  reac <- data$reac

  # 获取目标药物的检索词
  target_terms <- DRUG_SEARCH_TERMS[[drug_key]]
  target_pattern <- paste(target_terms, collapse = "|")

  # 对每个报告，判断是否为单药治疗
  drug[, is_target := grepl(target_pattern, tolower(DRUGNAME), ignore.case = TRUE)]
  drug[, is_other_aed := grepl(aed_pattern, tolower(DRUGNAME), ignore.case = TRUE) & !is_target]

  # 单药治疗：只有目标药物，无其他AED
  mono_ids <- drug[, .(
    has_target = any(is_target),
    has_other_aed = any(is_other_aed)
  ), by = PRIMARYID][has_target == TRUE & has_other_aed == FALSE, PRIMARYID]

  # 联合用药：有目标药物 + 其他AED
  combo_ids <- drug[, .(
    has_target = any(is_target),
    has_other_aed = any(is_other_aed)
  ), by = PRIMARYID][has_target == TRUE & has_other_aed == TRUE, PRIMARYID]

  # 有任何不良事件的报告数（即 reac 中出现的唯一 PRIMARYID 数）
  n_mono <- length(mono_ids)
  n_combo <- length(combo_ids)

  n_events_mono <- reac[PRIMARYID %in% mono_ids, length(unique(PRIMARYID))]
  n_events_combo <- reac[PRIMARYID %in% combo_ids, length(unique(PRIMARYID))]

  list(
    drug = drug_label,
    n_monotherapy = n_mono,
    n_combination = n_combo,
    n_events_mono = n_events_mono,
    n_events_combo = n_events_combo,
    pct_events_mono = ifelse(n_mono > 0, round(n_events_mono / n_mono * 100, 1), 0),
    pct_events_combo = ifelse(n_combo > 0, round(n_events_combo / n_combo * 100, 1), 0)
  )
}

monotherapy_results <- lapply(names(data_list), function(drug) {
  analyze_monotherapy(data_list[[drug]], drug, DRUG_DEFINITIONS[[drug]]$label)
})
names(monotherapy_results) <- names(data_list)

# 输出单药vs联合用药结果
message("\n单药 vs 联合用药分析结果（有任何不良事件的报告）:")
cat(sprintf("%-15s %15s %15s %15s %15s\n",
            "药物", "单药(n)", "联合(n)", "单药事件%", "联合事件%"))
cat(strrep("-", 75), "\n")
for (drug in names(monotherapy_results)) {
  res <- monotherapy_results[[drug]]
  cat(sprintf("%-15s %15d %15d %15.1f %15.1f\n",
              res$drug, res$n_monotherapy, res$n_combination,
              res$pct_events_mono, res$pct_events_combo))
}

# ------------------------------------------------------------------------------
# 2. 主要不良信号年龄分层
# 分层：全年龄 8 层（AGE_GROUPS）
# 对每种药物的 Top15 PT，逐 PT 逐年龄组统计唯一 PRIMARYID 数
# ------------------------------------------------------------------------------
message("\n[Subgroup] 2. 主要不良信号年龄分层...")

age_keys <- names(AGE_GROUPS)

analyze_top15_age <- function(data, top15_pts) {
  demo <- data$demo
  reac <- data$reac

  # 年龄分层（全年龄 8 层，单一事实来源 AGE_GROUPS）
  age_group <- classify_age_group(demo$age_in_years)

  # 各年龄组报告的 PRIMARYID
  age_ids <- lapply(age_keys, function(k) {
    demo$PRIMARYID[!is.na(age_group) & age_group == k]
  })
  names(age_ids) <- age_keys

  # 逐 PT 逐年龄组统计唯一 PRIMARYID 数
  # reac 按 PT 精确匹配（tolower(PT) == tolower(pt)），限定该年龄组 demo 的 PRIMARYID
  rows <- lapply(top15_pts, function(pt) {
    reac_ids <- reac[tolower(PT) == tolower(pt), unique(PRIMARYID)]
    data.table(
      PT = pt,
      Age_Group = age_keys,
      N = vapply(age_keys, function(k) {
        length(intersect(reac_ids, age_ids[[k]]))
      }, integer(1))
    )
  })

  rbindlist(rows)
}

top15_age_results <- lapply(names(data_list), function(drug) {
  sr <- signal_results[[drug]]
  if (!is.null(sr$top15) && nrow(sr$top15) > 0) {
    top15_pts <- sr$top15$PT
  } else {
    # 兼容旧版 signal_results：无 top15 字段时回退使用 event_counts 前15
    top15_pts <- head(sr$event_counts, 15)$PT
    message(sprintf("[Subgroup] %s: signal_results 无 top15，回退使用 event_counts 前 %d 个 PT",
                    DRUG_DEFINITIONS[[drug]]$label, length(top15_pts)))
  }
  analyze_top15_age(data_list[[drug]], top15_pts)
})
names(top15_age_results) <- names(data_list)

# 输出年龄分层结果摘要
message("\n主要不良信号年龄分层结果 (Top15 PT x 全年龄分层):")
for (drug in names(top15_age_results)) {
  message(sprintf("\n[%s]", DRUG_DEFINITIONS[[drug]]$label))
  print(top15_age_results[[drug]])
}

# ------------------------------------------------------------------------------
# 保存结果
# 结构：list(monotherapy = list(perampanel=..., lacosamide=..., brivaracetam=...),
#           top15_age  = list(perampanel=data.table(PT, Age_Group, N), ...))
# ------------------------------------------------------------------------------
subgroup_results <- list(
  monotherapy = monotherapy_results,
  top15_age = top15_age_results
)

saveRDS(subgroup_results, file.path(PATH_DATA_PRO, "subgroup_results.rds"), compress = "gzip")
message("\n[Subgroup] 结果已保存至 data/processed/subgroup_results.rds")
