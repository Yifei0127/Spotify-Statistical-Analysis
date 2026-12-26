# Spotify popularity and loudness

**Individual project · ALY6010 · R**

[Analysis script](analysis.R) · tidyverse, janitor and dplyr

## Does loudness help explain popularity?

A comparison of 113,999 complete track records found a 0.89-point mean popularity difference between louder and quieter groups. Loudness explained only about 0.25% of the variation in popularity. Repeated track IDs limit the independence assumption.

## Reproduction

Place the Kaggle Spotify tracks CSV in the repository root as `spotify-tracks-dataset.csv` and run `Rscript analysis.R`. The script produces plots, t-tests and a linear model. The histogram excludes zero popularity scores. The raw dataset is not redistributed.

[Explore my portfolio](https://yifei0127.github.io/) · Yifei Huang · Northeastern University
