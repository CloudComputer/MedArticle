# ==============================================================================
# test_pipeline.R - 小规模流程测试
# 使用2个季度数据验证整个流程的可行性
# ==============================================================================

# 先加载配置（包含.libPaths设置），再加载包
source("d:/ContourInterpolation/MedArticle/R/00_config.R")

library(faers)
library(data.table)

# 创建临时输出目录
test_dir <- file.path(PATH_DATA_INT, "test")
dir.create(test_dir, recursive = TRUE, showWarnings = FALSE)

message("===== 小规模流程测试 =====")
message("使用 2025Q3 和 2025Q4 数据进行测试")

# ------------------------------------------------------------------------------
# Step 1: 数据导入测试
# ------------------------------------------------------------------------------
message("\n--- Step 1: 数据导入 ---")

test_data <- tryCatch({
  faers(
    years    = c(2025, 2025),
    quarters = c("q3", "q4"),
    format   = "ascii",
    dir      = PATH_DATA_RAW,
    compress_dir = test_dir
  )
}, error = function(e) {
  message("faers()解析失败: ", conditionMessage(e))
  NULL
})

if (is.null(test_data)) {
  # 尝试使用已解压的目录
  message("尝试从已解压目录加载...")
  test_data <- tryCatch({
    faers_parse(
      path = file.path(PATH_DATA_RAW, "2025Q3"),
      format = "ascii",
      year = 2025,
      quarter = "q3",
      compress_dir = test_dir
    )
  }, error = function(e) {
    message("从目录解析也失败: ", conditionMessage(e))
    NULL
  })
}

if (!is.null(test_data)) {
  message("数据导入成功!")
  message("  类: ", class(test_data)[1])
  message("  季度数: ", length(test_data@year))
  message("  报告数: ", length(faers_primaryid(test_data)))

  # 查看各表结构
  for (field in c("demo", "drug", "indi", "reac", "outc", "ther")) {
    dt <- tryCatch(faers_get(test_data, field), error = function(e) NULL)
    if (!is.null(dt)) {
      message(sprintf("  %s: %d 行, %d 列 [%s]",
                      field, nrow(dt), ncol(dt),
                      paste(names(dt)[1:min(5, ncol(dt))], collapse = ", ")))
    }
  }
} else {
  message("数据导入失败，尝试直接读取txt文件...")
  # 直接读取测试
  demo_file <- file.path(PATH_DATA_RAW, "2025Q3", "ASCII", "DEMO25Q3.txt")
  if (file.exists(demo_file)) {
    demo_test <- fread(demo_file, nrows = 5)
    message("直接读取DEMO25Q3.txt成功, 列名: ", paste(names(demo_test), collapse = ", "))
  } else {
    # 检查其他路径
    alt_file <- file.path(PATH_DATA_RAW, "2025Q3", "ascii", "DEMO25Q3.txt")
    if (file.exists(alt_file)) {
      demo_test <- fread(alt_file, nrows = 5)
      message("直接读取成功(小写路径), 列名: ", paste(names(demo_test), collapse = ", "))
    } else {
      message("找不到DEMO文件，列出2025Q3目录内容:")
      q3_dir <- file.path(PATH_DATA_RAW, "2025Q3")
      if (dir.exists(q3_dir)) {
        print(list.files(q3_dir, recursive = TRUE))
      }
    }
  }
}

message("\n===== 测试完成 =====")
