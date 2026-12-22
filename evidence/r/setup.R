# Installs covr and the packages under test, and unpacks the same versions' source.
snapshot <- Sys.getenv("SNAPSHOT")
lib <- Sys.getenv("R_LIBS")
packages <- c("ggplot2", "shiny", "Matrix", "lme4", "data.table",
              "dplyr", "knitr", "mlr3", "Seurat", "survival")
# used by the packages' own tests
helpers <- c("covr", "testthat", "testit", "rpart", "bench", "callr", "minqa", "nloptr")
dir.create(lib, FALSE); dir.create("/packages", FALSE)
.libPaths(c(lib, .libPaths()))
options(
  repos = sprintf("https://p3m.dev/cran/__linux__/jammy/%s", snapshot),
  HTTPUserAgent = sprintf("R/%s R (%s)", getRversion(),
    paste(getRversion(), R.version$platform, R.version$arch, R.version$os)),
  Ncpus = 8, timeout = 600)
wanted <- c(helpers, packages)
for (attempt in 1:3) {
  missing <- setdiff(wanted, rownames(installed.packages(lib)))
  if (length(missing)) install.packages(missing, lib = lib, quiet = TRUE)
}
missing <- setdiff(wanted, rownames(installed.packages(lib)))
if (length(missing)) stop("not installed: ", toString(missing))
options(repos = sprintf("https://p3m.dev/cran/%s", snapshot))
sources <- download.packages(packages, tempdir(), type = "source", quiet = TRUE)
for (file in sources[, 2]) untar(file, exdir = "/packages")
print(sapply(c("covr", packages), function(p) as.character(packageVersion(p, lib))))
