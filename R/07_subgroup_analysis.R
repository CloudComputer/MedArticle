# ==============================================================================
# 07_subgroup_analysis.R - 深度亚组分析
# 1. 单药治疗 vs 联合其他抗癫痫药的风险差异
# 2. 不同年龄层（学龄前 vs 学龄期 vs 青春期）的风险差异
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

library(faers)
library(data.table)

# ------------------------------------------------------------------------------
# 1. 加载数据
# ------------------------------------------------------------------------------
faers_full_path <- file.path(PATH_DATA_INT, "faers_standardized_deduped.rds")
faers_full <- readRDS(faers_full_path)

load_filtered_data <- function(drug_key) {
  path <- file.path(PATH_DATA_PRO, sprintf("faers_%s_filtered.rds", drug_key))
  readRDS(path)
}

faers_perampanel   <- load_filtered_data("perampanel")
faers_lacosamide   <- load_filtered_data("lacosamide")
faers_brivaracetam <- load_filtered_data("brivaracetam")

drug_objs <- list(
  Perampanel   = faers_perampanel,
  Lacosamide   = faers_lacosamide,
  Brivaracetam = faers_brivaracetam
)

# 事件模式定义（同06_signal_detection.R）
aggression_patterns <- tolower(c(
  "aggress", "agitati", "anger", "assault", "belliger",
  "disruptive", "hostil", "impulsiv", "irritab",
  "physical assault", "verbal aggress", "behavioural disorder",
  "conduct disorder", "oppositional", "temper tantrum",
  "threatening behaviour"
))

suicidality_patterns <- tolower(c(
  "suicid", "self-injur", "self harm", "self-harm",
  "intentional self", "intentional overdose"
))

event_sets <- list(
  Aggression  = aggression_patterns,
  Suicidality = suicidality_patterns
)

# 其他ASMs药物列表（用于判断联合用药）
other_asm_terms <- tolower(c(
  # 第一代
  "carbamazepine", "tegretol", "phenytoin", "dilantin",
  "valproate", "valproic acid", "depakote", "depakene",
  "phenobarbital", "luminal", "primidone", "mysoline",
  "ethosuximide", "zarontin", "clonazepam", "klonopin",
  # 第二代
  "gabapentin", "neurontin", "lamotrigine", "lamictal",
  "topiramate", "topamax", "levetiracetam", "keppra",
  "oxcarbazepine", "trileptal", "zonisamide", "zonegran",
  "tiagabine", "gabitril", "felbamate", "felbatol",
  # 第三代
  "perampanel", "fycompa", "lacosamide", "vimpat",
  "brivaracetam", "briviact", "cenobamate", "xcopri",
  "eslicarbazepine", "aptiom", "rufinamide", "banzel",
  "stiripentol", "diacomit"
))

# ------------------------------------------------------------------------------
# 2. 亚组分析1：单药治疗 vs 联合用药
# ------------------------------------------------------------------------------
classify_monotherapy <- function(faers_obj, target_drug_key) {
  drug_dt <- faers_get(faers_obj, "drug")
  demo_dt <- faers_get(faers_obj, "demo")

  # 对每个primaryid，统计使用的ASM数量
  drug_dt[, drugname_lower := tolower(drugname)]

  # 判断是否为ASM
  drug_dt[, is_asm := sapply(drugname_lower, function(x) {
    any(sapply(other_asm_terms, function(t) grepl(t, x, fixed = TRUE)))
  })]

  # 统计每个primaryid使用的ASM数量
  asm_count <- drug_dt[
    is_asm == TRUE,
    .(n_asm = uniqueN(drugname_lower)),
    by = primaryid
  ]

  # 合并到demo表
  demo_dt <- merge(demo_dt, asm_count, by = "primaryid", all.x = TRUE)
  demo_dt[is.na(n_asm), n_asm := 1]  # 仅目标药物本身

  # 分类：单药(n_asm==1) vs 联合(n_asm>1)
  demo_dt[, therapy_type := fifelse(n_asm == 1, "Monotherapy", "Combination")]

  mono_ids <- demo_dt[therapy_type == "Monotherapy", unique(primaryid)]
  comb_ids <- demo_dt[therapy_type == "Combination", unique(primaryid)]

  list(
    monotherapy_ids = mono_ids,
    combination_ids = comb_ids,
    n_monotherapy   = length(mono_ids),
    n_combination   = length(comb_ids)
  )
}

# 对每种药物执行单药/联合分类
therapy_classification <- list()
for (drug_name in names(drug_objs)) {
  drug_key <- tolower(drug_name)
  therapy_classification[[drug_name]] <- classify_monotherapy(
    drug_objs[[drug_name]], drug_key
  )
  message(sprintf("[Subgroup] %s: 单药=%d, 联合=%d",
                  drug_name,
                  therapy_classification[[drug_name]]$n_monotherapy,
                  therapy_classification[[drug_name]]$n_combination))
}

