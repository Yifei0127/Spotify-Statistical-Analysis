# Spotify popularity across 114 genres

[Explore the interactive report](https://yifei0127.github.io/spotify.html?v=6487433) · [View the SQL](model.sql) · [Review the model evaluation](evaluate.R)

**Which genres make useful benchmarks for an independent artist?** I compared 89,740 unique tracks using two measures of popularity. Only **pop and K-pop** made both top-ten lists at a cutoff of 70.

| Genre | Mean popularity (0–100) | Share scoring 70+ |
|---|---:|---:|
| Pop-film | 59.28 | 6.71% |
| Pop | 47.91 | 31.92% |

Pop-film leads on average score. Pop leads on the share of high-scoring tracks. Choose the measure that matches the comparison you want to make. In the [interactive report](https://yifei0127.github.io/spotify.html?v=6487433), switch between 60, 70 and 80 to see the overlap shrink from three genres to one.

### Can audio features help select reference tracks?

At 70+, instrumentalness showed the largest standardized difference between groups (−0.446 SD). A tree ensemble using ten audio features reduced average prediction error from 17.25 to 16.07 points for held-out artists. That leaves considerable uncertainty for individual tracks. I would use these features to describe a reference set and avoid forecasting release success from audio alone.

### What the sample can tell us

Each genre started with 1,000 rows, so the rankings cannot establish market share. I counted each track once overall and once per distinct genre membership for genre comparisons. This matters because 16,299 tracks carry multiple labels.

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

- [Split construction](study.py) assigns lead artist names to five folds (seed 42). For each test fold, remove any training track that shares a credited name with the test set, splitting on semicolons and normalizing case and whitespace. Aliases, name collisions and multiple versions of a recording remain possible.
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

To rebuild, use the original ALY6010 Kaggle Spotify track CSV (114,000 rows), Python 3.10+ with NumPy and pandas, SQLite 3.25+, and R with rpart. Run from this directory. Raw data, fold assignments, the local database and per-track exports stay local.

```sh
python build.py "spotify-tracks-dataset.csv"
Rscript robustness.R
python study.py
Rscript evaluate.R
python dashboard.py
python powerbi.py
python verify.py
```

The last two commands rebuild the optional Power BI project and run the full checks. For the offline interactive report, open `Spotify_Explorer.html` after running `dashboard.py`.

[Original course script](analysis.R) · [SQL exercises](PRACTICE.md) · [Optional Power BI source](PowerBI/)

</details>

The original course analysis by Yifei Huang is unchanged. The SQL pipeline, expanded analysis, validation and dashboards are AI-assisted portfolio work. This independent study is not affiliated with Spotify.
