# Spotify genre benchmarking and popularity analysis

[Explore the interactive report](https://yifei0127.github.io/spotify.html?v=genre-pairs) · [SQL](model.sql) · [R analysis](benchmark.R)

**Which genre should an independent artist add to a reference playlist?** I compared 89,740 track IDs across 114 labels. I used a score of 70 as an exploratory cutoff, then checked how the answer changes at 60 and 80.

### Start with a sound, then check for duplicates

Pop-film leads on mean score (59.28). Pop has the highest share scoring 70+ (31.92%). Only pop and K-pop make both top tens. But even a highly ranked genre can add very little to an existing playlist.

Starting with the **317 pop IDs** scoring 70+ in this sample, each row below is a separate choice.

| Add one label | IDs at 70+ | Already in pop | New IDs | Combined IDs |
|---|---:|---:|---:|---:|
| Pop-film | 67 | 67 | **0** | 317 |
| Dance | 244 | 58 | **186** | 503 |
| Electro | 240 | 19 | **221** | 538 |

If electro fits the desired sound, it adds the most new IDs at 70+. At 60+, pop-film adds 320 IDs beyond pop. Set a musical direction and a score threshold before comparing coverage. Different releases can have different IDs even for the same recording.

### Would a different cleaning decision change the result?

Yes. We keep all 9,347 zero scores because their cause is unknown. If restricted to positive scores, dance leads at 70+ (244/505, 48.32%) ahead of pop (317/817, 38.80%). Including zeros gives 244/965 (25.28%) and 317/993 (31.92%) respectively. The overlap between the two top tens changes from two to five when zeros are excluded.

[Genre intersections](output/overlap.csv) · [Zero-score check](output/zero_check.csv)

### Can audio features help select reference tracks?

At 70+, instrumentalness showed the largest standardized difference between groups (−0.446 SD). A tree ensemble using ten audio features reduced average prediction error from 17.25 to 16.07 points for held-out artists. That leaves considerable uncertainty for individual tracks. I would use these features to describe a reference set and avoid forecasting release success from audio alone.

### What the sample can tell us

Each genre started with 1,000 rows, so the rankings cannot establish market share. I counted each track once overall and once per distinct genre membership for genre comparisons. This matters because 16,299 tracks carry multiple labels.

## Data source

The analysis uses the ALY6010 course copy of `spotify-tracks-dataset.csv`. The corresponding public reference is Maharshi Pandya’s [Spotify Tracks Dataset on Kaggle](https://www.kaggle.com/datasets/maharshipandya/-spotify-tracks-dataset). The [author’s public mirror](https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset) matches the schema, row count and first record used here. Its [upload history](https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset/commits/main) dates the CSV upload to June 14, 2023. The score collection date is unknown. The public description mentions 125 labels, while the course file contains 114 distinct labels.

The [mirror metadata](https://huggingface.co/datasets/maharshipandya/spotify-tracks-dataset/blob/main/README.md) lists BSD without a specific variant. The course copy's terms and byte-for-byte equivalence to the mirror are unverified. Obtain the data from the publisher under the applicable terms. This repository distributes summaries only.

<details>
<summary>Field guide and input version</summary>

| Field | Interpretation |
|---|---|
| `track_id` | Spotify track identifier used for counting and overlap |
| `track_genre` | One label per source row. IDs can recur across labels |
| `popularity` | Snapshot score from 0 to 100. It is not a stream count |
| `artists` | Semicolon-separated credits used to separate training and test tracks |
| `duration_ms`, `loudness`, `tempo` | Converted minutes, loudness in dB and tempo in BPM |
| Other audio inputs | Danceability, energy, speechiness, acousticness, instrumentalness, liveness and valence |

Course file SHA-256: `ec711ddd8f9b88a80c1a51b5a4f860b1c907d4ccff2e1e7f8bb5feec09377cb1`. Index columns are ignored. The [SQL overlap view](model.sql) stores one row per unordered pair with at least one shared ID at 60+. A diagonal is a label total. Absent pairs count as zero. [R checks](benchmark.R) compare each count to a direct set intersection.

</details>

<details>
<summary>Methods, validation and supporting data</summary>

| Score cutoff | IDs meeting cutoff | Labels in both top tens |
|---|---:|---:|
| 60 | 9,797 | 3 |
| 70 | 3,121 | 2 |
| 80 | 627 | 1 |

Thresholds are exploratory. Ties use alphabetical order. Every label started with exactly 1,000 rows, so the sample cannot tell us market share. [Genre metrics](output/genre_metrics.csv)

### 2. How do the tracks differ?

At 70+, instrumentalness averaged 0.034 versus 0.178 below 70. This was the largest absolute mean difference after dividing by each feature’s full-sample standard deviation (−0.446 SD). Danceability and loudness each differed by about +0.35 SD. These are unadjusted group differences. Genre mix and promotion may matter. The study does not show that changing a recording will raise its popularity.

[Group comparisons](output/features.csv) · [Pearson correlations](output/correlations.csv) · [Genre audio averages](output/genre_audio.csv)

### 3. Can audio estimate a score for an unseen artist?

| Model | MAE ↓ | RMSE ↓ | Out-of-fold R² |
|---|---:|---:|---:|
| Training mean | 17.25 | 20.60 | −0.26% |
| Loudness only | 17.21 | 20.56 | 0.17% |
| Linear, ten features | 16.75 | 20.30 | 2.67% |
| Tree ensemble | 16.07 | 19.73 | 8.06% |

The ensemble reduced MAE by 1.18 points relative to the training mean. Its error still averages about 16 points on a 0–100 scale. Use the features to describe reference tracks, not to forecast whether a release will succeed.

- [Split construction](study.R) reuses the original seed-42 split. [split.txt](split.txt) stores one fold number per distinct normalized lead artist in UTF-8 byte order. It contains no names, scores or predictions. For each test fold, remove any training track that shares a credited name with the test set, splitting on semicolons and normalizing case and whitespace. Aliases, name collisions and multiple versions of a recording remain possible.
- Each ID receives one prediction. Metrics pool all held-out predictions. R² uses the overall observed mean in the denominator, which is why fold training means can score below zero.
- Inputs are duration, danceability, energy, loudness, speechiness, acousticness, instrumentalness, liveness, valence and tempo. Per fold, 40 regression trees each use bootstrap rows and seven randomly sampled features per tree (seed 42). The high-score cutoff plays no part in model fitting.
- [Feature importance](output/importance.csv) averages the increase in held-out MAE after one shuffle per feature per fold. Correlated features can share predictive information. [Fold results](output/folds.csv)

### 4. What does a row mean?

[Audit](output/audit.csv) · [Loudness sensitivity](output/sensitivity.csv)

One of 114,000 rows lacked artist, album and title and had zero duration. After removal, 450 repeated ID–genre pairs collapsed into 113,549 distinct memberships. Overall results count each track ID once. 16,299 IDs belong to multiple labels. Summing genre counts will double count them.

I retained 9,347 zero scores and averaged scores across observations for each ID because 720 IDs had conflicts without timestamps. The original louder-minus-quieter gap was 0.89 points. Counting IDs once gave 2.01 at the original cutoff and 2.19 after recomputing the median. This illustrates why row weighting matters.

</details>

<details>
<summary>Reproduce the analysis</summary>

**Rebuild just the interactive report** from the eleven published summary tables with R and `jsonlite`. Run `source("dashboard.R")` in RStudio from the repository root, then open `Spotify_Explorer.html` in a browser.

**Reproduce the full study** with the original 114,000-row ALY6010 Spotify tracks CSV saved as `spotify-tracks-dataset.csv` in the repository root. Use R 4.5 with UTF-8 support. If using the public dataset.csv, rename it first. The checks require the course snapshot’s counts and artist assignments. Install the packages once, then run the second line for each rebuild.

```r
install.packages(c("DBI", "RSQLite", "stringi", "jsonlite", "rpart"))
source("run.R")
```

The default adapter uses DBI and RSQLite. If RSQLite is unavailable, [the fallback](tools/sqlite.cjs) runs the same SQL via Node.js 24’s built-in SQLite engine. The fallback was tested end to end with R 4.5.1 and Node.js 24.24.0.

[build.R](build.R) loads the CSV and runs [model.sql](model.sql) in SQLite. [robustness.R](robustness.R) checks the impact of cleaning decisions. [benchmark.R](benchmark.R) checks all label pairs and zero-score scenarios. [study.R](study.R) computes feature differences and separates artists. [evaluate.R](evaluate.R) fits and tests the models. [dashboard.R](dashboard.R) embeds the summaries into the HTML template. The raw data, database and track-level exports remain local. The optional Power BI snapshot is separate from this workflow.

[Original course script](extras/analysis.R) · [SQL exercises](extras/PRACTICE.md) · [Optional Power BI source](PowerBI/)

</details>

The original course analysis by Yifei Huang is unchanged. The SQL pipeline, expanded analysis, validation and dashboards are AI-assisted portfolio work. This independent study is not affiliated with Spotify.
