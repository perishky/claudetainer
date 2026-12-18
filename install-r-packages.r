## Install the R packages listed in a CSV file (default: r-packages.csv
## next to this script). Usage: Rscript install-r-packages.r [packages.csv]
##
## The file has a header row and two columns:
##   package: the package name
##   source:  "cran", "bioconductor", or for GitHub the repository
##            as given to remotes::install_github(), e.g. "owner/repo",
##            "owner/repo@ref" or "owner/repo/subdir"
## Packages already installed are skipped.

options(repos = c(CRAN = "https://cloud.r-project.org"))

args = commandArgs(trailingOnly = TRUE)
if (length(args) > 0) {
  csv_file = args[1]
} else {
  script = sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
  csv_file = file.path(dirname(normalizePath(script)), "r-packages.csv")
}

packages = read.csv(csv_file, colClasses = "character", strip.white = TRUE)
if (ncol(packages) < 2)
  stop("'", csv_file, "' must have two columns: package and source")
packages = packages[, 1:2]
colnames(packages) = c("package", "source")
packages = packages[packages$package != "", ]

packages$type = ifelse(tolower(packages$source) == "cran", "cran",
                ifelse(tolower(packages$source) == "bioconductor", "bioconductor",
                       "github"))

## catch typos such as "CRAN " or "bioc" before installing anything
bad = packages$type == "github" &
      !grepl("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", packages$source)
if (any(bad))
  stop("Source must be 'cran', 'bioconductor' or a GitHub repository ",
       "('owner/repo'), not: ",
       paste0(packages$package[bad], " (", packages$source[bad], ")",
              collapse = ", "))

is_installed = function(pkg) pkg %in% rownames(installed.packages())

## install the installers first if they are needed
if (any(packages$type == "bioconductor") && !is_installed("BiocManager"))
  install.packages("BiocManager")
if (any(packages$type == "github") && !is_installed("remotes"))
  install.packages("remotes")

for (i in seq_len(nrow(packages))) {
  pkg = packages$package[i]
  if (is_installed(pkg))
    next
  switch(packages$type[i],
    cran = install.packages(pkg),
    bioconductor = BiocManager::install(pkg, update = FALSE, ask = FALSE),
    github = remotes::install_github(packages$source[i], upgrade = "never"))
}

missing = packages$package[!sapply(packages$package, is_installed)]
if (length(missing) > 0) {
  message("Failed to install: ", paste(missing, collapse = ", "))
  quit(status = 1)
}
