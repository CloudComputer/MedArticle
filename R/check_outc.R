# 检查outc表结构
source("d:/ContourInterpolation/MedArticle/R/00_config.R")
library(data.table)

data <- readRDS(file.path(PATH_DATA_PRO, "faers_perampanel_filtered.rds"))
cat("Outc columns:\n")
cat(paste(names(data$outc), collapse = ", "), "\n")
print(head(data$outc, 5))
