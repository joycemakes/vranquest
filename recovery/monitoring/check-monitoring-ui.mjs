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
const p={id:'player-one',name:'Vran test',first_seen:1800000000,last_seen:1800000600,sessions:3,elapsed_ms:600000,focused_ms:480000,play_ms:300000,levels:2,score:1200,assisted:0,country:'GB',ip:'203.0.113.7'};
const other={...p,id:'player-two',name:'<img src=x onerror=alert(1)>',sessions:1,levels:1,score:200,assisted:1};
const v={id:'visit-one',player_id:p.id,name:p.name,visited_at:p.first_seen,last_seen:p.last_seen,elapsed_ms:600000,focused_ms:480000,play_ms:300000,status:'playing',engine_seen:1,startup_error:'',current_map:'MAP02',ip:p.ip,country:'GB',city:'London',region:'England',browser:'Firefox / Windows'};
const fixture={generatedAt:p.last_seen,summary:{players:2,returning_players:1,sessions:4,elapsed_ms:1200000,focused_ms:960000,play_ms:600000},players:[p,other],visits:[v,{...v,id:'visit-two',player_id:other.id,name:other.name,status:'unknown',play_ms:0}],levels:[{player_id:p.id,map:'MAP01',score:500},{player_id:p.id,map:'MAP02',score:700}],totalLevels:11};
try{
 assert.equal((await lines.next()).value,'READY');await cmd('Page.enable');
 await cmd('Page.addScriptToEvaluateOnNewDocument',{source:`window.__intervals=[];const nativeInterval=window.setInterval;window.setInterval=(fn,ms)=>{window.__intervals.push({fn,ms});return nativeInterval(fn,ms)};window.__fixture=${JSON.stringify(fixture)};window.__delayReport=false;const realFetch=window.fetch;window.fetch=async function(url,options={}){if(!String(url).includes('vranquest-analytics'))return realFetch.apply(this,arguments);if(window.__failReport)throw new Error('Network unavailable');if(String(url).endsWith('/login'))return Response.json({token:'fixture-token'});if(window.__delayReport)await new Promise(r=>setTimeout(r,800));return Response.json(window.__fixture);};`});
 await cmd('Page.navigate',{url:'https://vrq-preview.test/visitors/index.html'});
 for(let i=0;i<40;i++){if(await ev('document.readyState==="complete"&&!!document.getElementById("password")'))break;await sleep(100);}
 assert.equal(await ev('document.getElementById("report").hidden'),true);
 await ev('document.getElementById("password").value="fixture";document.getElementById("login").requestSubmit()');
 for(let i=0;i<30;i++){if(await ev('!document.getElementById("report").hidden'))break;await sleep(100);}
 assert.equal(await ev('document.querySelectorAll("#summary .summary-card").length'),7);
 assert.equal(await ev('document.querySelectorAll("#leaderboard-rows tr").length'),2);
 assert.match(await ev('document.getElementById("leaderboard-rows").textContent'),/No gameplay recorded|Unknown/);
 assert.equal(await ev('document.querySelector("#summary .metric").textContent'), '1');
 assert.equal(await ev('document.querySelectorAll("#report img").length'),0);
 assert.match(await ev('document.getElementById("leaderboard-rows").textContent'),/80%/);await shot('desktop');
 await ev('document.querySelector("#leaderboard-rows .player-link").click()');
 assert.equal(await ev('!document.getElementById("player-detail").hidden'),true);
 assert.equal(await ev('document.querySelectorAll("#detail-levels .complete").length'),2);
 await ev('document.getElementById("close-detail").click();document.getElementById("tab-players").click();document.getElementById("search").value="player-one";document.getElementById("search").dispatchEvent(new Event("input"))');
 assert.equal(await ev('document.querySelectorAll("#player-rows tr").length'),1);
 await ev('document.getElementById("search").value="";document.getElementById("search").dispatchEvent(new Event("input"));document.getElementById("tab-visits").click()');
 assert.equal(await ev('document.querySelectorAll("#visit-rows tr").length'),2);
 await cmd('Emulation.setDeviceMetricsOverride',{width:480,height:800,deviceScaleFactor:1,mobile:true});
 await ev('document.getElementById("tab-leaderboard").click();window.scrollTo(0,0)');await sleep(150);await shot('mobile');
 assert.equal(await ev('document.documentElement.scrollWidth<=innerWidth'),true);
 await ev('window.__failReport=true;const realNow=Date.now;Date.now=()=>realNow()+120000;window.__intervals.find(t=>t.ms===30000).fn()');await sleep(100);
 assert.equal(await ev('document.querySelector("#summary .metric").textContent'),'0');
 assert.match(await ev('document.getElementById("leaderboard-rows").textContent'),/Disconnected/);
 await ev('window.__failReport=false');
 await ev('window.__delayReport=true;document.getElementById("refresh").click();document.getElementById("logout").click()');await sleep(1100);
 assert.equal(await ev('document.getElementById("report").hidden&&!sessionStorage.getItem("vrq:visitorAccess")&&document.getElementById("leaderboard-rows").children.length===0'),true);
 await writeFile(path.join(work,'players-ui-verification.json'),JSON.stringify({login:true,summaryCards:7,tabs:true,search:true,playerDetails:true,completionTiles:2,textInjectionSafe:true,activePercent:true,mobileFits:true,logoutClearsData:true,staleResponseCannotReopenReport:true},null,2));
 console.log('PASS: dashboard login, tabs, search, player records, responsive layout and logout race protection');
}finally{clearTimeout(deadline);proc.stdin.end('close\n');}
