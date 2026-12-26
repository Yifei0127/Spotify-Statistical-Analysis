# Does louder music score higher on Spotify?

[Explore 114 genres](https://yifei0127.github.io/spotify.html) · [SQL](model.sql) · [R sensitivity tests](robustness.R) · [Power BI project](PowerBI/) · [Portfolio](https://yifei0127.github.io/)

**The unit of analysis changes the apparent gap.** The louder group averaged 0.89 more popularity points across 113,999 complete rows. Counting each of 89,740 IDs once increased the gap to 2.19 points. Loudness alone explained just 0.51% of track-level variation in a linear regression. I would not use loudness alone to rank tracks.

## What changed?

| Sample | N | Median split (dB) | Louder minus quieter | Linear R² |
|---|---:|---:|---:|---:|
| Complete observations | 113,999 | −7.004 | +0.89 | 0.25% |
| Unique IDs, original threshold | 89,740 | −7.004 | +2.01 | 0.51% |
| Unique IDs, new threshold | 89,740 | −7.185 | +2.19 | 0.51% |
| Exclude IDs with conflicting scores | 89,020 | −7.188 | +2.24 | 0.53% |

Holding the original cutoff fixed accounts for most of the shift. In each comparison the louder group is strictly above the cutoff. R² uses continuous loudness. [All six scenarios](output/sensitivity.csv)

Within each genre, I split tracks at that genre’s own median. The louder group scored higher in **65 genres** and lower in **49**. For example, the difference was −3.32 points in acoustic and +1.34 in afrobeat. The groups overlap, so these are descriptive comparisons rather than independent tests. Genre scores describe this sample, not audience size or streaming revenue.

## Data decisions

- The course CSV contains 114,000 rows. One row with zero duration and blank artist, album and title was excluded. I retained 9,347 IDs with popularity zero.
- The remaining data has 450 extra occurrences of the same ID–genre pair and 16,299 IDs with multiple genres. A separate membership table keeps 113,549 distinct pairs. A track may appear in multiple genre charts. Adding their counts would double count tracks.
- 720 IDs have conflicting popularity values. No timestamp identifies a latest value. I used the arithmetic mean across observations per ID and tested minimum, maximum and exclusion. Stable metadata and feature values are checked before export. Different IDs for the same recording can remain.
- The SQL also ranks tracks within genres, compares durations and summarizes artist credits. Collaborations stay together. The 70-point cutoff is an exploratory threshold.
- These data cannot show that making a track louder causes a change in popularity.

## Run locally

Open Spotify_Explorer.html offline, or extract the entire repository and open PowerBI/Spotify.pbip in a compatible Power BI Desktop installation. Refresh the Power BI model to import embedded aggregate rows. No credentials or external sources are required. Select individual bars to cross-filter visuals from the same table. The three summary tables are independent.

To reproduce from the course copy of the Kaggle Spotify tracks dataset, use Python 3.10+ with SQLite 3.25+ and base R 4.5.1 from the repository root. Supply the CSV locally. Source data, artist lists and individual track results are excluded from version control.

```sh
python build.py "spotify-tracks-dataset.csv"
Rscript robustness.R
python dashboard.py
python powerbi.py
```

[SQL walkthrough](PRACTICE.md) · [Quality checks](output/audit.csv) · [Genre results](output/genre_report.csv)

## Project history

Individual work by Yifei Huang. The original [ALY6010 R script](analysis.R) is unchanged. It requires tidyverse, janitor and dplyr, uses the original rows and excludes zero popularity only from its popularity histogram. The SQLite pipeline, robustness analysis and dashboard are a subsequent AI-assisted portfolio extension.