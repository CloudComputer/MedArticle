# 检查del文件列名和结构
source("d:/ContourInterpolation/MedArticle/R/00_config.R")
library(arrow)
library(data.table)

chunks_dir <- file.path(PATH_DATA_INT, "_chunks")

# 检查del表列名
del_file <- file.path(chunks_dir, "del_2021Q4.parquet")
if (file.exists(del_file)) {
  del <- as.data.table(read_parquet(del_file))
  cat("Del columns:\n")
  cat(paste(names(del), collapse = ", "), "\n\n")
  cat("Del sample (first 2 rows):\n")
  print(head(del, 2))
} else {
  cat("del_2021Q4.parquet not found\n")
}

# 检查drug表列名
drug_file <- file.path(chunks_dir, "drug_2021Q4.parquet")
if (file.exists(drug_file)) {
  drug <- as.data.table(read_parquet(drug_file))
  cat("\nDrug columns:\n")
  cat(paste(names(drug), collapse = ", "), "\n")
}

# 检查reac表列名
reac_file <- file.path(chunks_dir, "reac_2021Q4.parquet")
if (file.exists(reac_file)) {
  reac <- as.data.table(read_parquet(reac_file))
  cat("\nReac columns:\n")
  cat(paste(names(reac), collapse = ", "), "\n")
}
