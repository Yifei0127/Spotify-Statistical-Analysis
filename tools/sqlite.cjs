// Optional local SQLite adapter for systems without RSQLite. Node 24, no npm packages.
const { DatabaseSync } = require('node:sqlite');
const fs = require('node:fs');
const path = require('node:path');
const temp = process.argv[2];
const read = file => JSON.parse(fs.readFileSync(path.join(temp,file),'utf8'));
const rows = read('rows.json');
const names = Object.keys(rows[0]);
const db = new DatabaseSync(':memory:');
db.exec('CREATE TABLE raw ('+names.map((k,i)=>k+(i<5?' TEXT':' REAL')).join(',')+'); BEGIN');
const insert = db.prepare('INSERT INTO raw VALUES ('+names.map(()=>'?').join(',')+')');
for (const row of rows) insert.run(...names.map(k=>row[k]));
db.exec('COMMIT;'+fs.readFileSync('model.sql','utf8'));
for (const [name,sql] of Object.entries(read('queries.json'))) {
  fs.writeFileSync(path.join(temp,name+'.json'),JSON.stringify(db.prepare(sql).all()));
}
db.prepare('VACUUM INTO ?').run(path.join(temp,'spotify.sqlite'));
db.close();
fs.copyFileSync(path.join(temp,'spotify.sqlite'),'output/spotify.sqlite');
