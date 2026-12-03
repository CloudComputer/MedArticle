# ==============================================================================
# 04_baseline.R - 基线特征描述统计
# 统计患儿的性别、年龄分布，对比HCP与Consumer报告比例差异
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

library(faers)
library(data.table)

# ------------------------------------------------------------------------------
# 1. 加载筛选后的各药物子数据集
# ------------------------------------------------------------------------------
load_filtered_data <- function(drug_key) {
  path <- file.path(PATH_DATA_PRO,
                    sprintf("faers_%s_filtered.rds", drug_key))
  if (!file.exists(path)) {
    stop("[Baseline] 未找到筛选数据: ", path, "，请先运行 02_data_filter.R")
  }
  readRDS(path)
}

faers_perampanel   <- load_filtered_data("perampanel")
faers_lacosamide   <- load_filtered_data("lacosamide")
faers_brivaracetam <- load_filtered_data("brivaracetam")

# 提取demo表
demo_list <- list(
  Perampanel   = faers_get(faers_perampanel, "demo"),
  Lacosamide   = faers_get(faers_lacosamide, "demo"),
  Brivaracetam = faers_get(faers_brivaracetam, "demo")
)

# ------------------------------------------------------------------------------
# 2. 基线特征汇总函数
# ------------------------------------------------------------------------------
compute_baseline <- function(demo_dt, drug_label) {
  n_reports <- nrow(demo_dt)

  # 性别分布
  sex_counts <- demo_dt[, .N, by = sex][order(sex)]
  sex_male   <- sex_counts[sex == "M", N]
  sex_female <- sex_counts[sex == "F", N]
  sex_unknown <- n_reports - sex_male - sex_female

  # 年龄统计
  age_mean   <- demo_dt[, mean(age_in_years, na.rm = TRUE)]
  age_median <- demo_dt[, median(age_in_years, na.rm = TRUE)]
  age_sd     <- demo_dt[, sd(age_in_years, na.rm = TRUE)]
  age_min    <- demo_dt[, min(age_in_years, na.rm = TRUE)]
  age_max    <- demo_dt[, max(age_in_years, na.rm = TRUE)]
  age_q25    <- demo_dt[, quantile(age_in_years, 0.25, na.rm = TRUE)]
  age_q75    <- demo_dt[, quantile(age_in_years, 0.75, na.rm = TRUE)]

  # 年龄分层
  demo_dt[, age_group := assign_age_group(age_in_years)]
  age_group_counts <- demo_dt[, .N, by = age_group][order(age_group)]

  # 报告者类型
  # occp_code: 报告者职业代码
  # MD/DO/OTH HCP -> HCP; CON/LAW -> Consumer
  hcp_codes   <- c("MD", "DO", "OT", "PH", "RN", "DS")
  consumer_codes <- c("CO", "LW", "CN")
  demo_dt[, reporter_type := fcase(
    occp_code %chin% hcp_codes, "HCP",
    occp_code %chin% consumer_codes, "Consumer",
    default = "Other/Unknown"
  )]
  reporter_counts <- demo_dt[, .N, by = reporter_type][order(reporter_type)]

  # 国家分布（前5）
  country_counts <- demo_dt[, .N, by = country_code][order(-N)][1:min(5, .N)]

  list(
    drug_label   = drug_label,
    n_reports    = n_reports,
    sex_male     = sex_male,
    sex_female   = sex_female,
    sex_unknown  = sex_unknown,
    age_mean     = age_mean,
    age_median   = age_median,
    age_sd       = age_sd,
    age_min      = age_min,
    age_max      = age_max,
    age_q25      = age_q25,
    age_q75      = age_q75,
    age_groups   = age_group_counts,
    reporter     = reporter_counts,
    top_countries = country_counts
  )
}

# ------------------------------------------------------------------------------
# 3. 计算各药物基线特征
# ------------------------------------------------------------------------------
baseline_results <- list()
for (drug_key in names(DRUG_DEFINITIONS)) {
  label <- DRUG_DEFINITIONS[[drug_key]]$label
  demo_dt <- demo_list[[label]]
  baseline_results[[label]] <- compute_baseline(demo_dt, label)
}

