import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {mkdtemp,writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const work=path.dirname(fileURLToPath(import.meta.url)),root=path.resolve(work,'../../..');
const profile=await mkdtemp(path.join(work,'test-profile-'));
const proc=spawn(path.join(root,'minigames/.qa/Preview.exe'),[path.join(root,'web/engine'),profile],{stdio:['pipe','pipe','pipe'],windowsHide:true});
const lines=createInterface({input:proc.stdout})[Symbol.asyncIterator]();
proc.stderr.on('data',d=>process.stderr.write(d));
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
async function cmd(method,arg={}){proc.stdin.write(method+'\t'+Buffer.from(typeof arg==='string'?arg:JSON.stringify(arg)).toString('base64')+'\n');const {value}=await lines.next();if(!value)throw Error('Closed during '+method);const [ok,data]=value.split('\t'),txt=Buffer.from(data,'base64').toString();if(ok!=='OK')throw Error(txt);return JSON.parse(txt)}
async function ev(expression){const r=await cmd('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.exception?.description||r.exceptionDetails.text);return r.result.value}
async function shot(name){const r=await cmd('Page.captureScreenshot',{format:'jpeg',quality:90});await writeFile(path.join(work,'runtime-'+name+'.jpg'),Buffer.from(r.data,'base64'))}
async function key(code){const mapping={KeyA:['a',65],KeyD:['d',68],KeyP:['p',80],Space:[' ',32],KeyS:['s',83]};const [key,vk]=mapping[code];const data={key,code,windowsVirtualKeyCode:vk,nativeVirtualKeyCode:vk};await cmd('Input.dispatchKeyEvent',{type:'rawKeyDown',...data});await sleep(35);await cmd('Input.dispatchKeyEvent',{type:'keyUp',...data})}
async function clickElement(id){const p=await ev(`(()=>{const r=document.getElementById(${JSON.stringify(id)}).getBoundingClientRect();return{x:r.x+r.width/2,y:r.y+r.height/2}})()`);await cmd('Input.dispatchMouseEvent',{type:'mousePressed',x:p.x,y:p.y,button:'left',buttons:1,clickCount:1});await sleep(40);await cmd('Input.dispatchMouseEvent',{type:'mouseReleased',x:p.x,y:p.y,button:'left',buttons:0,clickCount:1})}
async function state(){const s=await ev('window.vrqChaseSnapshot?.()||null');const errors=await ev('(window.__errors||[])');assert.equal(errors.length,0,errors.join('\n'));return s}
async function ready(skill=3){await cmd('Page.navigate',{url:'https://vrq-preview.test/arcade/chase.html?skill='+skill+'&silent=1'});const end=Date.now()+15000;while(Date.now()<end){if(await ev('typeof window.vrqChaseSnapshot==="function" && document.images.length>=0')){await sleep(500);return}await sleep(100)}throw Error('Chase did not initialise')}

const report={};const deadline=setTimeout(()=>proc.kill(),65000);
try{
 assert.equal((await lines.next()).value,'READY');await cmd('size','1280,800');await cmd('Page.enable');
 await cmd('Page.addScriptToEvaluateOnNewDocument',{source:"window.__errors=[];window.__log=[];addEventListener('error',e=>window.__errors.push(e.message));const old=console.log;console.log=(...a)=>{window.__log.push(a.join(' '));old(...a)}"});
 await ready();await sleep(500);await shot('start');await clickElement('primary');await sleep(300);
 assert.equal((await state()).phase,'running');await key('KeyD');await key('Space');await sleep(150);const moved=await state();assert.equal(moved.lane,1);assert.equal(moved.action,'jump');
 await sleep(900);await key('KeyS');await sleep(100);assert.equal((await state()).action,'slide');await shot('actual-slide');
 await key('KeyP');const paused=await state();await sleep(200);assert.equal((await state()).distance,paused.distance);await shot('pause');await key('KeyP');
 await sleep(1200);assert.deepEqual((await state()).missingArt,[]);report.shortInput={lane:true,jump:true,slide:true,pause:true};
 // Three renderer fixtures inspect every environment without replaying the whole course.
 await ev('window.requestAnimationFrame=()=>0');await sleep(150);
 await ev('(async()=>{window.__art=await import("./chase-art.js");window.__model=await import("./chase-model.mjs");await __art.chaseArt.ready;window.__fixture=__model.makeRun({});__fixture.phase="running";document.getElementById("warning").hidden=true;document.getElementById("hint").textContent="A/D change lanes | Space jumps | S slides | P pauses"})()');
 report.visualFixtures=[];
 for(const [distance,name,title] of [[65,'lobby','CENTRAL LOBBY'],[780,'gallery','GLASS GALLERY'],[1540,'private-wing','THE PRIVATE WING']]){
  await ev(`(()=>{__fixture.d=${distance};__fixture.gap=24;__fixture.elapsed=30;document.getElementById('sector').textContent=${JSON.stringify(title)};document.getElementById('remaining').textContent='${1800-distance} m to the office';__art.paint(document.getElementById('chase').getContext('2d'),__fixture,{time:30});})()`);
  await shot(name);report.visualFixtures.push(name);
  if(distance===780)report.renderMilliseconds=await ev("(()=>{const c=document.getElementById('chase').getContext('2d'),t=performance.now();for(let i=0;i<20;i++)__art.paint(c,__fixture,{time:30+i/60});return(performance.now()-t)/20})()");
 }
 await cmd('size','480,720');await sleep(250);
 await ev("__art.paint(document.getElementById('chase').getContext('2d'),__fixture,{time:30,reducedMotion:true})");await shot('compact');
 report.compact=await ev("(()=>{const p=document.getElementById('viewport').getBoundingClientRect();const b=document.getElementById('buttons').getBoundingClientRect();return{viewport:[p.width,p.height],buttonsFit:b.x>=0&&b.right<=innerWidth,scrollWidth:document.documentElement.scrollWidth,width:innerWidth}})()");
 assert.ok(report.compact.buttonsFit);assert.equal(report.compact.scrollWidth,report.compact.width);report.errors=await ev('window.__errors');assert.deepEqual(report.errors,[]);report.missingArt=(await state()).missingArt;
 console.log(JSON.stringify(report));
}finally{clearTimeout(deadline);await writeFile(path.join(work,'visual-report.json'),JSON.stringify(report,null,2)+'\n');proc.stdin.end('close\n')}
