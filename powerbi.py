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
schema='https://developer.microsoft.com/json-schemas/fabric/item/report/'
save('Spotify.Report/definition.pbir',{'$schema':schema+'definitionProperties/2.0.0/schema.json','version':'4.0','datasetReference':{'byPath':{'path':'../Spotify.SemanticModel'}}})
save('Spotify.SemanticModel/definition.pbism',{'version':'1.0','settings':{}})
tables=[]
def table(name,file,cols,measures):
    with (out/(file+'.csv')).open(encoding='utf-8-sig') as f:
        data=list(csv.DictReader(f))
    headings=list(cols.values())
    compact=[[r[k] if i==0 else float(r[k]) for i,k in enumerate(cols)] for r in data]
    b=base64.b64encode(json.dumps(compact).encode()).decode()
    m='Table.FromRows(Json.Document(Binary.FromText("'+b+'", BinaryEncoding.Base64)), type table ['+', '.join(h+(' = text' if not i else ' = number') for i,h in enumerate(headings))+'])'
    tables.append({'name':name,'columns':[{'name':h,'sourceColumn':h,'dataType':'string' if i==0 else 'double','summarizeBy':'none'} for i,h in enumerate(headings)],'partitions':[{'name':name,'mode':'import','source':{'type':'m','expression':m}}],'measures':[{'name':k,'expression':v,'formatString':'0.00%' if 'explained' in k or k=='Validation R2' else '0.00'} for k,v in measures.items()]})
table('Genres','genre_metrics',{'genre':'Genre','mean':'AverageScore','p70':'Rate70','median':'Midpoint'},
      {'Mean popularity':'AVERAGE(Genres[AverageScore])','Percent scoring 70+':'100 * AVERAGE(Genres[Rate70])'})
table('Scenarios','sensitivity',{'sample':'Scenario','gap':'Difference','r2':'RSquared'},
      {'Popularity gap':'MAX(Scenarios[Difference])','Share explained':'MAX(Scenarios[RSquared])'})
table('ValidationScores','models',{'model':'EstimatorName','mae':'AbsoluteErrorValue','r2':'R2Value'},
      {'Validation MAE':"MAX('ValidationScores'[AbsoluteErrorValue])",'Validation R2':"MAX('ValidationScores'[R2Value])"})
table('Features','features',{'feature':'Attribute','threshold':'Cutoff','std_gap':'Gap'},
      {'Standardized gap':'CALCULATE(MAX(Features[Gap]),Features[Cutoff]=70)'})
table('Importance','importance',{'feature':'Attribute','delta_mae':'Change'},
      {'Error increase':'MAX(Importance[Change])'})
save('Spotify.SemanticModel/model.bim',{'compatibilityLevel':1567,'model':{'culture':'en-US','sourceQueryCulture':'en-US','defaultPowerBIDataSourceVersion':'powerBI_V3','tables':tables}})
def definition(path,kind,schema_version,**data):
    save('Spotify.Report/definition/'+path,{'$schema':schema+'definition/'+kind+'/'+schema_version+'/schema.json',**data})

theme='CY25SU12'
definition('version.json','versionMetadata','1.0.0',version='2.0.0')
definition('report.json','report','2.0.0',
    themeCollection={'baseTheme':{'name':theme,'reportVersionAtImport':'5.55','type':'SharedResources'}},
    resourcePackages=[{'name':'SharedResources','type':'SharedResources','items':[
        {'name':theme,'path':'BaseThemes/'+theme+'.json','type':'BaseTheme'}]}])
pages=[]
def page(title,charts):
    pid=f'{len(pages)+1:020x}'
    pages.append(pid)
    folder='pages/'+pid+'/'
    definition(folder+'page.json','page','2.0.0',name=pid,displayName=title,
               width=1280,height=720,displayOption='FitToPage')
    for i,(table_name,column,measure,caption) in enumerate(charts):
        vid=f'{len(pages):010x}{i+1:010x}'
        def projection(kind,key):
            field={kind:{'Expression':{'SourceRef':{'Entity':table_name}},'Property':key}}
            return {'field':field,'queryRef':table_name+'.'+key,'nativeQueryRef':key}
        category=projection('Column',column)
        category['active']=True
        value=projection('Measure',measure)
        query={'queryState':{'Category':{'projections':[category]},'Y':{'projections':[value]}},
               'sortDefinition':{'sort':[{'field':value['field'],'direction':'Descending'}]}}
        def literal(text):
            return {'expr':{'Literal':{'Value':text}}}
        title_props={'show':literal('true'),'text':literal("'"+caption.replace("'","''")+"'")}
        definition(folder+'visuals/'+vid+'/visual.json','visualContainer','2.1.0',
                   name=vid,position=dict(x=20+i*630,y=20,z=i,width=610,height=680,tabOrder=i),
                   visual={'visualType':'clusteredBarChart','query':query,'drillFilterOtherVisuals':True,
                           'visualContainerObjects':{'title':[{'properties':title_props}]}})
page('01   Genre rankings',[('Genres','Genre','Mean popularity','Mean score by genre'),('Genres','Genre','Percent scoring 70+','Share scoring 70 or above (%)')])
page('02   Audio features',[('Features','Attribute','Standardized gap','70+ vs below 70 | difference in standard deviations'),('Importance','Attribute','Error increase','Change in held-out MAE after shuffling')])
page('03   Artist validation',[('ValidationScores','EstimatorName','Validation MAE','Average absolute error in points'),('ValidationScores','EstimatorName','Validation R2','Out-of-fold R squared')])
page('04   Data quality',[('Scenarios','Scenario','Popularity gap','Louder minus quieter | score difference'),('Scenarios','Scenario','Share explained','Loudness alone | in-sample R squared')])
definition('pages/pages.json','pagesMetadata','1.0.0',pageOrder=pages,activePageName=pages[0])

