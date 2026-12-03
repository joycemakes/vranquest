import assert from 'node:assert/strict';
import fs from 'node:fs';
import ts from 'typescript';
const compile=file=>ts.transpileModule(fs.readFileSync(file,'utf8'),{compilerOptions:{target:ts.ScriptTarget.ES2022,module:ts.ModuleKind.ES2022}}).outputText;
const data=code=>'data:text/javascript;base64,'+Buffer.from(code).toString('base64');
const source=compile('lib/visitor-api.ts').replace('"./visitors"',JSON.stringify(data(compile('lib/visitors.ts')))).replace('"./player-analytics"',JSON.stringify(data(compile('lib/player-analytics.ts'))));
const {visitorApi,signToken,verifyToken,locate}=await import(data(source));
let inserts=[],updates=[],attempts=0,visits=0;
const env={TOKEN_SECRET:'test-signing-key-only',VISITOR_PASSWORD:'test-password-only',OWNER_EMAIL:'owner@example.test',DB:{
 prepare(sql){return {sql,bind(...args){this.args=args;return this;},async first(){return {n:sql.includes('login_attempts')?attempts:visits};},async all(){return {results:[{name:'Example'}]};},async run(){updates.push(this);}};},
 async batch(statements){for(const s of statements){if(s.sql.startsWith('INSERT INTO visits')){inserts.push(s);visits++;}if(s.sql.startsWith('INSERT INTO login_attempts'))attempts++;if(s.sql.startsWith('UPDATE visits SET name'))updates.push(s);}}
}};
function request(path,{method='POST',origin='https://vranquest.com',token='',body={},ip='203.0.113.7'}={}){
 const headers={'origin':origin,'cf-connecting-ip':ip,'content-type':'application/json','user-agent':'Mozilla/5.0 Windows Chrome/130.0'};
 if(token) headers.authorization='Bearer '+token;
 const r=new Request('https://example.test'+path,{method,headers,...(method==='POST'?{body:JSON.stringify(body)}:{})});
 Object.defineProperty(r,'cf',{value:{country:'GB',region:'England',city:'London'}});return r;
}
assert.equal((await visitorApi(request('/api/visits',{method:'GET'}),env)).status,401);
for (const route of ['/api/visits','/api/analytics']) {
 const ownerRequest=request(route,{method:'GET'});
 ownerRequest.headers.set('oai-authenticated-user-id','owner-id');
 ownerRequest.headers.set('oai-authenticated-user-email',env.OWNER_EMAIL);
 assert.equal((await visitorApi(ownerRequest,env)).status,401,'Every report requires the password-issued token');
}
assert.equal((await visitorApi(request('/collect',{origin:'https://bad.example'}),env)).status,403);
assert.equal((await visitorApi(request('/collect',{ip:''}),env)).status,503);
const collected=await visitorApi(request('/collect'),env);assert.equal(collected.status,200);
const receipt=(await collected.json()).token;
assert.deepEqual(inserts[0].args.slice(2,7),['203.0.113.7','GB','England','London','Chrome / Windows']);
assert.equal((await visitorApi(request('/api/visits',{method:'GET',token:receipt}),env)).status,401);
assert.equal((await visitorApi(request('/name',{token:receipt,body:{name:' Example '}}),env)).status,204);
assert.equal(updates[0].args[0],'Example');assert.equal(updates[0].args[1],inserts[0].args[0]);
assert.equal((await visitorApi(request('/login',{body:{password:'wrong'}}),env)).status,401);
const login=await visitorApi(request('/login',{body:{password:env.VISITOR_PASSWORD}}),env);assert.equal(login.status,200);
const token=(await login.json()).token;
const directLogin=await visitorApi(request('/login',{origin:'https://vranquest-analytics.chrisgroz.chatgpt.site',body:{password:env.VISITOR_PASSWORD}}),env);
assert.equal(directLogin.status,200);
assert.ok(await verifyToken((await directLogin.json()).token,'report',env));
assert.equal((await visitorApi(request('/api/visits',{method:'GET',token}),env)).status,200);
assert.equal((await visitorApi(request('/name',{token,body:{name:'No'}}),env)).status,401);
assert.equal(await verifyToken(token+'X','report',env),null);
const expired=await signToken({scope:'report',id:'expired',exp:1},env);assert.equal(await verifyToken(expired,'report',env),null);
attempts=8;assert.equal((await visitorApi(request('/login',{body:{password:env.VISITOR_PASSWORD}}),env)).status,429);
visits=120;assert.equal((await visitorApi(request('/collect'),env)).status,429);
console.log('PASS: collection, names, password, signed tokens, expiry, role separation, rate limits and origin restrictions');
const originalFetch=globalThis.fetch;
globalThis.fetch=async()=>Response.json({success:true,country_code:'GB',region:'England',city:'London'});
assert.deepEqual(await locate(new Request('https://example.test'),env,'203.0.113.7'),{country:'GB',region:'England',city:'London'});
globalThis.fetch=async()=>{throw new Error('Lookup offline');};
assert.deepEqual(await locate(new Request('https://example.test'),env,'203.0.113.7'),{country:'',region:'',city:''});
globalThis.fetch=originalFetch;
console.log('PASS: geolocation fallback and lookup failure preserve visits');
