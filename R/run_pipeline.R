# ==============================================================================
# run_pipeline.R - FAERS数据分析完整流程
# ==============================================================================

source(file.path("d:/ContourInterpolation/MedArticle", "R/00_config.R"))

# 记录开始时间
start_time <- Sys.time()
message(strrep("=", 80))
message("FAERS数据分析项目 - 完整流程")
message(strrep("=", 80))
message(sprintf("开始时间: %s", start_time))

# 脚本路径
R_dir <- file.path("d:/ContourInterpolation/MedArticle", "R")
scripts <- c(
  "01_data_import_v3.R",
  "02_data_filter_v2.R",
  "04_baseline_v2.R",
  "05_clinical_features_v2.R",
  "06_signal_detection_v2.R",
  "07_subgroup_analysis_v2.R",
  "08_visualization_v2.R"
)

# 执行每个脚本
for (i in seq_along(scripts)) {
  script_path <- file.path(R_dir, scripts[i])

  message("\n")
  message(strrep("-", 80))
  message(sprintf("[%d/%d] 执行: %s", i, length(scripts), scripts[i]))
  message(strrep("-", 80))

  if (!file.exists(script_path)) {
    message(sprintf("警告: 脚本不存在，跳过: %s", scripts[i]))
    next
  }

  tryCatch({
    source(script_path, echo = FALSE)
  }, error = function(e) {
    message(sprintf("错误: %s", conditionMessage(e)))
    stop(e)
  })
}

# 记录结束时间
end_time <- Sys.time()
elapsed <- difftime(end_time, start_time, units = "mins")

message("\n")
message(strrep("=", 80))
message("流程执行完成")
message(strrep("=", 80))
message(sprintf("开始时间: %s", start_time))
message(sprintf("结束时间: %s", end_time))
message(sprintf("总耗时: %.1f 分钟", as.numeric(elapsed)))
