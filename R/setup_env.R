# 分步安装依赖包
user_lib <- file.path(Sys.getenv("USERPROFILE"), "Documents", "R", "library")
dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(c(user_lib, .libPaths()))

repos <- "https://cloud.r-project.org/"

# 第1步：安装基础依赖（无需编译或已预编译）
pkgs_step1 <- c("data.table", "cli", "rlang", "brio", "curl", "xml2", "vroom", "httr2", "scales")
cat("=== Step 1: Core dependencies ===\n")
for (pkg in pkgs_step1) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    cat(sprintf("  Installing %s...\n", pkg))
    tryCatch(
      install.packages(pkg, lib = user_lib, repos = repos, quiet = FALSE),
      error = function(e) cat(sprintf("  FAILED: %s\n", e$message))
    )
  } else {
    cat(sprintf("  OK: %s\n", pkg))
  }
}

# 第2步：ggplot2 及其依赖
cat("\n=== Step 2: ggplot2 ===\n")
if (!requireNamespace("ggplot2", quietly = TRUE)) {
  install.packages("ggplot2", lib = user_lib, repos = repos, quiet = FALSE)
} else {
  cat("  OK: ggplot2\n")
}

# 第3步：BiocManager + BiocParallel
cat("\n=== Step 3: BiocParallel ===\n")
if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager", lib = user_lib, repos = repos, quiet = FALSE)
}
BiocManager::install("BiocParallel", lib = user_lib, ask = FALSE, update = FALSE)

# 第4步：MCMCpack
cat("\n=== Step 4: MCMCpack ===\n")
if (!requireNamespace("MCMCpack", quietly = TRUE)) {
  install.packages("MCMCpack", lib = user_lib, repos = repos, quiet = FALSE)
} else {
  cat("  OK: MCMCpack\n")
}

# 第5步：openEBGM
cat("\n=== Step 5: openEBGM ===\n")
if (!requireNamespace("openEBGM", quietly = TRUE)) {
  BiocManager::install("openEBGM", lib = user_lib, ask = FALSE, update = FALSE)
} else {
  cat("  OK: openEBGM\n")
}

# 第6步：rvest
cat("\n=== Step 6: rvest ===\n")
if (!requireNamespace("rvest", quietly = TRUE)) {
  install.packages("rvest", lib = user_lib, repos = repos, quiet = FALSE)
} else {
  cat("  OK: rvest\n")
}

# 第7步：安装本地 faers 包
cat("\n=== Step 7: faers (local) ===\n")
faers_path <- "d:/ContourInterpolation/MedArticle/faers-devel"
if (!requireNamespace("faers", quietly = TRUE)) {
  tryCatch({
    install.packages(faers_path, lib = user_lib, repos = NULL, type = "source")
    cat("  faers installed!\n")
  }, error = function(e) {
    cat(sprintf("  faers FAILED: %s\n", e$message))
  })
} else {
  cat("  OK: faers\n")
}

# 最终验证
cat("\n===== Final Verification =====\n")
required <- c("faers", "data.table", "ggplot2", "scales", "survival",
              "BiocParallel", "MCMCpack", "openEBGM", "httr2", "curl",
              "vroom", "rvest", "cli", "rlang", "brio", "xml2")
all_ok <- TRUE
for (pkg in required) {
  status <- if (requireNamespace(pkg, quietly = TRUE)) "OK" else "MISSING"
  cat(sprintf("  %-20s %s\n", pkg, status))
  if (status == "MISSING") all_ok <- FALSE
}
cat(sprintf("\nOverall: %s\n", if(all_ok) "ALL OK" else "SOME PACKAGES MISSING"))
