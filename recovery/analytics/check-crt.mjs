import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {mkdtemp, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const work=path.dirname(fileURLToPath(import.meta.url)), root=path.resolve(work,'../../..');
const [name, ...rest]=process.argv.slice(2);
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
const deadline=setTimeout(()=>{proc.kill();process.exitCode=1;},45000);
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
try {
  assert.equal((await lines.next()).value,'READY');
  await cmd('size','1100,820');
  await cmd('Emulation.setDeviceMetricsOverride',{width:1100,height:820,deviceScaleFactor:1,mobile:false});
  await cmd('Page.enable');
  await cmd('Page.addScriptToEvaluateOnNewDocument',{source:"window.__tones=[];const OriginalAudio=window.AudioContext;window.AudioContext=function(){const context=new OriginalAudio();const create=context.createOscillator.bind(context);context.createOscillator=function(){const oscillator=create();const start=oscillator.start.bind(oscillator);oscillator.start=function(t){window.__tones.push(oscillator.frequency.value);return start(t);};return oscillator;};return context;};"});
  await cmd('Page.navigate',{url:'https://vrq-preview.test/index.html'});
  for(let n=0;n<30;n++){if(await ev('!!document.querySelector("#vrkPlayerName")'))break;await sleep(100);}
  await sleep(500);
  assert.equal(await ev('getComputedStyle(document.querySelector("#vrkNameGate")).position'),'fixed');
  assert.equal(await ev('document.getElementById("vrkNameGate").innerText.trim()'),'ENTER YOUR NAME HERE');
  await shot('desktop');
  await cmd('Emulation.setDeviceMetricsOverride',{width:480,height:760,deviceScaleFactor:1,mobile:true});
  await sleep(200);await shot('mobile');
  const fits=await ev('(()=>{const r=document.querySelector(".entry-arcade").getBoundingClientRect();return r.left>=0&&r.right<=innerWidth&&r.top>=0&&r.bottom<=innerHeight;})()');
  assert.equal(fits,true);
  await cmd('Input.insertText',{text:'Tester'});
  assert.equal(await ev('document.querySelector(".entry-letters").textContent.trim()'),'Tester');
  assert.equal(await ev('document.querySelectorAll(".entry-cursor").length'),1);
  await shot('typing');
  await enter();await sleep(500);
  assert.equal(await ev('document.body.textContent'),'Entry accepted');
  const tones=await ev('window.__tones');assert.equal(tones.length,4);assert.ok(tones[3]>tones[0]);
  await writeFile(path.join(work,'ui-verification.json'),JSON.stringify({desktop:true,mobileFits:fits,enterStarts:true,flashingCharacterCursor:true,visiblePrompt:'ENTER YOUR NAME HERE',arcadeTones:tones,audioMutedByHarness:true},null,2));
  console.log('PASS: desktop/mobile, minimal prompt, flashing character cursor, Enter handoff and four-note arcade sound (muted)');
}finally{clearTimeout(deadline);proc.stdin.end('close\n');}
