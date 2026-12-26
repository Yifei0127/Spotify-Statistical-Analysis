-- Grain: one row per source observation, then one track, then one track-genre pair.
CREATE VIEW complete AS
SELECT * FROM raw WHERE trim(artists) <> '' AND trim(album_name) <> '' AND trim(track_name) <> '';

-- Fail the build if attributes assumed stable here ever change within an ID.
CREATE TABLE tracks AS
SELECT track_id, MIN(artists) AS artists, MIN(track_name) AS track_name,
       AVG(popularity) AS popularity, MIN(popularity) AS low_score, MAX(popularity) AS high_score,
       COUNT(*) AS observations, COUNT(DISTINCT track_genre) AS labels,
       MIN(duration_ms)/60000.0 AS minutes, MIN(loudness) AS loudness,
       MIN(energy) AS energy, MIN(danceability) AS danceability, MIN(valence) AS valence,
       MIN(speechiness) AS speechiness, MIN(acousticness) AS acousticness,
       MIN(instrumentalness) AS instrumentalness, MIN(liveness) AS liveness, MIN(tempo) AS tempo
FROM complete GROUP BY track_id;
CREATE UNIQUE INDEX track_key ON tracks(track_id);

CREATE TABLE membership AS SELECT DISTINCT track_id, track_genre AS genre FROM complete;
CREATE UNIQUE INDEX pair_key ON membership(genre, track_id);

CREATE VIEW genre_tracks AS
SELECT m.genre, t.* FROM membership m JOIN tracks t ON m.track_id=t.track_id;

CREATE VIEW genres AS
WITH summary AS (
 SELECT genre, COUNT(*) AS tracks, AVG(popularity) AS avg_score,
        AVG(energy) AS energy, AVG(danceability) AS danceability,
        AVG(loudness) AS loudness, AVG(valence) AS valence,
        SUM(CASE WHEN popularity >= 70 THEN 1 ELSE 0 END) AS score_70_plus
 FROM genre_tracks GROUP BY genre
)
SELECT DENSE_RANK() OVER (ORDER BY avg_score DESC) AS genre_rank, summary.* FROM summary;

-- Rank within each label; track_id breaks ties for exactly ten rows.
CREATE VIEW leaders AS
WITH ranked AS (
 SELECT genre, artists, track_name, popularity,
        popularity-AVG(popularity) OVER(PARTITION BY genre) AS above_genre,
        ROW_NUMBER() OVER(PARTITION BY genre ORDER BY popularity DESC, track_id) AS position
 FROM genre_tracks
)
SELECT * FROM ranked WHERE position<=10;

-- The artist field can represent a collaboration. Do not credit this to each member.
CREATE VIEW credits AS
SELECT artists, COUNT(*) AS tracks, AVG(popularity) AS avg_score,
       SUM(CASE WHEN popularity >= 70 THEN 1 ELSE 0 END) AS score_70_plus
FROM tracks GROUP BY artists HAVING COUNT(*)>=10;

CREATE VIEW duration_summary AS
SELECT CASE WHEN minutes=0 THEN '6. Unknown' WHEN minutes<2 THEN '1. Under 2 min' WHEN minutes<3 THEN '2. 2 to <3 min'
 WHEN minutes<4 THEN '3. 3 to <4 min' WHEN minutes<5 THEN '4. 4 to <5 min'
 ELSE '5. 5+ min' END AS duration_band, COUNT(*) AS tracks, AVG(popularity) AS avg_score
FROM tracks GROUP BY duration_band;
CREATE VIEW observations AS SELECT loudness,popularity FROM complete;

-- Compare the typical track with the upper tail. A track counts once per label.
CREATE VIEW genre_metrics AS
WITH ordered AS (
 SELECT genre, popularity,
        ROW_NUMBER() OVER(PARTITION BY genre ORDER BY popularity,track_id) AS rn,
        COUNT(*) OVER(PARTITION BY genre) AS n
 FROM genre_tracks
)
SELECT genre, COUNT(*) AS tracks, AVG(popularity) AS mean,
 AVG(CASE WHEN rn IN ((n+1)/2,(n+2)/2) THEN popularity END) AS median,
 AVG(popularity>=60) AS p60, AVG(popularity>=70) AS p70, AVG(popularity>=80) AS p80,
 AVG(popularity=0) AS zero
FROM ordered GROUP BY genre;

-- Store each unordered pair once. Diagonals give per-genre totals.
-- Each ID belongs to a label at most once. Missing pairs have zero overlap.
CREATE VIEW overlap AS
SELECT a.genre AS first_label, b.genre AS second_label,
       SUM(t.popularity>=60) AS n60, SUM(t.popularity>=70) AS n70,
       SUM(t.popularity>=80) AS n80
FROM membership a JOIN membership b ON a.track_id=b.track_id AND a.genre<=b.genre
JOIN tracks t ON t.track_id=a.track_id
WHERE t.popularity>=60
GROUP BY a.genre,b.genre;
