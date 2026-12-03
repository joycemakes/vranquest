import assert from 'node:assert/strict';
import vm from 'node:vm';
import {readFile,writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const work=path.dirname(fileURLToPath(import.meta.url)),root=path.resolve(work,'../../..');
const source=await readFile(path.join(root,'web/engine/script.js'),'utf8');
const start=source.indexOf('    async loadFile(url, dest) {');
const end=source.indexOf('    formatNumberWithCommas(number)',start);
const method=source.slice(start,end).trim();
function fixture({status=200,chunks=[],length=null,body=true,readFailure=false}={}){
 const writes=[],calls={reads:0,finished:0,reset:0};let index=0;
 const response={ok:status>=200&&status<300,status,headers:{get:()=>length===null?null:String(length)},
  body:body?{getReader:()=>({read:async()=>{calls.reads++;if(readFailure)throw new Error('Stream failed');return index<chunks.length?{done:false,value:chunks[index++]}:{done:true};}})}:null};
 const loader=vm.runInNewContext('({'+method+'})',{fetch:async()=>response,performance:{},console:{log(){}},Uint8Array,Math,Error});
 Object.assign(loader,{resetProgress(){calls.reset++;},updateProgress(){},finishProgress(){calls.finished++;},writeFileOwn(dest,bytes){writes.push({dest,bytes:Buffer.from(bytes)});}});
 return {loader,writes,calls};
}
async function rejects(options,expected,dest='/test.pk3'){
 const f=fixture(options);await assert.rejects(()=>f.loader.loadFile('wad/test.pk3',dest),expected);assert.equal(f.writes.length,0);assert.equal(f.calls.finished,0);return f;
}
const html=Buffer.from('<!doctype html><title>Not found</title>');
const badHttp=await rejects({status:404,chunks:[html]},/HTTP 404/);assert.equal(badHttp.calls.reads,0);
await rejects({status:503,chunks:[html]},/HTTP 503/);
await rejects({body:false},/unreadable/);
await rejects({chunks:[]},/empty file/);
await rejects({chunks:[html]},/invalid PK3/);
await rejects({chunks:[html]},/invalid WAD/,'/base.wad');
await rejects({chunks:[Buffer.from('PK\x03\x04')]},/invalid PK3/);
await rejects({chunks:[Buffer.from('IWAD')]},/invalid WAD/,'/base.wad');
await rejects({readFailure:true},/Stream failed/);
const emptyZip=Buffer.alloc(22);emptyZip.set([0x50,0x4b,5,6]);
let f=fixture({chunks:[emptyZip],length:22});assert.equal(await f.loader.loadFile('empty.pk3','/empty.pk3'),22);assert.deepEqual(f.writes[0].bytes,emptyZip);
const zip=Buffer.alloc(96,0x61);zip.set([0x50,0x4b,3,4]);
f=fixture({chunks:[zip.subarray(0,1),zip.subarray(1,21),zip.subarray(21)],length:7});
assert.equal(await f.loader.loadFile('game.pk3','/game.pk3'),zip.length);assert.deepEqual(f.writes[0].bytes,zip);assert.equal(f.calls.finished,1);
f=fixture({chunks:[zip],length:200});assert.equal(await f.loader.loadFile('game.pk3','/game.pk3'),zip.length);assert.deepEqual(f.writes[0].bytes,zip);
for(const magic of ['IWAD','PWAD']){
 const wad=Buffer.alloc(12);wad.write(magic);f=fixture({chunks:[wad.subarray(0,3),wad.subarray(3)]});
 assert.equal(await f.loader.loadFile('base.wad','/base.wad'),12);assert.deepEqual(f.writes[0].bytes,wad);
}
const abortLine="    onAbort: () => { try { window.VrkMetrics?.observe('FATAL ERROR: engine aborted'); } catch (_) {} },\n";
const original=(await readFile(path.join(root,'site_publish/script.js'),'utf8')).replace(/\r\n/g,'\n');
const current=source.replace(/\r\n/g,'\n');
const replaceLoader=text=>text.replace(/    async loadFile\(url, dest\) \{[\s\S]*?(?=    formatNumberWithCommas\(number\))/,'');
assert.equal(replaceLoader(current).replace(abortLine,''),replaceLoader(original),'All code outside the loader and abort observer stays unchanged, including saves');
const moduleBlock=current.slice(current.indexOf("window['Module'] = {"),current.indexOf('// load the emscripten-generated glue last'));
const observed=[],printed=[],context={window:{VrkMetrics:{observe:text=>observed.push(text)}},document:{getElementById:()=>({})},myApp:{print:text=>printed.push(text)}};
vm.runInNewContext(moduleBlock,context);context.window.Module.onAbort('private exception');assert.deepEqual(observed,['FATAL ERROR: engine aborted']);
context.window.Module.printErr('engine message');assert.deepEqual(printed,['engine message']);
context.window.VrkMetrics.observe=()=>{throw new Error('Offline analytics');};assert.doesNotThrow(()=>context.window.Module.onAbort());
await writeFile(path.join(work,'loader-verification.json'),JSON.stringify({httpErrorsRejected:true,missingBodyRejected:true,emptyResponseRejected:true,htmlAsArchiveRejected:true,truncatedHeadersRejected:true,streamFailureRejected:true,emptyZipAccepted:true,compressedLengthGrowthPreserved:true,bufferTrimPreserved:true,iwadAndPwadAccepted:true,abortDiagnosticsBounded:true,stderrBridgePreserved:true,saveCodeUnchanged:true},null,2));
console.log('PASS: download failures rejected before MEMFS writes; archive headers, stream growth and save code verified');
