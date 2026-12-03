# 快速测试 - 输出到控制台
source("d:/ContourInterpolation/MedArticle/R/00_config.R")
library(faers)

# 测试导入2个季度
d <- faers(years = c(2025, 2025), quarters = c("q3", "q4"),
           format = "ascii", dir = PATH_DATA_RAW)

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

# 查看关键字段
demo <- faers_get(d, "demo")
cat("\nDemo colnames:\n")
cat(paste(names(demo), collapse = "\n"), "\n")

drug <- faers_get(d, "drug")
cat("\nDrug colnames:\n")
cat(paste(names(drug), collapse = "\n"), "\n")

reac <- faers_get(d, "reac")
cat("\nReac colnames:\n")
cat(paste(names(reac), collapse = "\n"), "\n")