# 计算亚组信号
compute_subgroup_signal <- function(faers_drug, faers_full,
                                     subgroup_ids, event_patterns,
                                     drug_label, subgroup_label, event_label) {
  # 创建亚组子集
  faers_subgroup <- faers_keep(faers_drug, primaryid = subgroup_ids)

  # 提取目标事件
  reac_dt <- faers_get(faers_subgroup, "reac")
  pattern_regex <- paste(event_patterns, collapse = "|")
  event_ids <- reac_dt[
    grepl(pattern_regex, tolower(meddra_pt)),
    unique(primaryid)
  ]

  # 构建四格表
  drug_ids <- faers_primaryid(faers_subgroup)
  full_ids <- faers_primaryid(faers_full)

  a <- length(intersect(drug_ids, event_ids))
  b <- length(setdiff(drug_ids, event_ids))
  c <- length(setdiff(event_ids, drug_ids))
  d <- length(full_ids) - a - b - c

  # 计算ROR和PRR
  if (a >= 1 && b >= 1 && c >= 1 && d >= 1) {
    ror <- (a / b) * (d / c)
    log_ror <- log(ror)
    se_log_ror <- sqrt(1/a + 1/b + 1/c + 1/d)
    ror_ci_low <- exp(stats::qnorm(0.025, log_ror, se_log_ror))
    ror_ci_high <- exp(stats::qnorm(0.975, log_ror, se_log_ror))

    prr <- (a / (a + b)) / (c / (c + d))
    log_prr <- log(prr)
    se_log_prr <- sqrt(1/a - 1/(a+b) + 1/c - 1/(c+d))
    prr_ci_low <- exp(stats::qnorm(0.025, log_prr, se_log_prr))
    prr_ci_high <- exp(stats::qnorm(0.975, log_prr, se_log_prr))

    signal_judgment <- ifelse(
      a >= MIN_CASE_COUNT & ror_ci_low > 1 & prr > 2,
      "Signal", "No signal"
    )
  } else {
    ror <- ror_ci_low <- ror_ci_high <- NA_real_
    prr <- prr_ci_low <- prr_ci_high <- NA_real_
    signal_judgment <- "Cannot compute"
  }

  data.table(
    Drug = drug_label,
    Subgroup = subgroup_label,
    Event = event_label,
    N = length(drug_ids),
    a = a, b = b, c = c, d = d,
    ROR = round(ror, 2),
    ROR_CI_Low = round(ror_ci_low, 2),
    ROR_CI_High = round(ror_ci_high, 2),
    PRR = round(prr, 2),
    PRR_CI_Low = round(prr_ci_low, 2),
    PRR_CI_High = round(prr_ci_high, 2),
    Signal = signal_judgment
  )
}

# 执行单药vs联合的亚组信号检测
subgroup_therapy_results <- list()

for (drug_name in names(drug_objs)) {
  tc <- therapy_classification[[drug_name]]

  for (event_name in names(event_sets)) {
    # 单药治疗
    if (tc$n_monotherapy > 0) {
      subgroup_therapy_results[[paste(drug_name, "Mono", event_name)]] <-
        compute_subgroup_signal(
          drug_objs[[drug_name]], faers_full,
          tc$monotherapy_ids, event_sets[[event_name]],
          drug_name, "Monotherapy", event_name
        )
    }

    # 联合用药
    if (tc$n_combination > 0) {
      subgroup_therapy_results[[paste(drug_name, "Comb", event_name)]] <-
        compute_subgroup_signal(
          drug_objs[[drug_name]], faers_full,
          tc$combination_ids, event_sets[[event_name]],
          drug_name, "Combination", event_name
        )
    }
  }
}

therapy_signal_table <- rbindlist(subgroup_therapy_results)
message("[Subgroup] 单药 vs 联合用药信号:")
print(therapy_signal_table)

write.csv(therapy_signal_table,
          file.path(PATH_TABLES, "table6_subgroup_therapy.csv"),
          row.names = FALSE)

# ------------------------------------------------------------------------------
# 3. 亚组分析2：年龄分层
# 学龄前(4-6) / 学龄期(7-12) / 青春期(13-17)
# ------------------------------------------------------------------------------
classify_age_groups <- function(faers_obj) {
  demo_dt <- faers_get(faers_obj, "demo")

  age_groups <- list()
  for (ag_name in names(AGE_GROUPS)) {
    ag <- AGE_GROUPS[[ag_name]]
    ids <- demo_dt[
      !is.na(age_in_years) &
      age_in_years >= ag$min &
      age_in_years <= ag$max,
      unique(primaryid)
    ]
    age_groups[[ag_name]] <- ids
    message(sprintf("[Subgroup] %s: %d 条报告", ag$label, length(ids)))
  }
  age_groups
}

# 执行年龄分层信号检测
subgroup_age_results <- list()

for (drug_name in names(drug_objs)) {
  age_groups <- classify_age_groups(drug_objs[[drug_name]])

  for (ag_name in names(age_groups)) {
    ag_label <- AGE_GROUPS[[ag_name]]$label

    for (event_name in names(event_sets)) {
      if (length(age_groups[[ag_name]]) > 0) {
        subgroup_age_results[[paste(drug_name, ag_name, event_name)]] <-
          compute_subgroup_signal(
            drug_objs[[drug_name]], faers_full,
            age_groups[[ag_name]], event_sets[[event_name]],
            drug_name, ag_label, event_name
          )
      }
    }
  }
}

age_signal_table <- rbindlist(subgroup_age_results)
message("[Subgroup] 年龄分层信号:")
print(age_signal_table)

write.csv(age_signal_table,
          file.path(PATH_TABLES, "table7_subgroup_age.csv"),
          row.names = FALSE)

# ------------------------------------------------------------------------------
# 4. 保存所有亚组分析结果
# ------------------------------------------------------------------------------
subgroup_results <- list(
  therapy = therapy_signal_table,
  age     = age_signal_table,
  therapy_classification = therapy_classification
)
saveRDS(subgroup_results, file.path(PATH_DATA_PRO, "subgroup_results.rds"))

message("[Subgroup] 亚组分析完成")
