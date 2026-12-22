# Usage: Rscript percent.R <coverage .rds> <package root>
#
# Coverage of each outermost function, from covr's object and R's own source
# positions, without reading the LCOV report: file, first line, last line,
# percent. A line with branches counts each branch; any other line counts once.
library(covr)
cov <- readRDS(commandArgs(TRUE)[1])
root <- commandArgs(TRUE)[2]
lines <- tally_coverage(cov, by = "line")
branches <- tally_coverage(cov, by = "branch")
lines$filename <- basename(lines$filename)
branches$filename <- basename(branches$filename)
at <- if ("line" %in% names(branches)) branches$line else branches$first_line
lines <- aggregate(value ~ filename + line, lines, min)

for (path in list.files(file.path(root, "R"), "[.][Rr]$", full.names = TRUE)) {
  file <- basename(path)
  b <- branches$filename == file
  l <- lines$filename == file & !(lines$line %in% at[b])
  walk <- function(e) {
    if (is.call(e) && identical(e[[1]], quote(`function`))) {
      span <- as.integer(e[[4]])[c(1, 3)]
      hits <- c(branches$value[b & at >= span[1] & at <= span[2]],
                lines$value[l & lines$line >= span[1] & lines$line <= span[2]])
      percent <- if (length(hits)) 100 * sum(hits > 0, na.rm = TRUE) / length(hits) else 0
      cat(file, span[1], span[2], round(percent, 4), sep = "\t")
      cat("\n")
    } else if (is.call(e) || is.expression(e)) {
      for (i in seq_along(e)) if (!identical(e[[i]], quote(expr = ))) walk(e[[i]])
    }
  }
  walk(parse(path, keep.source = TRUE, encoding = "UTF-8"))
}
