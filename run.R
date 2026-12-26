# Run with Rscript run.R or source("run.R") from the project root.
args <- commandArgs(trailingOnly=TRUE)
file <- if (length(args)) args[1] else "spotify-tracks-dataset.csv"
source("build.R")
build(file)
source("robustness.R")
source("benchmark.R")
source("study.R")
source("evaluate.R")
source("dashboard.R")
