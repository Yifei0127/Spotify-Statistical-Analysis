"""Build a standalone, aggregate-only dashboard. No network, audio or individual tracks."""
import json,csv,sqlite3
from pathlib import Path
root=Path(__file__).resolve().parent
out=root/'output'
def read(name):
    with (out/(name+'.csv')).open(encoding='utf-8-sig') as f:
        return [{k:(v if k in ('genre','sample','metric','duration_band') else float(v)) for k,v in row.items()} for row in csv.DictReader(f)]
data={n:read(n) for n in ('genre_report','sensitivity','duration_summary','audit')}
with sqlite3.connect(out/'spotify.sqlite') as db:
    data['mean']=db.execute('SELECT AVG(popularity) FROM tracks').fetchone()[0]
html=(root/'template.html').read_text(encoding='utf-8').replace('/*DATA*/',json.dumps(data,separators=(',',':')).replace('<',r'\u003c'))
(root/'Spotify_Explorer.html').write_text(html,encoding='utf-8')
