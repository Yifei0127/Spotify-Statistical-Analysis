"""Validate the published snapshot and report bindings. Run after the full build."""
import base64, csv, json, re
from pathlib import Path

def read(name):
    with open('output/'+name+'.csv',encoding='utf-8') as f:
        return list(csv.DictReader(f))

genres=read('genre_metrics')
assert len(genres)==114
def top(field):
    return {row['genre'] for row in sorted(genres,key=lambda r:(-float(r[field]),r['genre']))[:10]}
assert top('mean') & top('p70') == {'pop','k-pop'}
assert [len(top('mean') & top(k)) for k in ['p60','p70','p80']]==[3,2,1]
assert sum(int(row['tracks']) for row in genres)==113549
assert len(read('features'))==30 and len(read('correlations'))==11
models=read('models')
assert len(models)==4
for row in models:
    group=[r for r in read('folds') if r['model']==row['model']]
    assert len(group)==5 and sum(int(r['test']) for r in group)==89740
    weighted=sum(int(r['test'])*float(r['mae']) for r in group)/89740
    assert abs(weighted-float(row['mae']))<1e-8
html=Path('Spotify_Explorer.html').read_text(encoding='utf8')
assert '/*DATA*/' not in html and 'track_id' not in html and 'C:\\Users' not in html
model=json.loads(Path('PowerBI/Spotify.SemanticModel/model.bim').read_text())['model']
tables={t['name']:t for t in model['tables']}
for t in tables.values():
    expr=t['partitions'][0]['source']['expression']
    values=json.loads(base64.b64decode(re.search(r'FromText\("([^"]+)"',expr).group(1)))
    assert all(len(r)==len(t['columns']) for r in values)
report=json.loads(Path('PowerBI/Spotify.Report/report.json').read_text())
assert len(report['sections'])==4
for page in report['sections']:
    for v in page['visualContainers']:
        q=json.loads(v['config'])['singleVisual']['prototypeQuery']
        table=tables[q['From'][0]['Entity']]
        for expr in q['Select']:
            assert expr['NativeReferenceName'] in [a['name'] for a in table['columns']+table['measures']]
print("Snapshot, fold metrics and report field references verified.")

