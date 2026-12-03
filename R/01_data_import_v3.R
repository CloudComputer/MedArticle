# ==============================================================================
# 01_data_import_v3.R - 全季度入库（2004Q1 - 2026Q2，90 季度）
#
# 目的：从 data/raw/{YYYYQq}/ 直接读取全部季度的 FAERS/AERS ASCII 数据，
#       使用 faers 包统一解析（兼容 legacy AERS 与新版 FAERS，自动处理
#       4 个已知坏文件、性别字段切换、legacy 列名归一），逐季度过滤目标药物
#       （Perampanel / Lacosamide / Brivaracetam，角色 PS+SS），累积后
#       按 canonical 去重顺序（primaryid → caseid）去重，最终桥接为下游
#       所需的 UPPERCASE 列 schema 并保存 data/interim/faers_filtered_all.rds。
#
# 与旧版差异：
#   - 覆盖全部 90 个季度（旧版仅 46 个季度，来自 parquet 缓存）。
#   - 存储所有年龄 + 所有不良反应（不再在存储层做 4-17 岁 / PT 过滤）。
#   - 角色扩为 PS + SS（旧版仅 PS）。
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)

# faers 包需在用户库中（00_config 已把用户库置于 .libPaths 首位）
suppressPackageStartupMessages(library(faers))

message("[Import] 开始全季度入库 (2004Q1 - 2026Q2)...")

# ------------------------------------------------------------------------------
# 1. 枚举季度目录
# ------------------------------------------------------------------------------
raw_qdirs <- list.dirs(PATH_DATA_RAW, recursive = FALSE, full.names = TRUE)
raw_qdirs <- raw_qdirs[grepl("^\\d{4}Q[1-4]$", basename(raw_qdirs))]
raw_qdirs <- sort(raw_qdirs)

if (length(raw_qdirs) != 90L) {
  stop(sprintf("[Import] 预期 90 个季度目录，实际发现 %d 个，请检查 data/raw/。",
               length(raw_qdirs)))
}

years    <- as.integer(substr(basename(raw_qdirs), 1L, 4L))
quarters <- paste0("q", substr(basename(raw_qdirs), 6L, 6L))

message(sprintf("[Import] 发现 %d 个季度目录: %s .. %s",
                length(raw_qdirs), basename(raw_qdirs[1L]), basename(raw_qdirs[length(raw_qdirs)])))

# ------------------------------------------------------------------------------
# 2. 单季度处理函数：解析 + 过滤目标药物（PS+SS），返回目标子集
# ------------------------------------------------------------------------------
process_quarter <- function(qdir, yr, qq) {
  obj <- faers_parse(qdir, format = "ascii", year = yr, quarter = qq)
  d <- faers_data(obj)

  # 本季度 deleted cases（2019Q1 起存在 DELETE 文件）
  del <- faers_deleted_cases(obj)

  # 目标药物 + 角色(PS/SS) 匹配，得到目标 primaryid
  drug <- d$drug
  match_idx <- grepl(DRUG_MATCH_PATTERN, tolower(drug$drugname)) &
               toupper(drug$role_cod) %chin% DRUG_ROLES
  tids <- unique(drug$primaryid[match_idx])
  n_tids <- length(tids)

  list(
    tids    = n_tids,
    deleted = del,
    # 保留目标报告的全部 drug 行（含合并用药，供 07 单药/联合分析）
    drug = if (n_tids > 0L) drug[primaryid %in% tids] else NULL,
    demo = if (n_tids > 0L) d$demo[primaryid %in% tids] else NULL,
    reac = if (n_tids > 0L) d$reac[primaryid %in% tids] else NULL,
    indi = if (n_tids > 0L) d$indi[primaryid %in% tids] else NULL,
    outc = if (n_tids > 0L) d$outc[primaryid %in% tids] else NULL
  )
}

# ------------------------------------------------------------------------------
# 3. 逐季度累积（仅保留目标子集，内存安全）
# ------------------------------------------------------------------------------
acc_demo <- list()
acc_drug <- list()
acc_reac <- list()
acc_indi <- list()
acc_outc <- list()
deleted_all <- character()
failed <- character()

known_age_units <- c("DEC", "YR", "YEAR", "MON", "WK", "WEEK",
                     "DY", "DAY", "HR", "HOUR", "SEC")

for (i in seq_along(raw_qdirs)) {
  qdir <- raw_qdirs[i]
  yr   <- years[i]
  qq   <- quarters[i]

  res <- tryCatch(
    process_quarter(qdir, yr, qq),
    error = function(e) structure(list(error = conditionMessage(e)), class = "import_error")
  )

  if (inherits(res, "import_error")) {
    failed <- c(failed, sprintf("%s: %s", basename(qdir), res$error))
    message(sprintf("[Import] 失败 %s: %s", basename(qdir), res$error))
    next
  }

  if (length(res$deleted)) deleted_all <- c(deleted_all, res$deleted)

  if (res$tids > 0L) {
    acc_demo[[length(acc_demo) + 1L]] <- res$demo
    acc_drug[[length(acc_drug) + 1L]] <- res$drug
    acc_reac[[length(acc_reac) + 1L]] <- res$reac
    acc_indi[[length(acc_indi) + 1L]] <- res$indi
    acc_outc[[length(acc_outc) + 1L]] <- res$outc
  }

  if (i %% 5L == 0L || i == length(raw_qdirs)) {
    message(sprintf("[Import] 进度 %d/%d (%s): 目标报告 %d",
                    i, length(raw_qdirs), basename(qdir), res$tids))
  }
}

