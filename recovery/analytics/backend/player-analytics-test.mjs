import assert from 'node:assert/strict';
import fs from 'node:fs';
import {DatabaseSync} from 'node:sqlite';
import ts from 'typescript';
const data=code=>'data:text/javascript;base64,'+Buffer.from(code).toString('base64');
const compile=file=>ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{target:ts.ScriptTarget.ES2022,module:ts.ModuleKind.ES2022}}).outputText;
const source=compile('lib/visitor-api.ts').replace('"./visitors"',JSON.stringify(data(compile('lib/visitors.ts')))).replace('"./player-analytics"',JSON.stringify(data(compile('lib/player-analytics.ts'))));
const {visitorApi}=await import(data(source));
const sql=new DatabaseSync(':memory:');
for(const file of fs.readdirSync('drizzle').filter(x=>x.endsWith('.sql')).sort())sql.exec(fs.readFileSync('drizzle/'+file,'utf8'));
const DB={prepare(query){let args=[];return {bind(...values){args=values;return this;},async first(){return sql.prepare(query).get(...args)||null;},async all(){return {results:sql.prepare(query).all(...args)};},async run(){return sql.prepare(query).run(...args);}};},async batch(statements){sql.exec('BEGIN');try{const out=[];for(const statement of statements)out.push(await statement.run());sql.exec('COMMIT');return out;}catch(e){sql.exec('ROLLBACK');throw e;}}};
const env={DB,TOKEN_SECRET:'test-key',VISITOR_PASSWORD:'test-password',OWNER_EMAIL:'owner@example.test'};
let time=1800000000000;const realNow=Date.now;Date.now=()=>time;
function request(route,input={},token='',method='POST'){
 const r=new Request('https://example.test'+route,{method,headers:{origin:'https://vranquest.com','cf-connecting-ip':'203.0.113.7','content-type':'application/json',authorization:'Bearer '+token},...(method==='POST'?{body:JSON.stringify(input)}:{})});
 Object.defineProperty(r,'cf',{value:{country:'GB',region:'England',city:'London'}});return visitorApi(r,env);
}
try{
 const first=await (await request('/collect')).json();
 const second=await (await request('/collect',{playerToken:first.playerToken})).json();
 assert.equal(first.playerId,second.playerId);assert.equal(sql.prepare('SELECT COUNT(*) n FROM players').get().n,1);
 assert.equal(sql.prepare('SELECT sessions FROM players').get().sessions,2);
 assert.equal((await request('/name',{name:'New name'},second.token)).status,204);
 assert.equal(sql.prepare('SELECT name FROM players').get().name,'New name');
 assert.equal((await request('/api/analytics',{},first.token,'GET')).status,401);
 assert.equal((await request('/activity',{},first.playerToken)).status,401);
 time+=20000;
 const sample={seq:1,elapsedMs:20000,focusedMs:15000,playMs:10000,map:'MAP01',levels:[{map:'MAP01',score:500},{map:'MAP12',score:9000},{map:'HUDTUT',score:9000}]};
 assert.equal((await request('/activity',sample,first.token)).status,204);
 assert.equal((await request('/activity',sample,first.token)).status,204);
 assert.equal(sql.prepare('SELECT play_ms FROM players').get().play_ms,10000);
 assert.equal(sql.prepare('SELECT COUNT(*) n FROM player_levels').get().n,1);
 time+=15000;
 assert.equal((await request('/activity',{...sample,seq:2,elapsedMs:35000,focusedMs:25000,playMs:18000,levels:[{map:'MAP01',score:700},{map:'MAP02',score:100}]},first.token)).status,204);
 assert.equal((await request('/activity',sample,first.token)).status,204);
 const totals=sql.prepare('SELECT elapsed_ms,focused_ms,play_ms FROM players').get();assert.deepEqual({...totals},{elapsed_ms:35000,focused_ms:25000,play_ms:18000});
 assert.equal(sql.prepare('SELECT SUM(score) total FROM player_levels').get().total,800);
 time+=5000;
 await request('/activity',{seq:1,elapsedMs:2000,focusedMs:1500,playMs:1000,assisted:true},second.token);
 assert.equal(sql.prepare('SELECT play_ms FROM players').get().play_ms,19000);
 assert.equal(sql.prepare('SELECT assisted FROM players').get().assisted,1);
 const third=await (await request('/collect',{playerToken:'invalid'})).json();assert.notEqual(third.playerId,first.playerId);
 const reportToken=(await (await request('/login',{password:env.VISITOR_PASSWORD})).json()).token;
 const report=await (await request('/api/analytics',{},reportToken,'GET')).json();
 assert.equal(report.summary.players,2);assert.equal(report.summary.returning_players,1);assert.equal(report.summary.sessions,3);
 assert.equal(report.players[0].levels,2);assert.equal(report.players[0].score,800);assert.equal(report.visits.length,3);assert.equal(report.totalLevels,11);
 assert.equal((await request('/activity',sample,reportToken)).status,401);
 console.log('PASS: real SQL migrations, returning identity, name changes, cumulative/idempotent timing, out-of-order updates, score improvement, completion filtering and report authorisation');
}finally{Date.now=realNow;sql.close();}