# ------------------------------------------------------------------------------
# 4. 生成Table 1格式汇总表
# ------------------------------------------------------------------------------
create_table1 <- function(baseline_results) {
  drugs <- names(baseline_results)

  # 基本信息行
  rows <- list()

  # 报告总数
  rows[[1]] <- data.table(
    Variable = "Total reports, n",
    sapply(drugs, function(d) as.character(baseline_results[[d]]$n_reports))
  )

  # 性别
  rows[[2]] <- data.table(
    Variable = "Male, n (%)",
    sapply(drugs, function(d) {
      n <- baseline_results[[d]]$sex_male
      total <- baseline_results[[d]]$n_reports
      sprintf("%d (%.1f%%)", n, 100 * n / total)
    })
  )
  rows[[3]] <- data.table(
    Variable = "Female, n (%)",
    sapply(drugs, function(d) {
      n <- baseline_results[[d]]$sex_female
      total <- baseline_results[[d]]$n_reports
      sprintf("%d (%.1f%%)", n, 100 * n / total)
    })
  )

  # 年龄
  rows[[4]] <- data.table(
    Variable = "Age, mean (SD)",
    sapply(drugs, function(d) {
      sprintf("%.1f (%.1f)", baseline_results[[d]]$age_mean,
              baseline_results[[d]]$age_sd)
    })
  )
  rows[[5]] <- data.table(
    Variable = "Age, median (IQR)",
    sapply(drugs, function(d) {
      sprintf("%.1f (%.1f-%.1f)", baseline_results[[d]]$age_median,
              baseline_results[[d]]$age_q25, baseline_results[[d]]$age_q75)
    })
  )

  # 年龄分层
  for (ag in c("preschool", "school_age", "adolescence")) {
    ag_label <- AGE_GROUPS[[ag]]$label
    rows[[length(rows) + 1]] <- data.table(
      Variable = paste0("  ", ag_label, ", n (%)"),
      sapply(drugs, function(d) {
        ag_dt <- baseline_results[[d]]$age_groups
        n <- ag_dt[age_group == ag, N]
        if (length(n) == 0) n <- 0L
        total <- baseline_results[[d]]$n_reports
        sprintf("%d (%.1f%%)", n, 100 * n / total)
      })
    )
  }

  # 报告者类型
  for (rt in c("HCP", "Consumer", "Other/Unknown")) {
    rows[[length(rows) + 1]] <- data.table(
      Variable = paste0("Reporter: ", rt, ", n (%)"),
      sapply(drugs, function(d) {
        rt_dt <- baseline_results[[d]]$reporter
        n <- rt_dt[reporter_type == rt, N]
        if (length(n) == 0) n <- 0L
        total <- baseline_results[[d]]$n_reports
        sprintf("%d (%.1f%%)", n, 100 * n / total)
      })
    )
  }

  # 合并
  table1 <- rbindlist(rows)
  setnames(table1, c("Variable", drugs))
  table1[]
}

table1 <- create_table1(baseline_results)

# 保存
write.csv(table1, file.path(PATH_TABLES, "table1_baseline.csv"),
          row.names = FALSE, fileEncoding = "UTF-8")
saveRDS(baseline_results, file.path(PATH_DATA_PRO, "baseline_results.rds"))

message("[Baseline] Table 1 已保存至 output/tables/table1_baseline.csv")
print(table1)

# ------------------------------------------------------------------------------
# 5. 组间比较：性别分布卡方检验
# ------------------------------------------------------------------------------
sex_comparison <- data.table(
  Drug = names(baseline_results),
  Male = sapply(baseline_results, function(x) x$sex_male),
  Female = sapply(baseline_results, function(x) x$sex_female)
)

if (all(sex_comparison$Male > 0 & sex_comparison$Female > 0)) {
  sex_matrix <- as.matrix(sex_comparison[, .(Male, Female)])
  chi_sex <- chisq.test(sex_matrix)
  message(sprintf("[Baseline] 性别分布卡方检验: chi2=%.2f, df=%d, p=%.4f",
                  chi_sex$statistic, chi_sex$parameter, chi_sex$p.value))
}

# 报告者类型Fisher精确检验
reporter_comparison <- data.table(
  Drug = names(baseline_results),
  HCP = sapply(baseline_results, function(x) {
    x$reporter[reporter_type == "HCP", N]
  }),
  Consumer = sapply(baseline_results, function(x) {
    x$reporter[reporter_type == "Consumer", N]
  })
)
# 将NA替换为0
reporter_comparison[is.na(HCP), HCP := 0]
reporter_comparison[is.na(Consumer), Consumer := 0]

if (all(reporter_comparison$HCP > 0 | reporter_comparison$Consumer > 0)) {
  reporter_matrix <- as.matrix(reporter_comparison[, .(HCP, Consumer)])
  fisher_reporter <- fisher.test(reporter_matrix, simulate.p.value = TRUE)
  message(sprintf("[Baseline] 报告者类型Fisher检验: p=%.4f",
                  fisher_reporter$p.value))
}