if (length(failed)) {
  stop(sprintf("[Import] 以下季度解析失败，已中止：\n  %s",
               paste(failed, collapse = "\n  ")))
}

# ------------------------------------------------------------------------------
# 4. 合并累积数据
# ------------------------------------------------------------------------------
message("\n[Import] 合并各季度数据...")
demo <- rbindlist(acc_demo, fill = TRUE, use.names = TRUE)
drug <- rbindlist(acc_drug, fill = TRUE, use.names = TRUE)
reac <- rbindlist(acc_reac, fill = TRUE, use.names = TRUE)
indi <- rbindlist(acc_indi, fill = TRUE, use.names = TRUE)
outc <- rbindlist(acc_outc, fill = TRUE, use.names = TRUE)

message(sprintf("[Import] 合并后（去重前）: demo %d, drug %d, reac %d, indi %d, outc %d",
                nrow(demo), nrow(drug), nrow(reac), nrow(indi), nrow(outc)))

# ------------------------------------------------------------------------------
# 5. 年龄单位修正（DEC=十年 ×10；SEC=秒 ÷31536000；未知单位置 NA）
#    注：faers 包对 DEC 按 ×12 处理（bug），此处以 ×10 为准；SEC 未处理（按原值），
#    此处补正。
# ------------------------------------------------------------------------------
demo[, age := as.numeric(age)]
demo[toupper(age_cod) == "DEC", age_in_years := age * 10]
demo[toupper(age_cod) == "SEC", age_in_years := age / 31536000]
demo[!(toupper(age_cod) %chin% known_age_units), age_in_years := NA_real_]
# 剔除生物学不可信的年龄（负值/超高龄录入错误）
demo[, age_in_years := clamp_implausible_age(age_in_years)]

# ------------------------------------------------------------------------------
# 6. 去除 deleted cases（按 caseid）
# ------------------------------------------------------------------------------
if (length(deleted_all)) {
  deleted_all <- unique(deleted_all)
  n_before_del <- nrow(demo)
  demo <- demo[!caseid %in% deleted_all]
  message(sprintf("[Import] 去除 deleted cases: %d -> %d (删除 %d)",
                  n_before_del, nrow(demo), n_before_del - nrow(demo)))
}

# ------------------------------------------------------------------------------
# 7. 去重（canonical：先 primaryid，再 caseid，保留最新版本）
# ------------------------------------------------------------------------------
n_demo_raw <- nrow(demo)

# 7a. primaryid 去重（最新者在前）
setorderv(demo, c("year", "quarter", "fda_dt", "i_f_code", "event_dt"),
          order = c(-1L, -1L, -1L, 1L, -1L), na.last = TRUE)
demo <- unique(demo, by = "primaryid")
n_after_pid <- nrow(demo)

# 7b. caseid 去重（最新版本在前）
setorderv(demo, c("year", "quarter", "caseversion", "fda_dt", "i_f_code", "event_dt"),
          order = c(-1L, -1L, -1L, -1L, 1L, -1L), na.last = TRUE)
demo <- unique(demo, by = "caseid")
n_after_cid <- nrow(demo)

message(sprintf("[Import] 去重: 原始版本 %d -> primaryid 去重后 %d -> caseid 去重后 %d",
                n_demo_raw, n_after_pid, n_after_cid))

# 用幸存 primaryid 过滤其余表
surv <- demo$primaryid
drug <- drug[primaryid %in% surv]
reac <- reac[primaryid %in% surv]
indi <- indi[primaryid %in% surv]
outc <- outc[primaryid %in% surv]

# ------------------------------------------------------------------------------
# 8. 桥接为 UPPERCASE 列 schema（下游脚本期望的列名）
#    gender(原始码 F/M/UNK/NS) -> GNDR_COD；age_in_years 保持小写（下游统一）。
# ------------------------------------------------------------------------------
bridge_upper <- function(dt) {
  if (is.null(dt) || nrow(dt) == 0L) return(dt)
  data.table::setnames(dt, toupper(names(dt)))
  dt
}

demo <- bridge_upper(demo)
drug <- bridge_upper(drug)
reac <- bridge_upper(reac)
indi <- bridge_upper(indi)
outc <- bridge_upper(outc)

# demo 特殊映射
if ("GENDER" %in% names(demo)) data.table::setnames(demo, "GENDER", "GNDR_COD")
if ("AGE_IN_YEARS" %in% names(demo)) data.table::setnames(demo, "AGE_IN_YEARS", "age_in_years")

# source_quarter（用于季度覆盖核对）
demo[, source_quarter := paste0(YEAR, toupper(QUARTER))]

# ------------------------------------------------------------------------------
# 9. 保存
# ------------------------------------------------------------------------------
out <- list(demo = demo, drug = drug, reac = reac, indi = indi, outc = outc)
saveRDS(out, file.path(PATH_DATA_INT, "faers_filtered_all.rds"), compress = "gzip")

message(sprintf("\n[Import] 完成。已保存 data/interim/faers_filtered_all.rds"))
message(sprintf("[Import] demo %d, drug %d, reac %d, indi %d, outc %d",
                nrow(demo), nrow(drug), nrow(reac), nrow(indi), nrow(outc)))

# 季度覆盖核对
sq <- sort(unique(demo$source_quarter))
message(sprintf("[Import] 覆盖季度数: %d (预期 90)", length(sq)))
message(sprintf("[Import] 季度范围: %s .. %s", sq[1L], sq[length(sq)]))
