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
const deadline=setTimeout(()=>{proc.kill();process.exitCode=1;},90000);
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
process.stdin.setRawMode(true);process.stdout.write('Ready for hidden password input.\n');let input='';
const password=await new Promise(resolve=>process.stdin.on('data',chunk=>{input+=chunk.toString();if(/[\r\n]/.test(input))resolve(input.trim());}));
process.stdin.setRawMode(false);process.stdin.pause();
try {
 assert.equal((await lines.next()).value,'READY');
 await cmd('Page.enable');await cmd('Page.navigate',{url:'https://vranquest.com/visitors/'});
 for(let n=0;n<80;n++){if(await ev('document.readyState==="complete"&&!!document.getElementById("password")'))break;await sleep(200);}
 assert.equal(await ev('!!document.getElementById("password")'),true);
 assert.equal(await ev('document.getElementById("report").hidden'),true);
 await sleep(500);
 await shot('login');
 await ev('document.getElementById("password").value='+JSON.stringify(password));
 const button=await ev('(()=>{const r=document.querySelector("#login button").getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2};})()');
 await click(button.x,button.y,20);
 for(let n=0;n<100;n++){if(await ev('!document.getElementById("report").hidden'))break;await sleep(200);}
 const result=await ev('({shown:!document.getElementById("report").hidden,count:document.querySelectorAll("#rows tr").length,status:document.getElementById("status").textContent})');
 console.log(JSON.stringify(result));
 assert.equal(result.shown,true,result.status);assert.ok(result.count>0);
 await ev('document.getElementById("logout").click()');
 assert.equal(await ev('document.getElementById("report").hidden&&document.getElementById("rows").children.length===0&&!sessionStorage.getItem("vrq:visitorAccess")'),true);
 await writeFile(path.join(work,'report-ui-verification.json'),JSON.stringify({url:'https://vranquest.com/visitors/',passwordForm:true,liveLogin:true,recordsShown:result.count,logoutClearsAccess:true},null,2));
 console.log('PASS: live password page, browser login, populated report and logout');
}finally{clearTimeout(deadline);proc.stdin.end('close\n');}
