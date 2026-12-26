"""Python 3.10+ and SQLite 3.25+. Run from any directory."""
from pathlib import Path
import sqlite3, csv, sys
root=Path(__file__).resolve().parent
out=root/'output'
out.mkdir(exist_ok=True)
source=Path(sys.argv[1]) if len(sys.argv)>1 else root/'spotify-tracks-dataset.csv'
db=sqlite3.connect(':memory:')
columns='track_id artists album_name track_name track_genre popularity duration_ms loudness energy danceability valence speechiness acousticness instrumentalness liveness tempo'.split()
def rows():
    with source.open(encoding='utf-8-sig',newline='') as f:
        reader=csv.DictReader(f)
        for i,row in enumerate(reader,2):
            text=[row[k] for k in columns[:5]]
            if not text[0].strip() or not text[4].strip(): raise ValueError(f'Missing key: row {i}')
            yield text+[int(row[k]) for k in columns[5:7]]+[float(row[k]) for k in columns[7:]]
db.execute('CREATE TABLE raw('+','.join(k+(' TEXT' if i<5 else ' REAL NOT NULL') for i,k in enumerate(columns))+', CHECK(popularity BETWEEN 0 AND 100 AND duration_ms>=0 AND energy BETWEEN 0 AND 1 AND danceability BETWEEN 0 AND 1 AND valence BETWEEN 0 AND 1 AND speechiness BETWEEN 0 AND 1 AND acousticness BETWEEN 0 AND 1 AND instrumentalness BETWEEN 0 AND 1 AND liveness BETWEEN 0 AND 1 AND tempo>=0))')
db.executemany('INSERT INTO raw VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',rows())
db.executescript((root/'model.sql').read_text(encoding='utf-8-sig'))
def scalar(sql): return db.execute(sql).fetchone()[0]
stable=' OR '.join('MIN('+k+')<>MAX('+k+')' for k in columns if k not in ('track_id','popularity','track_genre'))
if scalar('SELECT COUNT(*) FROM (SELECT track_id FROM complete GROUP BY track_id HAVING '+stable+')'):
    raise ValueError('Unexpected attribute conflicts within track IDs')
audit={
 'raw_rows':'raw','complete_rows':'complete','unique_tracks':'tracks','genre_pairs':'membership',
 'genres':'genres','multi_genre_tracks':'tracks WHERE labels>1',
 'conflicting_scores':'tracks WHERE low_score<>high_score','zero_duration':'tracks WHERE minutes=0','zero_scores':'tracks WHERE popularity=0'}
audit={k:scalar('SELECT COUNT(*) FROM '+v) for k,v in audit.items()}
if scalar('SELECT SUM(labels) FROM tracks')!=audit['genre_pairs'] or scalar('SELECT SUM(observations) FROM tracks')!=audit['complete_rows']:
    raise ValueError('Count reconciliation failed')
print(audit)
with (out/'audit.csv').open('w',newline='') as f:
    writer=csv.writer(f);writer.writerow(['metric','value']);writer.writerows(audit.items())
for table,order in [('genre_metrics','genre'),('observations','loudness,popularity'),('tracks','track_id'),('membership','genre,track_id'),('genres','genre_rank,genre'),
                    ('leaders','genre,position'),('duration_summary','duration_band'),('credits','score_70_plus DESC,artists')]:
    q=db.execute('SELECT * FROM '+table+' ORDER BY '+order)
    with (out/(table+'.csv')).open('w',encoding='utf-8',newline='') as f:
        writer=csv.writer(f); writer.writerow([c[0] for c in q.description]);writer.writerows(q)
with sqlite3.connect(out/'spotify.sqlite') as dest: db.backup(dest)
db.close()
