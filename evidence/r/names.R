# Usage: Rscript names.R <package>
#
# The functions that exist once the package is loaded: class, tab, name. The
# class is empty for a plain function.
pkg <- commandArgs(TRUE)[1]
ns <- suppressPackageStartupMessages(asNamespace(pkg))
found <- character()
put <- function(class, name) if (length(name)) found <<- c(found, paste(class, name, sep = "\t"))
closure <- function(f) is.function(f) && !is.primitive(f)

for (n in ls(ns, all.names = TRUE)) {
  o <- get0(n, ns, inherits = FALSE)
  if (inherits(o, "R6ClassGenerator")) {
    for (part in c("public_methods", "private_methods", "active")) put(o$classname, names(o[[part]]))
  } else if (inherits(o, "ggproto")) {
    members <- ls(o, all.names = TRUE)
    put(class(o)[1], Filter(function(m) closure(get(m, o)), members))
  } else if (closure(o) && !is(o, "standardGeneric") && !inherits(o, "S7_object") &&
             identical(environment(o), ns)) put("", n)
}
for (g in getGenerics(ns)) {
  generic <- as.character(g)
  tables <- tryCatch(list(findMethods(g, where = ns)), error = function(e) list())
  for (table in tables) for (m in table@.Data) if (is(m, "MethodDefinition")) {
    class <- as.character(m@defined)
    name <- switch(generic, coerce = sprintf("as(%s)", class[2]),
                   "coerce<-" = sprintf("as(%s)<-", class[2]), generic)
    put(class[1], name)
  }
}
for (k in getClasses(ns)) {
  d <- getClass(k, where = ns)
  if (is.function(d@validity)) put(k, "validity")
  if (is(d, "refClassRepresentation")) {
    methods <- d@refMethods
    for (x in ls(methods, all.names = TRUE)) {
      m <- methods[[x]]
      if (is(m, "refMethodDef") && identical(m@refClassName, k) && !grepl("#", x)) put(k, x)
    }
  }
}
writeLines(unique(found))
