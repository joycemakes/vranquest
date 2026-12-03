import assert from 'node:assert/strict';
import vm from 'node:vm';
import {readFile,writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const work=path.dirname(fileURLToPath(import.meta.url)),root=path.resolve(work,'../../..');
const source=await readFile(path.join(root,'web/engine/player-analytics.js'),'utf8');
const settle=()=>new Promise(resolve=>setImmediate(resolve));
async function fixture(){
 const state={now:0,focused:true,mini:false,statusText:''},events={},intervals=[],requests=[];
 const storage=new Map([['vranak:vrk_done','MAP01,HUDTUT'],['vranak:vrk_diary','a3_450_0_30']]);
 const window={VrkVisitor:{record:Promise.resolve({token:'test-receipt'})},addEventListener(name,fn){(events[name]??=[]).push(fn);}};
 const document={hidden:false,hasFocus:()=>state.focused,querySelector:()=>state.mini?{}:null,getElementById:()=>({textContent:state.statusText}),addEventListener:window.addEventListener};
 const context={window,document,performance:{now:()=>state.now},localStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v)},AbortController,setTimeout:()=>0,clearTimeout:()=>{},setInterval(fn,ms){intervals.push({fn,ms});},fetch:async(url,options)=>{requests.push({url,payload:JSON.parse(options.body),options});return {ok:true};}};
 vm.runInNewContext(source,context);await settle();
 const emit=(name,event={})=>{for(const fn of events[name]||[])fn(event);};
 const engine=(playing,map='MAP01')=>window.VrkMetrics.observe('VRKANALYTICS map='+map+' playing='+playing+' assisted=0');
 const advance=async(seconds,playing=null)=>{for(let i=0;i<seconds;i++){state.now+=1000;if(playing!==null)engine(playing);for(const timer of intervals)if(state.now%timer.ms===0)timer.fn();await settle();}};
 const snapshot=async()=>{emit('pagehide');await settle();return requests.at(-1).payload;};
 return {state,window,document,storage,requests,emit,engine,advance,snapshot};
}
const f=await fixture();
let p=await f.snapshot();assert.equal(p.status,'loading');assert.equal(p.engineSeen,false);assert.equal(p.startupError,'');
for(const text of ['GL_RENDERER: WebKit WebGL','WebAssembly compilation succeeded','Download complete'])f.window.VrkMetrics.observe(text);
assert.equal((await f.snapshot()).startupError,'','Normal boot messages are not failures');
await f.advance(120);assert.equal((await f.snapshot()).playMs,0);
f.engine(1);await f.advance(5,1);p=await f.snapshot();assert.equal(p.playMs,5000);assert.equal(p.status,'playing');assert.equal(p.engineSeen,true);
await f.advance(91,1);p=await f.snapshot();assert.equal(p.status,'paused');const idlePlay=p.playMs;
await f.advance(3,1);assert.equal((await f.snapshot()).playMs,idlePlay);
f.emit('mousemove');await f.advance(3,1);p=await f.snapshot();assert.ok(p.playMs>idlePlay);assert.equal(p.status,'playing');
f.engine(0);await f.advance(2,0);assert.equal((await f.snapshot()).status,'paused');
await f.advance(4);assert.equal((await f.snapshot()).status,'stalled');
f.engine(0,'NONE');assert.equal((await f.snapshot()).status,'title');
f.state.focused=false;f.document.hidden=true;f.emit('blur');assert.equal((await f.snapshot()).status,'background');
f.state.focused=true;f.document.hidden=false;f.emit('focus');f.state.mini=true;assert.equal((await f.snapshot()).status,'playing');
assert.equal(f.storage.get('vranak:vrk_done'),'MAP01,HUDTUT');assert.equal(f.storage.get('vranak:vrk_diary'),'a3_450_0_30');
const cases=[
 ['Out of memory: private/path','Out of memory'],
 ['RuntimeError: memory access out of bounds at token=private','WebAssembly runtime failed'],
 ['WebGL context lost for private/path','WebGL graphics failed'],
 ['Script error, private.pk3:1 player@example.test','Game script error'],
 ['VM execution aborted: secret details','Game engine stopped']
];
for(const [message,expected] of cases){const x=await fixture();x.window.VrkMetrics.observe(message);p=await x.snapshot();assert.equal(p.startupError,expected);assert.ok(p.startupError.length<=160);assert.ok(!JSON.stringify(p).includes('private'));}
const asset=await fixture();asset.emit('error',{target:{tagName:'IMG',src:'private.png'}});assert.equal((await asset.snapshot()).startupError,'');
asset.emit('error',{target:{tagName:'SCRIPT',src:'https://vranquest.com/gzdoom.js?token=private'}});assert.equal((await asset.snapshot()).startupError,'Engine script failed to load');
asset.window.VrkMetrics.observe('FATAL ERROR: next failure');assert.equal((await asset.snapshot()).startupError,'Engine script failed to load','Preserve first cause');
const page=await fixture();page.emit('error',{filename:'https://example.test/extension.js',message:'private details'});assert.equal((await page.snapshot()).startupError,'');
page.emit('error',{filename:'https://vranquest.com/script.js',message:'TypeError: private details'});assert.equal((await page.snapshot()).startupError,'JavaScript startup error');
const promise=await fixture();promise.emit('unhandledrejection',{reason:new Error('Pointer lock needs a user gesture')});assert.equal((await promise.snapshot()).startupError,'');
promise.emit('unhandledrejection',{reason:new Error('Private unknown failure')});assert.equal((await promise.snapshot()).startupError,'Unexpected startup promise rejection');
const caught=await fixture();caught.state.statusText='Error: Failed to fetch https://private.example/token';await caught.advance(1);assert.equal((await caught.snapshot()).startupError,'Game data could not download');
await writeFile(path.join(work,'monitoring-verification.json'),JSON.stringify({loading:true,title:true,playing:true,pausedOrIdle:true,background:true,stalled:true,engineSeen:true,slowStartupIdleClockFixed:true,mouseMovementResumesPlay:true,miniGameIncluded:true,normalStartupNotAnError:true,caughtLauncherFailure:true,resourceFailure:true,boundedFixedErrorCategories:true,firstFailurePreserved:true,progressStorageUnchanged:true},null,2));
console.log('PASS: activity states, slow startup, mouse input and sanitised startup failures; progress unchanged');
