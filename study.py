"""Generate pooled and within-genre summaries plus artist-separated splits."""
from pathlib import Path
import sqlite3
import numpy as np
import pandas as pd

out = Path('output')
db = sqlite3.connect('file:output/spotify.sqlite?mode=ro', uri=True)
d = pd.read_sql('SELECT * FROM tracks ORDER BY track_id',db)
features = 'minutes danceability energy loudness speechiness acousticness instrumentalness liveness valence tempo'.split()
x = d[features + ['popularity']].copy()
assert np.isfinite(x).all().all()
x.corr().rename_axis('feature').to_csv(out/'correlations.csv')
summary = []
for threshold in [60,70,80]:
    high = x.popularity >= threshold
    for name in features:
        hi, lo = x.loc[high,name], x.loc[~high,name]
        summary.append([name,threshold,len(hi),len(lo),hi.mean(),lo.mean(),
                        (hi.mean()-lo.mean())/x[name].std()])
pd.DataFrame(summary,columns=['feature','threshold','above_n','below_n','above','below','std_gap']).to_csv(out/'features.csv',index=False)

# Aggregate points for the genre scatter plot. No raw tracks are published.
by = pd.read_sql('SELECT genre, '+','.join('avg('+k+') as '+k for k in features)+' FROM genre_tracks GROUP BY genre',db)
by.to_csv(out/'genre_audio.csv',index=False)
a = d.artists.str.split(';').map(lambda v: set(i.strip().casefold() for i in v))
lead = d.artists.str.split(';').str[0].str.strip().str.casefold()
rng = np.random.default_rng(42)
x['fold'] = lead.map(dict(zip(sorted(set(lead)),rng.permutation(lead.nunique())%5)))
for fold in range(5):
    test = x.fold==fold
    excluded = set().union(*a[test])
    train = a.map(excluded.isdisjoint)
    assert not (test & train).any() and excluded.isdisjoint(set().union(*a[train]))
    x['train'+str(fold)] = train.astype(int)
x.to_csv(out/'design.csv',index=False)
print(pd.read_csv(out/'features.csv').query("threshold==70").sort_values('std_gap').round(3))


