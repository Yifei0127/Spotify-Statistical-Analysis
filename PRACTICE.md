# SQL practice | Spotify

Use output/spotify.sqlite after running build.py. Try each question before inspecting model.sql.

### 1. What does one row represent?

```sql
SELECT COUNT(*) AS rows_seen, COUNT(DISTINCT track_id) AS ids,
       ROUND(AVG(popularity), 2) AS mean_score
FROM complete;
```

Repeat with tracks. Explain why the mean can change even if the music did not change.

### 2. How many IDs have inconsistent scores?

```sql
SELECT track_id, COUNT(*) AS observations,
       MIN(popularity) AS lowest, MAX(popularity) AS highest
FROM complete
GROUP BY track_id
HAVING MIN(popularity) <> MAX(popularity)
ORDER BY highest-lowest DESC, track_id;
```

Expect 720 IDs. Why would MAX alone be optimistic?

### 3. Can a track carry several genre labels?

```sql
SELECT labels, COUNT(*) AS tracks
FROM tracks
GROUP BY labels ORDER BY labels;
```

Compare SUM(labels) with the row count in membership. What would happen if you joined back to the source on ID alone?

### 4. Which tracks score well within each genre?

```sql
WITH ranked AS (
 SELECT m.genre, t.track_name, t.popularity,
        ROW_NUMBER() OVER (PARTITION BY m.genre ORDER BY t.popularity DESC, t.track_id) AS position
 FROM membership m JOIN tracks t ON t.track_id=m.track_id
)
SELECT * FROM ranked WHERE position<=3 ORDER BY genre, position;
```

Expect 342 rows. Change ROW_NUMBER to DENSE_RANK and remove the ID tie-breaker to include ties. Explain the tradeoff.
