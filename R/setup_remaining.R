# 安装剩余缺失包
user_lib <- file.path(Sys.getenv("USERPROFILE"), "Documents", "R", "library")
dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(c(user_lib, .libPaths()))

cat("Installing BiocManager...\n")
if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager", lib = user_lib, repos = "https://cloud.r-project.org/")
}
cat("BiocManager:", requireNamespace("BiocManager", quietly = TRUE), "\n")

cat("Installing BiocParallel from Bioconductor...\n")
BiocManager::install("BiocParallel", lib = user_lib, ask = FALSE, update = FALSE, force = TRUE)
cat("BiocParallel:", requireNamespace("BiocParallel", quietly = TRUE), "\n")

cat("Installing openEBGM from Bioconductor...\n")
BiocManager::install("openEBGM", lib = user_lib, ask = FALSE, update = FALSE, force = TRUE)
cat("openEBGM:", requireNamespace("openEBGM", quietly = TRUE), "\n")

cat("Installing faers from local source...\n")
faers_path <- "d:/ContourInterpolation/MedArticle/faers-devel"
tryCatch({
  install.packages(faers_path, lib = user_lib, repos = NULL, type = "source")
  cat("faers installed!\n")
}, error = function(e) {
  cat("Direct install failed:", e$message, "\n")
  cat("Trying with INSTALL_opts...\n")
  install.packages(faers_path, lib = user_lib, repos = NULL, type = "source",
                   INSTALL_opts = "--no-multiarch")
})
cat("faers:", requireNamespace("faers", quietly = TRUE), "\n")

cat("\n===== Final Check =====\n")
pkgs <- c("faers", "data.table", "ggplot2", "scales", "survival",
          "BiocParallel", "MCMCpack", "openEBGM", "httr2", "curl",
          "vroom", "rvest", "cli", "rlang", "brio", "xml2")
for (p in pkgs) cat(sprintf("  %-20s %s\n", p, if(requireNamespace(p,quietly=TRUE)) "OK" else "MISSING"))
