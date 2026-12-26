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
report_dir=Path("PowerBI/Spotify.Report")
assert not (report_dir/"report.json").exists(), "Do not mix legacy and enhanced files"
folder=report_dir/"definition"
def read_json(path):
    return json.loads(path.read_text(encoding="utf8"))
report=read_json(folder/"report.json")
theme=report["themeCollection"]["baseTheme"]
assert any(item["name"]==theme["name"] and item["type"]=="BaseTheme" and
           item["path"]=="BaseThemes/"+theme["name"]+".json"
           for package in report["resourcePackages"] if package["type"]==theme["type"]
           for item in package["items"])
assert read_json(report_dir/"definition.pbir")["version"]=="4.0"
meta=read_json(folder/"pages/pages.json")
assert len(set(meta["pageOrder"]))==4 and meta["activePageName"] in meta["pageOrder"]
for page_id in meta["pageOrder"]:
    page=folder/"pages"/page_id
    assert read_json(page/"page.json")["name"]==page_id
    visuals=list(page.glob("visuals/*/visual.json"))
    assert len(visuals)==2
    for visual in visuals:
        config=read_json(visual)
        assert config["name"]==visual.parent.name
        query=config["visual"]["query"]["queryState"]
        for role,kind in [('Category','Column'),('Y','Measure')]:
            field=query[role]["projections"][0]["field"][kind]
            table=tables[field["Expression"]["SourceRef"]["Entity"]]
            assert field["Property"] in [a["name"] for a in table[kind.lower()+"s"]]
print("Verified data, theme, pages, visuals and model bindings.")


# Validate the inputs to both third-page measures against all four held-out results.
scores=tables["ValidationScores"]
expr=scores["partitions"][0]["source"]["expression"]
data=json.loads(base64.b64decode(re.search(r'FromText\("([^"]+)"',expr).group(1)))
assert data == [[m["model"], float(m["mae"]),float(m["r2"])] for m in models]
assert len(set(row[0] for row in data))==4
for measure,col in zip(scores["measures"],["AbsoluteErrorValue","R2Value"]):
    assert measure["expression"] == "MAX('ValidationScores'["+col+"])"
    assert col in [c["name"] for c in scores["columns"]]
for path in (folder/"pages"/meta["pageOrder"][2]).glob("visuals/*/visual.json"):
    q=read_json(path)["visual"]["query"]
    assert q["sortDefinition"]["sort"][0]["field"]==q["queryState"]["Y"]["projections"][0]["field"]
    for role in ("Category","Y"):
        projection=q["queryState"][role]["projections"][0]
        spec=next(iter(projection["field"].values()))
        assert spec["Expression"]["SourceRef"]["Entity"]=="ValidationScores"
        assert projection["queryRef"]=="ValidationScores."+spec["Property"]
print("Validated page 3 model rows, measures, categories and sort fields.")
