# An R profile that keeps the coverage object crapper's own covr command
# makes, so the percentages can be worked out a second time from the same run.
setHook(packageEvent("covr", "onLoad"), function(...) if (nzchar(Sys.getenv("KEEP_COV"))) {
  ns <- asNamespace("covr")
  original <- get("lcov", ns)
  unlockBinding("lcov", ns)
  assign("lcov", function(x, file) {
    saveRDS(x, Sys.getenv("KEEP_COV"))
    original(x, file)
  }, ns)
})
