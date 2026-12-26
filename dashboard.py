"""Generate the public standalone dashboard using only summaries."""
import csv, json
from pathlib import Path
root=Path(__file__).resolve().parent
def value(v):
    try: return float(v)
    except ValueError: return v
def read(name):
    with (root/'output'/(name+'.csv')).open(encoding='utf-8-sig') as f:
        return [{k:value(v) for k,v in row.items()} for row in csv.DictReader(f)]
data={n:read(n) for n in 'genre_metrics genre_audio features correlations importance models folds audit sensitivity'.split()}
payload=json.dumps(data,separators=(',',':'),allow_nan=False).replace('<',r'\u003c')
html=(root/'template.html').read_text(encoding='utf-8').replace('/*DATA*/',payload)
(root/'Spotify_Explorer.html').write_text(html,encoding='utf-8')
