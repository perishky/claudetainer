options(repos = c(CRAN = "https://cloud.r-project.org"))

cran_packages = c(
  "BiocManager",
  "coin",
  "cowplot",
  "data.table",
  "devtools",
  "dplyr",
  "e1071",
  "Cairo",
  "easyPubMed",
  "GGally",
  "ggplot2",
  "glmnet",
  "haven",
  "igraph",
  "kableExtra",
  "kknn",
  "knitr",
  "lgr",
  "MASS",
  "mclust",
  "mlr3verse",
  "neuralnet",
  "partykit",
  "precrec",
  "pROC",
  "quarto",
  "ranger",
  "readr",
  "remotes",
  "reshape",
  "rmarkdown",
  "roxygen2",
  "rpart",
  "tableone",
  "testthat",
  "tidyverse",
  "xgboost")

bioc_packages = c(
  "biomaRt",
  "IlluminaHumanMethylation450kanno.ilmn12.hg19",
  "IlluminaHumanMethylationEPICanno.ilm10b4.hg19",
  "IlluminaHumanMethylationEPICv2anno.20a1.hg38")

## names are package names, values are github repositories
git_packages = c(
  mlr3extralearners = "mlr-org/mlr3extralearners@*release",
  geograbi = "yousefi138/geograbi",
  eval.save = "perishky/eval.save",
  ajive = "perishky/r_jive",
  meffonym = "perishky/meffonym",
  ewaff = "perishky/ewaff",
  dmrff = "perishky/dmrff",
  meffil = "perishky/meffil",
  mustashe = "jhrcook/mustashe")

installed_packages = rownames(installed.packages())

for (pkg in c(cran_packages,"remotes")) {
  if (!pkg %in% installed_packages) {
    install.packages(pkg)
    installed_packages = rownames(installed.packages())
  }
}

for (pkg in bioc_packages) {
  if (!pkg %in% installed_packages) {
    BiocManager::install(pkg)
    installed_packages = rownames(installed.packages())
  }
}

for (pkg in names(git_packages)) {
  if (!pkg %in% installed_packages) {
    remotes::install_github(git_packages[[pkg]], upgrade = "never")
    installed_packages = rownames(installed.packages())
  }
}

missing = setdiff(c(cran_packages, bioc_packages, names(git_packages)),
                  rownames(installed.packages()))
if (length(missing) > 0) {
  message("Failed to install: ", paste(missing, collapse = ", "))
  quit(status = 1)
}
