import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {mkdtemp, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const work=path.dirname(fileURLToPath(import.meta.url)), root=path.resolve(work,'../..');
const [name, ...rest]=process.argv.slice(2);
const testStarted=Date.now();
const profile=await mkdtemp(path.join(work,'test-profile-'));
const proc=spawn(path.join(root,'minigames/.qa/Preview.exe'),[path.join(root,process.env.VRQ_QA_ROOT||'web/engine'),profile],{stdio:['pipe','pipe','pipe'],windowsHide:true});
proc.stderr.on('data',d=>process.stderr.write(d));
const lines=createInterface({input:proc.stdout})[Symbol.asyncIterator]();
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
async function cmd(method,arg={}) {
    proc.stdin.write(method+'\t'+Buffer.from(typeof arg==='string'?arg:JSON.stringify(arg)).toString('base64')+'\n');
    const {value}=await lines.next(); if(!value)throw Error('Closed during '+method);
    const [ok,data]=value.split('\t'), txt=Buffer.from(data,'base64').toString();
    if(ok!=='OK')throw Error(txt); return JSON.parse(txt);
}
async function ev(expression){const r=await cmd('Runtime.evaluate',{expression,returnByValue:true});if(r.exceptionDetails)throw Error(r.exceptionDetails.exception?.description||r.exceptionDetails.text);return r.result.value;}
async function shot(label){const r=await cmd('Page.captureScreenshot',{format:'jpeg',quality:80});await writeFile(path.join(work,name+'-'+label+'.jpg'),Buffer.from(r.data,'base64'));}
async function click(x,y,hold){for(const type of ['mouseMoved','mousePressed','mouseReleased']){await cmd('Input.dispatchMouseEvent',{type,x,y,button:type==='mouseMoved'?'none':'left',buttons:type==='mousePressed'?1:0,clickCount:1});if(type==='mousePressed')await sleep(hold);}}
async function key(key,code,vk){const params={key,code,windowsVirtualKeyCode:vk,nativeVirtualKeyCode:vk};await cmd('Input.dispatchKeyEvent',{type:'rawKeyDown',...params});await sleep(90);await cmd('Input.dispatchKeyEvent',{type:'keyUp',...params});}
const deadline=setTimeout(()=>{proc.kill();process.exitCode=1;},240000);
const allLogs=()=>ev("(window.__log||[]).join('\\n')");
async function ready(){
  for(let n=0;n<185;n++){
    const logs=await allLogs();
    if(/Script error,|FATAL ERROR|VM execution aborted|Execution could not continue/i.test(logs)) throw Error(logs.slice(-1700));
    if(await ev('(window.Browser?.mainLoop?.currentFrameNumber||0)>100'))return;
    await sleep(400);
  }
  throw Error('engine did not start');
}
async function typePhrase(s){
  for(const ch of s){let vk=ch==="'"?222:ch==="."?190:ch===" "?32:ch.toUpperCase().charCodeAt(0);
    let code=vk===222?'Quote':vk===190?'Period':vk===32?'Space':'Key'+ch.toUpperCase();
    const data={key:ch,code,windowsVirtualKeyCode:vk,nativeVirtualKeyCode:vk,text:ch,unmodifiedText:ch};
    await cmd('Input.dispatchKeyEvent',{type:'keyDown',...data});
    await cmd('Input.dispatchKeyEvent',{type:'keyUp',...data});
  }
}
async function enter(){await key('Enter','Enter',13);await sleep(300)}
async function esc(){await key('Escape','Escape',27);await sleep(500)}
async function up(){await key('ArrowUp','ArrowUp',38);await sleep(140)}
async function down(){await key('ArrowDown','ArrowDown',40);await sleep(140)}
async function checkPhrase(phrase,expected){const seen=(await allLogs()).split(expected).length;await typePhrase(phrase);await enter();const logs=await allLogs();assert.ok(logs.split(expected).length>seen,'missing '+expected+'; '+logs.split('VRKCHEATS ').at(-1).slice(-160));}
try{
  assert.equal((await lines.next()).value,'READY');
  await cmd('size','1152,720');await cmd('Emulation.setDeviceMetricsOverride',{width:1152,height:720,deviceScaleFactor:1,mobile:false});await cmd('Page.enable');
  await cmd('Page.addScriptToEvaluateOnNewDocument',{source:"window.__log=[];for(const level of ['log','warn','error']){const orig=console[level];console[level]=function(...a){window.__log.push(a.join(' '));return orig.apply(this,a);}}"});
  const url=process.env.VRQ_QA_URL || 'https://vrq-preview.test/index.html';
  const local=url.includes('vrq-preview.test')&&!process.env.VRQ_QA_DEFAULT;
  await cmd('Page.navigate',{url:url+'?silent=1&hires=0'+(local?'&build=vranak_routesfinal':'')});await ready();
  await esc();await shot('main');await down();await enter();await shot('initial-chapters');
  assert.ok(!(await ev("localStorage.getItem('vranak:vrk_reached')||''")).includes('MAP08'));
  await esc();await up();await up();await enter();await shot('entry');
  await checkPhrase('wrong','Unknown phrase. Try again.');
  assert.ok(!(await ev("localStorage.getItem('vranak:vrk_reached')||''")).includes('MAP08'));
  await typePhrase('X');await key('Backspace','Backspace',8);
  await checkPhrase('VRANGOD','God mode on.');
  await checkPhrase('vrangod','God mode off.');
  await checkPhrase('VRANWORLD','Every level is open in Chapters.');
  await shot('unlocked');await esc();await down();await down();await enter();await shot('chapters');
  for(let n=0;n<15 && !(await ev("localStorage.getItem('vranak:vrk_reached')||''")).includes('MAP08');n++)await sleep(200);
  const progress=await ev("({reached:localStorage.getItem('vranak:vrk_reached'),done:localStorage.getItem('vranak:vrk_done')})");
  assert.equal(progress.reached.split(',').filter(Boolean).length,12);
  assert.ok(!progress.done);console.log('Typed codes, backspace, invalid input and 12 unlocked maps verified.');
  await cmd('Page.navigate',{url:url+'?silent=1&hires=0'+(local?'&build=vranak_routesfinal':'')});await ready();
  assert.ok((await allLogs()).includes('MAP11,MAP12,'),'progress did not reach engine after reload');
  await esc();await down();await enter();await shot('reloaded-chapters');
  // MAP01 is the first chapter. Move once to MAP02 using the actual menu.
  await down();await shot('map02-selected');await enter();
  let arrived=false,arsenalReady=false;
  const arrivalDeadline=Date.now()+75000;
  while(Date.now()<arrivalDeadline){
    const logs=await allLogs();
    assert.ok(!/Script error,|FATAL ERROR|VM execution aborted|Execution could not continue/i.test(logs),logs.slice(-1500));
    arrived ||= logs.includes('MAP02 - ');
    if(logs.includes('VRKCONTROL arsenal-ready MAP02')){arsenalReady=true;break;}
    const dismiss=await ev(`(()=>{const e=document.getElementById('dismissFullscreenHint');if(!e||e.closest('[hidden]'))return null;const r=e.getBoundingClientRect();return r.width&&r.height?{x:r.x+r.width/2,y:r.y+r.height/2}:null})()`);
    if(dismiss)await click(dismiss.x,dismiss.y,70);
    if(arrived)await key('e','KeyE',69);
    await sleep(650);
  }
  assert.ok(arrived,'Actual Chapters navigation did not enter MAP02');
  assert.ok(arsenalReady,'MAP02 did not emit Arsenal readiness within75seconds');
  let cardShown=false;
  const cardDeadline=Date.now()+16000;
  while(Date.now()<cardDeadline){
    cardShown=await ev(`(()=>{const p=document.getElementById('controlPrompt'),i=document.getElementById('controlPromptImage');return !!p&&!p.hidden&&!!i&&i.src.includes('/arsenal.png')})()`);
    if(cardShown)break;
    await sleep(250);
  }
  await shot('map02-arsenal-card');assert.ok(cardShown,'MAP02 Arsenal card was not visibly displayed');
  await key('i','KeyI',73);await sleep(1000);await shot('map02-arsenal-open');
  await esc();await key('p','KeyP',80);await sleep(700);await shot('p-pause-menu');
  await sleep(Math.max(0,125000-(Date.now()-testStarted)));
  assert.ok(!/Script error,|FATAL ERROR|VM execution aborted/.test(await allLogs()));
  console.log('Public smoke passed: typed cheats,12 saved chapter unlocks,reload,natural MAP02 arrival,visible Arsenal card,actual I and P.');
} catch(e){await shot('failure').catch(()=>{});throw e}
finally {await writeFile(path.join(work,name+'-engine.log'),await allLogs().catch(()=>''));clearTimeout(deadline);proc.stdin.end('close\n');}
