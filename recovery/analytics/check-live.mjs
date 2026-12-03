import assert from 'node:assert/strict';
import fs from 'node:fs';
process.stdin.setRawMode(true);
process.stdout.write('Ready for hidden password input.\n');
let input='';
const password=await new Promise(resolve=>{process.stdin.on('data',chunk=>{input+=chunk.toString();if(/[\r\n]/.test(input))resolve(input.trim());});});
process.stdin.setRawMode(false);process.stdin.pause();
console.log('Checking live collector');
const api='https://vranquest-analytics.chrisgroz.chatgpt.site';
const origin='https://vranquest.com';
async function call(path,{method='POST',body={},token='',headers={}}={}){
 return fetch(api+path,{method,signal:AbortSignal.timeout(15000),headers:{Origin:origin,'Content-Type':'application/json',...(token?{Authorization:'Bearer '+token}:{}),...headers},...(method==='POST'?{body:JSON.stringify(body)}:{})});
}
const results={};
results.anonymous=(await call('/api/visits',{method:'GET'})).status;assert.equal(results.anonymous,401);
results.forgedIdentity=(await call('/api/visits',{method:'GET',headers:{'oai-authenticated-user-id':'pretend','oai-authenticated-user-email':process.env.VRQ_TEST_OWNER_EMAIL||'owner@example.invalid'}})).status;assert.equal(results.forgedIdentity,401);
results.badPassword=(await call('/login',{body:{password:'test-wrong-password'}})).status;assert.equal(results.badPassword,401);
const login=await call('/login',{body:{password}});results.login=login.status;assert.equal(login.status,200);
const reportToken=(await login.json()).token;
const collect=await call('/collect');results.collect=collect.status;assert.equal(collect.status,200);assert.equal(collect.headers.get('access-control-allow-origin'),origin);
const receipt=(await collect.json()).token;
results.receiptCannotRead=(await call('/api/visits',{method:'GET',token:receipt})).status;assert.equal(results.receiptCannotRead,401);
results.name=(await call('/name',{token:receipt,body:{name:'Deployment check'}})).status;assert.equal(results.name,204);
const report=await call('/api/visits',{method:'GET',token:reportToken});assert.equal(report.status,200);
const rows=(await report.json()).visits;
const claim=JSON.parse(Buffer.from(receipt.split('.')[0],'base64url').toString());
const row=rows.find(row=>row.id===claim.id);assert.ok(row);assert.equal(row.name,'Deployment check');assert.ok(row.ip);
assert.notEqual(row.ip,'2a06:98c0:3600::103');
results.hasIp=Boolean(row.ip);results.country=row.country;results.city=row.city;results.region=row.region;results.browser=row.browser;
try{const trace=await(await fetch('https://www.cloudflare.com/cdn-cgi/trace')).text();const external=/^ip=(.+)$/m.exec(trace)?.[1];results.edgeIpMatches=external===row.ip;}catch{results.edgeIpMatches=null;}
results.apiCache=report.headers.get('cache-control');
fs.writeFileSync(new URL('./live-verification.json',import.meta.url),JSON.stringify(results,null,2));
console.log(JSON.stringify(results));
