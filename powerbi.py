"""Generate a portable Power BI Desktop project with embedded aggregate data."""
from pathlib import Path
import csv,json,base64
root=Path(__file__).resolve().parent
out=root/'output'
dest=root/'PowerBI'
def save(path,obj):
    f=dest/path
    f.parent.mkdir(exist_ok=True,parents=True)
    f.write_text(json.dumps(obj,ensure_ascii=False,indent=2),encoding='utf-8')
save('Spotify.pbip',{'version':'1.0','artifacts':[{'report':{'path':'Spotify.Report'}}],'settings':{'enableAutoRecovery':True}})
save('Spotify.Report/definition.pbir',{'version':'1.0','datasetReference':{'byPath':{'path':'../Spotify.SemanticModel'}}})
save('Spotify.SemanticModel/definition.pbism',{'version':'1.0','settings':{}})
tables=[]
def table(name,file,cols,measures):
    with (out/(file+'.csv')).open(encoding='utf-8-sig') as f:
        data=list(csv.DictReader(f))
    headings=list(cols.values())
    compact=[[r[k] if i==0 else float(r[k]) for i,k in enumerate(cols)] for r in data]
    b=base64.b64encode(json.dumps(compact).encode()).decode()
    m='Table.FromRows(Json.Document(Binary.FromText("'+b+'", BinaryEncoding.Base64)), type table ['+', '.join(h+(' = text' if not i else ' = number') for i,h in enumerate(headings))+'])'
    tables.append({'name':name,'columns':[{'name':h,'sourceColumn':h,'dataType':'string' if i==0 else 'double','summarizeBy':'none'} for i,h in enumerate(headings)],'partitions':[{'name':name,'mode':'import','source':{'type':'m','expression':m}}],'measures':[{'name':k,'expression':v,'formatString':'0.00%' if 'explained' in k else '0.00'} for k,v in measures.items()]})
table('Genres','genre_report',{'genre':'Genre','tracks':'TrackCount','avg_score':'Popularity','gap':'Difference','r2':'RSquared','energy':'Energy','danceability':'Danceability','loudness':'Loudness','threshold':'Cutoff'},{
 'Mean popularity':'AVERAGE(Genres[Popularity])','Within-genre gap':'AVERAGE(Genres[Difference])','Variation explained':'AVERAGE(Genres[RSquared])','Mean energy':'AVERAGE(Genres[Energy])','Mean danceability':'AVERAGE(Genres[Danceability])'})
table('Scenarios','sensitivity',{'sample':'Scenario','n':'Records','gap':'Difference','r2':'RSquared'},{
 'Popularity gap':'MAX(Scenarios[Difference])','Share explained':'MAX(Scenarios[RSquared])'})
table('Duration','duration_summary',{'duration_band':'DurationBand','tracks':'TrackCount','avg_score':'Popularity'},{
 'Average score':'AVERAGE(Duration[Popularity])','Track IDs':'SUM(Duration[TrackCount])'})
save('Spotify.SemanticModel/model.bim',{'compatibilityLevel':1567,'model':{'culture':'en-US','sourceQueryCulture':'en-US','defaultPowerBIDataSourceVersion':'powerBI_V3','tables':tables}})
pages=[]
def page(title,charts):
    idx=len(pages)
    vs=[]
    for i,(t,field,measure,caption) in enumerate(charts):
        x=20+630*(i%2);y=15+350*(i//2);w=610;h=338 if len(charts)>2 else 680
        pos=dict(x=x,y=y,width=w,height=h,z=i,tabOrder=i)
        sel=[];pro={}
        for role,kind,k in [('Category','Column',field),('Y','Measure',measure)]:
            ref=t+'.'+k
            sel.append({kind:{'Expression':{'SourceRef':{'Source':'s'}},'Property':k},'Name':ref,'NativeReferenceName':k})
            pro[role]=[{'queryRef':ref}]
        q={'Version':2,'From':[{'Name':'s','Entity':t,'Type':0}],'Select':sel,'OrderBy':[{'Direction':1 if t=='Duration' else 2,'Expression':{k:v for k,v in sel[0 if t=='Duration' else 1].items() if k in ('Measure','Column')}}]}
        def literal(s):return {'expr':{'Literal':{'Value':s}}}
        conf={'name':f'{idx+1:010x}{i+1:010x}','layouts':[{'id':0,'position':pos}],'singleVisual':{'visualType':'clusteredBarChart','projections':pro,'prototypeQuery':q,'drillFilterOtherVisuals':True,'vcObjects':{'title':[{'properties':{'show':literal('true'),'text':literal("'"+caption+"'")}}]}}}
        vs.append(dict(x=x,y=y,width=w,height=h,z=i,config=json.dumps(conf),filters='[]'))
    pages.append(dict(id=idx,name='ReportSection'+str(idx+1),displayName=title,ordinal=idx,filters='[]',width=1280,height=720,displayOption=1,visualContainers=vs))
page('01   Counting tracks',[('Scenarios','Scenario','Popularity gap','Louder minus quieter  |  popularity points'),('Scenarios','Scenario','Share explained','Variation explained by loudness'),('Duration','DurationBand','Average score','Mean popularity by duration'),('Duration','DurationBand','Track IDs','Unique tracks by duration')])
page('02   Genre comparisons',[('Genres','Genre','Mean popularity','Mean popularity by genre'),('Genres','Genre','Within-genre gap','Louder minus quieter  |  split at each genre median')])
page('03   Audio features',[('Genres','Genre','Mean energy','Mean energy'),('Genres','Genre','Mean danceability','Mean danceability')])
save('Spotify.Report/report.json',dict(config=json.dumps({'version':'5.55','activeSectionIndex':0,'settings':{'useStylableVisualContainerHeader':True}}),layoutOptimization=0,resourcePackages=[],sections=pages))
