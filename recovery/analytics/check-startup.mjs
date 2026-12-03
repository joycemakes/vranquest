import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {createServer} from 'node:http';
import {mkdtemp, readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const work=path.dirname(fileURLToPath(import.meta.url)),root=path.resolve(work,'../../..'),web=path.join(root,'web/engine');
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
let styleRequested=false,styleDelivered=false;
const server=createServer(async(req,res)=>{
  const name=new URL(req.url,'http://localhost').pathname.slice(1)||'index.html';
  const filename=path.resolve(web,name);
  if(!filename.startsWith(web+path.sep)){res.writeHead(403).end();return;}
  // Exercise the real entry page without downloading or starting the game engine.
  if(['campaign.js','settings.js','script.js','secret-vision.js','arcade/bridge.js'].includes(name)){
    res.writeHead(200,{'Content-Type':'application/javascript'}).end('');return;
  }
  try{
    const data=await readFile(filename);
    if(name==='visitor-entry.css'){styleRequested=true;await sleep(2200);styleDelivered=true;}
    const mime={'.html':'text/html','.css':'text/css','.js':'application/javascript','.png':'image/png','.ttf':'font/ttf'}[path.extname(name)]||'application/octet-stream';
    res.writeHead(200,{'Content-Type':mime,'Cache-Control':'no-store'}).end(data);
  }catch{res.writeHead(404).end();}
});
await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
const profile=await mkdtemp(path.join(work,'test-profile-'));
const proc=spawn(path.join(root,'minigames/.qa/Preview.exe'),[web,profile],{stdio:['pipe','pipe','pipe'],windowsHide:true});
const lines=createInterface({input:proc.stdout})[Symbol.asyncIterator]();
proc.stderr.on('data',d=>process.stderr.write(d));
async function cmd(method,args={}){
  proc.stdin.write(method+'\t'+Buffer.from(JSON.stringify(args)).toString('base64')+'\n');
  const {value}=await lines.next();assert.ok(value,'Preview closed');
  const [status,encoded]=value.split('\t'),text=Buffer.from(encoded,'base64').toString();
  assert.equal(status,'OK',text);return JSON.parse(text);
}
async function ev(expression){const r=await cmd('Runtime.evaluate',{expression,returnByValue:true});assert.ok(!r.exceptionDetails,JSON.stringify(r.exceptionDetails));return r.result.value;}
const deadline=setTimeout(()=>{proc.kill();server.closeAllConnections();server.close();},30000);
try{
  assert.equal((await lines.next()).value,'READY');
  await cmd('Page.enable');await cmd('Network.enable');await cmd('Network.setCacheDisabled',{cacheDisabled:true});
  await cmd('Page.addScriptToEvaluateOnNewDocument',{source:`
    window.__entryFrames=0;window.__rawFrames=0;
    function inspect(){
      const input=document.getElementById('vrkPlayerName'),gate=document.getElementById('vrkNameGate');
      if(input&&gate){window.__entryFrames++;if(getComputedStyle(gate).position!=='fixed'||Number(getComputedStyle(input).opacity)>.02)window.__rawFrames++;}
      requestAnimationFrame(inspect);
    }
    requestAnimationFrame(inspect);
  `});
  await cmd('Page.navigate',{url:`http://127.0.0.1:${server.address().port}/index.html?silent=1`});
  for(let i=0;i<30&&!styleRequested;i++)await sleep(50);
  assert.equal(styleRequested,true);assert.equal(styleDelivered,false);
  assert.equal(await ev('!!document.getElementById("vrkPlayerName")'),false,'No raw input while CSS is delayed');
  for(let i=0;i<60;i++){if(await ev('!!document.getElementById("vrkPlayerName")'))break;await sleep(100);}
  await sleep(250);
  const result=await ev('({frames:window.__entryFrames,rawFrames:window.__rawFrames,position:getComputedStyle(document.getElementById("vrkNameGate")).position,opacity:getComputedStyle(document.getElementById("vrkPlayerName")).opacity,styles:document.querySelectorAll("link[href*=visitor-entry]").length})');
  assert.ok(result.frames>0);assert.equal(result.rawFrames,0);assert.equal(result.position,'fixed');assert.equal(result.styles,1);
  const shot=await cmd('Page.captureScreenshot',{format:'jpeg',quality:80});
  await writeFile(path.join(work,'startup-styled.jpg'),Buffer.from(shot.data,'base64'));
  await ev('window.__entryAccepted=false;window.VrkVisitor.ready.then(()=>window.__entryAccepted=true)');
  await cmd('Input.insertText',{text:'Startup check'});
  await cmd('Input.dispatchKeyEvent',{type:'keyDown',key:'Enter',code:'Enter',windowsVirtualKeyCode:13});
  await cmd('Input.dispatchKeyEvent',{type:'keyUp',key:'Enter',code:'Enter',windowsVirtualKeyCode:13});
  await sleep(700);assert.equal(await ev('window.__entryAccepted'),true);
  await writeFile(path.join(work,'startup-verification.json'),JSON.stringify({...result,stylesheetDelayMs:2200,coldCache:true,enterHandoff:true},null,2));
  console.log('PASS: delayed cold stylesheet shows no raw textbox; styled entry and Enter handoff work');
}finally{clearTimeout(deadline);proc.stdin.end('close\n');server.closeAllConnections();server.close();}
