# ==============================================================================
# 01_data_import_v2.R - FAERS数据导入与筛选（改进版）
# 策略：从原始ascii文件读取demo数据，与parquet缓存关联
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))
library(data.table)
library(arrow)

# 检查是否已有筛选后的数据（全量版本）
filtered_path <- file.path(PATH_DATA_INT, "faers_filtered_all.rds")

if (file.exists(filtered_path)) {
  message("[Import] 检测到已筛选的数据，直接加载...")
  faers_filtered <- readRDS(filtered_path)
} else {
  # Parquet缓存目录
  chunks_dir <- file.path(PATH_DATA_INT, "_chunks")
  compress_dir <- file.path(PATH_DATA_INT, "compress")

  # 目标药物名称（多种拼写形式）
  # 注意：fycompa是perampanel的商品名
  target_drugs_regex <- paste0(
    "(?i)(",  # 忽略大小写
    "perampanel|fycompa|",
    "lacosamide|vimpat|",
    "brivaracetam|briviact",
    ")"
  )

  # 获取所有drug parquet文件
  drug_files <- list.files(chunks_dir, pattern = "^drug_.*\\.parquet$", full.names = TRUE)
  message("[Import] 找到 ", length(drug_files), " 个drug文件")

  # 收集筛选后的数据
  all_demo <- list()
  all_drug <- list()
  all_reac <- list()
  all_indi <- list()
  all_outc <- list()

  for (i in seq_along(drug_files)) {
    # 从文件名提取季度
    quarter <- gsub("^drug_(.*)\\.parquet$", "\\1", basename(drug_files[i]))
    quarter_lower <- tolower(quarter)
    message(sprintf("[Import] 处理 %s (%d/%d)", quarter, i, length(drug_files)))

    tryCatch({
      # 读取drug表
      drug <- as.data.table(read_parquet(drug_files[i]))

      # 筛选目标药物（使用大写列名DRUGNAME）
      drug_filtered <- drug[grepl(target_drugs_regex, DRUGNAME)]

      if (nrow(drug_filtered) == 0) {
        message("  无目标药物，跳过")
        next
      }

      # 获取PRIMARYID（drug表用PRIMARYID关联）
      target_primaryids_drug <- unique(drug_filtered$PRIMARYID)
      message(sprintf("  目标药物报告: %d", length(target_primaryids_drug)))

      # 读取reac表
      reac_file <- file.path(chunks_dir, paste0("reac_", quarter, ".parquet"))
      if (!file.exists(reac_file)) {
        message("  reac文件不存在，跳过")
        next
      }
      reac <- as.data.table(read_parquet(reac_file))
      reac_filtered <- reac[PRIMARYID %in% target_primaryids_drug]

      # 保留目标药物全部reac记录（不按PT过滤）
      target_primaryids <- unique(drug_filtered$PRIMARYID)

      if (length(target_primaryids) == 0) {
        message("  无目标不良反应，跳过")
        next
      }

      message(sprintf("  目标药物报告: %d", length(target_primaryids)))

      # 从原始ascii文件读取demo数据
      demo_file <- NULL
      compress_subdirs <- list.dirs(compress_dir, recursive = FALSE, full.names = TRUE)
      for (subdir in compress_subdirs) {
        if (grepl(quarter_lower, tolower(basename(subdir)))) {
          ascii_dir <- file.path(subdir, "ascii")
          if (dir.exists(ascii_dir)) {
            demo_candidates <- list.files(ascii_dir, pattern = "^demo.*\\.txt$", full.names = TRUE, ignore.case = TRUE)
            if (length(demo_candidates) > 0) {
              demo_file <- demo_candidates[1]
              break
            }
          }
        }
      }

      if (is.null(demo_file) || !file.exists(demo_file)) {
        message("  demo文件不存在，跳过此季度")
        next
      }

      # 读取demo数据
      demo <- fread(demo_file, sep = "$", header = TRUE, na.strings = c("", "NA"),
                    blank.lines.skip = TRUE, keepLeadingZeros = TRUE)
      # 转换列名为大写
      setnames(demo, toupper(names(demo)))
      demo_final <- demo[PRIMARYID %in% target_primaryids]

      # 筛选最终数据
      drug_final <- drug_filtered[PRIMARYID %in% target_primaryids]
      reac_final <- reac_filtered[PRIMARYID %in% target_primaryids]

      # 读取indi和outc表
      indi_file <- file.path(chunks_dir, paste0("indi_", quarter, ".parquet"))
      outc_file <- file.path(chunks_dir, paste0("outc_", quarter, ".parquet"))

      indi_final <- if (file.exists(indi_file)) {
        indi <- as.data.table(read_parquet(indi_file))
        indi[PRIMARYID %in% target_primaryids]
      } else data.table()

      outc_final <- if (file.exists(outc_file)) {
        outc <- as.data.table(read_parquet(outc_file))
        outc[PRIMARYID %in% target_primaryids]
      } else data.table()

      # 添加季度标识
      demo_final[, source_quarter := quarter]

      all_demo[[i]] <- demo_final
      all_drug[[i]] <- drug_final
      all_reac[[i]] <- reac_final
      all_indi[[i]] <- indi_final
      all_outc[[i]] <- outc_final

      message(sprintf("  筛选完成: %d 份报告", nrow(demo_final)))

      # 清理内存
      rm(drug, reac, demo, drug_filtered, reac_filtered, demo_final, drug_final, reac_final)
      gc()

    }, error = function(e) {
      message("  错误: ", conditionMessage(e))
    })
  }

  # 合并筛选后的数据
  message("\n[Import] 合并筛选后的数据...")
  faers_filtered <- list(
    demo = rbindlist(all_demo, fill = TRUE),
    drug = rbindlist(all_drug, fill = TRUE),
    reac = rbindlist(all_reac, fill = TRUE),
    indi = rbindlist(all_indi, fill = TRUE),
    outc = rbindlist(all_outc, fill = TRUE)
  )

  # 保存
  message("[Import] 保存筛选后的数据...")
  saveRDS(faers_filtered, filtered_path, compress = "gzip")
  message("[Import] 筛选数据已保存: ", filtered_path)
}

# 数据概览
message("\n===== 数据概览 =====")
message("Demo: ", nrow(faers_filtered$demo), " 行")
message("Drug: ", nrow(faers_filtered$drug), " 行")
message("Reac: ", nrow(faers_filtered$reac), " 行")
message("Indi: ", nrow(faers_filtered$indi), " 行")
message("Outc: ", nrow(faers_filtered$outc), " 行")
message("唯一PRIMARYID数: ", length(unique(faers_filtered$demo$PRIMARYID)))

# 显示部分数据
if (nrow(faers_filtered$demo) > 0) {
  message("\n示例报告:")
  print(head(faers_filtered$demo, 3))
  message("\n示例药物:")
  print(head(faers_filtered$drug[, .(PRIMARYID, DRUGNAME)], 5))
  message("\n示例不良反应:")
  print(head(faers_filtered$reac[, .(PRIMARYID, PT)], 5))
}
