# Usage: Rscript static.R <package root>
#
# Every outermost function in R/*.R as R's own parser sees it, one per line:
# file, first line, last line, cyclomatic complexity, and the calls around it.
# The counting rules are written here a second time, on R's syntax tree, so
# that they do not share code with crapper.

# An empty argument, as in x[1, ], cannot be kept in a variable.
blank <- function(e, i) identical(e[[i]], quote(expr = ))

called <- function(e) {
  head <- e[[1]]
  if (is.call(head) && is.name(head[[1]]) && as.character(head[[1]]) %in% c("::", ":::")) head <- head[[3]]
  if (is.name(head) || is.character(head)) as.character(head) else ""
}

count <- function(e) {
  if (is.pairlist(e) || is.expression(e)) {
    n <- 0L
    for (i in seq_along(e)) if (!blank(e, i)) n <- n + count(e[[i]])
    return(n)
  }
  if (!is.call(e)) return(0L)
  name <- called(e)
  labels <- names(e)
  if (is.null(labels)) labels <- rep("", length(e))
  given <- vapply(seq_along(e), function(i) !blank(e, i), NA)
  n <- as.integer(name %in% c("if", "for", "while", "repeat", "&&", "||", "%||%"))
  if (name == "switch") {
    selector <- if ("EXPR" %in% labels) which(labels == "EXPR")[1] else which(labels == "" & seq_along(labels) > 1)[1]
    n <- sum(given[-c(1, selector)])
  }
  if (name %in% c("tryCatch", "withCallingHandlers", "try_fetch"))
    n <- sum(given & !labels %in% c("", "expr", "finally"))
  # the fourth element of a `function` call is its source reference
  for (i in seq_along(e)) if (given[i] && !(name == "function" && i == 4)) n <- n + count(e[[i]])
  n
}

walk <- function(e, file, context) {
  if (is.call(e) && identical(e[[1]], quote(`function`))) {
    at <- as.integer(e[[4]])
    cat(file, at[1], at[3], 1L + count(e), context, sep = "\t")
    cat("\n")
    return(invisible())
  }
  if (!is.call(e) && !is.expression(e) && !is.pairlist(e)) return(invisible())
  here <- ""
  if (is.call(e)) here <- substr(gsub("[\t\n ]+", " ", deparse(e[[1]], nlines = 1)[1]), 1, 40)
  labels <- names(e)
  for (i in seq_along(e)) if (!blank(e, i)) {
    label <- if (!is.null(labels) && nzchar(labels[i])) paste0("[", labels[i], "]") else ""
    walk(e[[i]], file, paste0(here, label, " < ", context))
  }
}

root <- commandArgs(TRUE)[1]
for (file in list.files(file.path(root, "R"), "[.][Rr]$", full.names = TRUE))
  walk(parse(file, keep.source = TRUE, encoding = "UTF-8"), basename(file), "top")
