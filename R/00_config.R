# ==============================================================================
# 00_config.R - 全局配置
# 研究课题：第三代新型抗癫痫药物（ASMs）在儿童群体中的攻击行为
#           与自杀意念信号研究
# 药物：仑帕奈(Perampanel)、拉考沙胺(Lacosamide)、布立西坦(Brivaracetam)
# ==============================================================================

# --- R库路径配置（确保用户库优先） ---
user_lib <- file.path(Sys.getenv("USERPROFILE"), "Documents", "R", "library")
if (dir.exists(user_lib)) {
  .libPaths(c(user_lib, .libPaths()))
}

# --- 路径配置 ---
PATH_PROJECT  <- "d:/ContourInterpolation/MedArticle"
PATH_DATA_RAW <- file.path(PATH_PROJECT, "data/raw")
PATH_DATA_EXT <- file.path(PATH_PROJECT, "data/external")
PATH_DATA_INT <- file.path(PATH_PROJECT, "data/interim")
PATH_DATA_PRO <- file.path(PATH_PROJECT, "data/processed")
PATH_OUTPUT   <- file.path(PATH_PROJECT, "output")
PATH_TABLES   <- file.path(PATH_OUTPUT, "tables")
PATH_FIGURES  <- file.path(PATH_OUTPUT, "figures")

# MedDRA词典路径（需用户自行放置）
PATH_MEDDRA   <- file.path(PATH_DATA_EXT, "MedDRA")

# --- 研究时间范围 ---
YEAR_START <- 2004
QUARTER_START <- "q1"
YEAR_END <- 2026
QUARTER_END <- "q2"

# --- 目标药物定义 ---
# 通用名 + 商品名双重检索
DRUG_DEFINITIONS <- list(
  perampanel = list(
    generic = c("perampanel"),
    brand   = c("fycompa"),
    label   = "Perampanel",
    label_cn = "\u4ed1\u5e15\u5948",  # 仑帕奈
    fda_approval_year = 2012
  ),
  lacosamide = list(
    generic = c("lacosamide"),
    brand   = c("vimpat"),
    label   = "Lacosamide",
    label_cn = "\u62c9\u8003\u6c99\u80fa",  # 拉考沙胺
    fda_approval_year = 2008
  ),
  brivaracetam = list(
    generic = c("brivaracetam"),
    brand   = c("briviact"),
    label   = "Brivaracetam",
    label_cn = "\u5e03\u7acb\u897f\u5766",  # 布立西坦
    fda_approval_year = 2016
  )
)

# 合并所有检索词（小写，用于匹配）
DRUG_SEARCH_TERMS <- lapply(DRUG_DEFINITIONS, function(d) {
  tolower(c(d$generic, d$brand))
})

# 合并为一个忽略大小写的正则（入库阶段药物名匹配）
DRUG_MATCH_PATTERN <- paste0(
  "(?i)(",
  paste(unique(unlist(DRUG_SEARCH_TERMS)), collapse = "|"),
  ")"
)

# --- 年龄范围与分层 ---
# 注意：AGE_MIN/AGE_MAX 仅作为「分析期」年龄过滤界，供下游分析按需过滤儿科子集；
# 存储层(01/02)保存全年龄数据，不再据此截断。
AGE_MIN <- 4
AGE_MAX <- 17

AGE_GROUPS <- list(
  infant      = list(min = 0,  max = 1,   label = "Infant (<1)",          label_cn = "\u5a74\u513f(<1\u5c81)"),
  toddler     = list(min = 1,  max = 4,   label = "Toddler (1-3)",        label_cn = "\u5e7c\u513f(1-3\u5c81)"),
  preschool   = list(min = 4,  max = 6,   label = "Preschool (4-5)",      label_cn = "\u5b66\u9f84\u524d(4-5\u5c81)"),
  school_age  = list(min = 6,  max = 12,  label = "School-age (6-11)",    label_cn = "\u5b66\u9f84\u671f(6-11\u5c81)"),
  adolescence = list(min = 12, max = 18,  label = "Adolescence (12-17)",  label_cn = "\u9752\u6625\u671f(12-17\u5c81)"),
  adult       = list(min = 18, max = 45,  label = "Adult (18-44)",        label_cn = "\u6210\u4eba(18-44\u5c81)"),
  middle_age  = list(min = 45, max = 65,  label = "Middle-aged (45-64)",  label_cn = "\u4e2d\u5e74(45-64\u5c81)"),
  elderly     = list(min = 65, max = Inf, label = "Elderly (65+)",        label_cn = "\u8001\u5e74(65\u5c81\u53ca\u4ee5\u4e0a)")
)

# \u513f\u79d1\u5206\u5c42 key\uff08\u7528\u4e8e\u9700\u8981\u513f\u79d1\u5b50\u96c6\u7684\u5206\u5c42\u5206\u6790\uff09
PEDIATRIC_KEYS <- c("preschool", "school_age", "adolescence")

# key -> \u4e2d\u6587\u6807\u7b7e \u6620\u5c04\uff08\u4f9b 04/07/08 \u663e\u793a\uff09
AGE_GROUP_LABELS_CN <- vapply(AGE_GROUPS, function(g) g$label_cn, character(1))

# --- 核心临床终点：MedDRA PT术语 ---
# 攻击行为相关PT（基于MedDRA标准化术语）
PT_AGGRESSION <- c(
  "Aggression",
  "Agitation",
  "Anger",
  "Argumentativeness",
  "Assault",
  "Belligerence",
  "Disruptive behaviour",
  "Hostility",
  "Impulsivity",
  "Irritability",
  "Physical assault",
  "Verbal aggression",
  "Aggressive behaviour",
  "Anger outburst",
  "Behavioural disorder",
  "Conduct disorder",
  "Oppositional defiant disorder",
  "Temper tantrum",
  "Threatening behaviour"
)

