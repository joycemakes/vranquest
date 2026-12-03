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
const deadline=setTimeout(()=>{proc.kill();process.exitCode=1;},185000);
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
 await cmd('size','1280,720');await cmd('Emulation.setDeviceMetricsOverride',{width:1280,height:720,deviceScaleFactor:1,mobile:false});await cmd('Page.enable');
 await cmd('Page.addScriptToEvaluateOnNewDocument',{source:"window.__log=[];for(const level of ['log','warn','error']){const orig=console[level];console[level]=function(...a){window.__log.push(a.join(' '));return orig.apply(this,a);}}"});
 await cmd('Page.navigate',{url:'https://vrq-preview.test/index.html?silent=1&hires=0&build=vranak_difficulty'});
 for(let n=0;n<40;n++){if(await ev('!!document.getElementById("vrkPlayerName")'))break;await sleep(100);}
 const autocomplete=await ev('({field:document.getElementById("vrkPlayerName").autocomplete,form:document.querySelector(".entry-arcade").autocomplete,hasName:document.getElementById("vrkPlayerName").hasAttribute("name")})');
 assert.deepEqual(autocomplete,{field:'off',form:'off',hasName:false});
 await ev('document.getElementById("vrkPlayerName").value="Difficulty check";document.querySelector(".entry-arcade").requestSubmit()');
 await ready();await sleep(300);await esc();await typePhrase('b');await enter();await sleep(400);await shot('normal');
 await cmd('Input.dispatchMouseEvent',{type:'mouseMoved',x:1116,y:330,button:'none'});
 await sleep(100);await shot('hover-grin');
 await sleep(1950);await shot('hover-glance');
 await typePhrase('a');await sleep(180);await shot('a-left');
 await typePhrase('d');await sleep(180);await shot('d-right');
 const confirmations=[];
 for(const confirm of ['e',' ','Enter']){
   const before=(await allLogs()).split('VRKDIFFICULTY choose 5').length;
   if(confirm==='Enter')await enter();else await typePhrase(confirm);
   await sleep(300);
   assert.equal((await allLogs()).split('VRKDIFFICULTY choose 5').length,before+1,'activate hardest once with '+confirm);
   await shot(confirm===' '?'space-confirmation':confirm.toLowerCase()+'-confirmation');
   confirmations.push(confirm);await esc();
 }
 await typePhrase('d');await sleep(180);await shot('d-wrap-first');
 await typePhrase('a');await sleep(180);await shot('a-wrap-last');
 await cmd('Emulation.setDeviceMetricsOverride',{width:800,height:600,deviceScaleFactor:1,mobile:false});await sleep(300);await shot('four-three');
 assert.doesNotMatch(await allLogs(),/Script error,|FATAL ERROR|VM execution aborted|Execution could not continue/i);
 await writeFile(path.join(work,'animation-report.json'),JSON.stringify({compiled:true,confirmations,hoverAnimationCaptured:true,adNavigationCaptured:true,wraparoundCaptured:true,fourThreeLayoutCaptured:true},null,2));
 console.log('PASS: hover animation, A/D navigation and Enter, Space, E confirmation');

} catch(e){await shot('failure').catch(()=>{});throw e}
finally{await writeFile(path.join(work,name+'-engine.log'),await allLogs().catch(()=>''));clearTimeout(deadline);proc.stdin.end('close\n');}
