# 快速测试faers数据导入
source("d:/ContourInterpolation/MedArticle/R/00_config.R")
library(faers)

# 测试导入2个季度
d <- faers(years = c(2025, 2025), quarters = c("q3", "q4"),
           format = "ascii", dir = PATH_DATA_RAW)

sink("d:/ContourInterpolation/MedArticle/data/interim/test_result.txt")
cat("Class:", class(d)[1], "\n")
cat("Years:", paste(d@year, collapse = ", "), "\n")
cat("Reports:", length(faers_primaryid(d)), "\n")
cat("Standardized:", d@standardization, "\n")
cat("Deduped:", d@deduplication, "\n")

for (field in c("demo", "drug", "indi", "reac", "outc", "ther", "rpsr")) {
  dt <- tryCatch(faers_get(d, field), error = function(e) NULL)
  if (!is.null(dt)) {
    cat(sprintf("%s: %d rows, %d cols [%s]\n",
                field, nrow(dt), ncol(dt),
                paste(names(dt)[1:min(5, ncol(dt))], collapse = ", ")))
  }
}

# 查看demo中的年龄和药物相关字段
demo <- faers_get(d, "demo")
cat("\nDemo age-related cols:\n")
age_cols <- grep("age", names(demo), value = TRUE, ignore.case = TRUE)
cat(paste(age_cols, collapse = ", "), "\n")

cat("\nDemo sex-related cols:\n")
sex_cols <- grep("sex|gndr", names(demo), value = TRUE, ignore.case = TRUE)
cat(paste(sex_cols, collapse = ", "), "\n")

# 查看drug表
drug <- faers_get(d, "drug")
cat("\nDrug cols:\n")
cat(paste(names(drug), collapse = ", "), "\n")

# 查看reac表
reac <- faers_get(d, "reac")
cat("\nReac cols:\n")
cat(paste(names(reac), collapse = ", "), "\n")

sink()
cat("Test results written to test_result.txt\n")