# 自杀意念相关PT
PT_SUICIDALITY <- c(
  "Suicidal ideation",
  "Suicide attempt",
  "Completed suicide",
  "Self-injurious behaviour",
  "Intentional self-injury",
  "Intentional overdose",
  "Suicidal behaviour",
  "Depression suicidal",
  "Self-harm ideation",
  "Suicide threat",
  "Intentional self-harm"
)

# --- 癫痫适应症PT术语 ---
PT_EPILEPSY <- c(
  "Epilepsy",
  "Seizure",
  "Generalised tonic-clonic seizure",
  "Partial seizure",
  "Partial-onset seizure",
  "Focal seizure",
  "Complex partial seizures",
  "Simple partial seizures",
  "Tonic clonic movements",
  "Generalised seizure",
  "Absence seizure",
  "Atonic seizure",
  "Myoclonic seizure",
  "Tonic seizure",
  "Clonic seizure",
  "Lennox-Gastaut syndrome",
  "Dravet syndrome",
  "West syndrome",
  "Status epilepticus",
  "Seizure disorder",
  "Refractory epilepsy",
  "Intractable epilepsy",
  "Epileptic encephalopathy"
)

# --- PT 向量 -> 忽略大小写正则（下游按需过滤用） ---
pt_to_regex <- function(terms) {
  paste0("(?i)(", paste(terms, collapse = "|"), ")")
}
PT_AGGRESSION_REGEX  <- pt_to_regex(PT_AGGRESSION)
PT_SUICIDALITY_REGEX <- pt_to_regex(PT_SUICIDALITY)
PT_EPILEPSY_REGEX    <- pt_to_regex(PT_EPILEPSY)

# --- 药物角色代码 ---
# 入库阶段仅保留首要(PS)与次要(SS)怀疑药物角色
DRUG_ROLES <- c("PS", "SS")

# --- 严重结局代码 ---
SERIOUS_OUTCOMES <- c(
  "DE",  # Death
  "LT",  # Life-threatening
  "HO",  # Hospitalization
  "DS",  # Disability
  "CA",  # Congenital anomaly (纳入但本研究不关注)
  "RI",  # Required intervention (纳入但本研究不关注)
  "OT"   # Other serious
)

# 核心严重结局（致死、危及生命、住院、致残）
CORE_SERIOUS_OUTCOMES <- c("DE", "LT", "HO", "DS")

# --- 去激发转归代码 ---
# 阳性去激发：停药后症状缓解
POSITIVE_DECHALLENGE <- c(
  "R",   # Rechallenge/dechallenge resolved
  "S"    # Suspect drug stopped, event abated
)

# --- 信号检测阈值 ---
ROR_CI_LOWER_THRESHOLD <- 1    # ROR置信区间下限阈值
PRR_THRESHOLD <- 2              # PRR阈值
MIN_CASE_COUNT <- 3             # 最小报告数阈值（PRR经典标准要求a>=3）

# --- 辅助函数：药物检索词匹配 ---
# 对drugname进行小写匹配
match_drug <- function(drugname, drug_key) {
  drugname_lower <- tolower(drugname)
  terms <- DRUG_SEARCH_TERMS[[drug_key]]
  sapply(drugname_lower, function(x) any(sapply(terms, function(t) grepl(t, x, fixed = TRUE))))
}

# --- 生物学合理年龄界（剔除明显的数据录入错误：负年龄 / 超高龄） ---
# FAERS 原始数据存在少量录入错误（如 AGE=-1 且 AGE_COD=YR、AGE=50 且 AGE_COD=DEC → 500 岁）。
# 单位换算正确后，仍应把这些「生物学不可信」的值置 NA，避免污染年龄范围统计。
AGE_PLAUSIBLE_MIN <- 0
AGE_PLAUSIBLE_MAX <- 120
clamp_implausible_age <- function(age) {
  age[!is.na(age) & (age < AGE_PLAUSIBLE_MIN | age > AGE_PLAUSIBLE_MAX)] <- NA_real_
  age
}

# --- 辅助函数：年龄分组（单一事实来源 AGE_GROUPS） ---
# 将年龄(岁)映射为 AGE_GROUPS 的分组 key，超出范围返回 NA；结果按 AGE_GROUPS 顺序为 factor
classify_age_group <- function(age, groups = AGE_GROUPS) {
  keys <- names(groups)
  out  <- rep(NA_character_, length(age))
  ok   <- !is.na(age)
  for (k in keys) {
    g <- groups[[k]]
    idx <- ok & age >= g$min & (is.infinite(g$max) | age < g$max)
    out[idx] <- k
  }
  factor(out, levels = keys)
}

# --- 输出确认 ---
message("[Config] 项目路径: ", PATH_PROJECT)
message("[Config] 数据范围: ", YEAR_START, QUARTER_START, " - ", YEAR_END, QUARTER_END)
message("[Config] 目标药物: ", paste(names(DRUG_DEFINITIONS), collapse = ", "))
message("[Config] 年龄范围: ", AGE_MIN, "-", AGE_MAX, " 岁")
message("[Config] 攻击行为PT数: ", length(PT_AGGRESSION))
message("[Config] 自杀意念PT数: ", length(PT_SUICIDALITY))
message("[Config] 癫痫适应症PT数: ", length(PT_EPILEPSY))
