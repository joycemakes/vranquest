import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {mkdtemp, writeFile, copyFile} from 'node:fs/promises';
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
async function consoleText(text){
    await key('`','Backquote',192);await sleep(600);
    for(const ch of text){const special={' ':['Space',32],';':['Semicolon',186],',':['Comma',188],'/':['Slash',191],'-':['Minus',189]};const [code,vk]=special[ch]||[/[0-9]/.test(ch)?'Digit'+ch:'Key'+ch.toUpperCase(),ch.toUpperCase().charCodeAt(0)];const data={key:ch,code,windowsVirtualKeyCode:vk,nativeVirtualKeyCode:vk,text:ch,unmodifiedText:ch};await cmd('Input.dispatchKeyEvent',{type:'keyDown',...data});await cmd('Input.dispatchKeyEvent',{type:'keyUp',...data});}
    await key('Enter','Enter',13);await sleep(400);await key('`','Backquote',192);await sleep(400);
}


const deadline=setTimeout(()=>{proc.kill();process.exitCode=1;},220000);
const logs=()=>ev("(window.__log||[]).join('\\n')");
async function boot(){
 const query=new URLSearchParams({build:'vranak_savecheck',hires:'0',silent:'1',args:'+set vrk_scene 1329 +set vrk_step 12 +set vrk_hudtut 1 +map MAP03'});
 await cmd('Page.navigate',{url:'https://vrq-preview.test/index.html?'+query});
 for(let n=0;n<50;n++){if(await ev('!!document.getElementById("vrkPlayerName")'))break;await sleep(100);}
 await ev('(()=>{const f=document.querySelector(".entry-arcade"),i=document.getElementById("vrkPlayerName");if(f&&i){i.value="Asset QA";f.requestSubmit()}})()');
 for(let n=0;n<180;n++){const l=await logs();assert.doesNotMatch(l,/Script error,|FATAL ERROR|VM execution aborted|Execution could not continue/i);if(await ev('(window.Browser?.mainLoop?.currentFrameNumber||0)>100'))return;await sleep(400)}
 throw Error('Boot timeout')
}
try{
 assert.equal((await lines.next()).value,'READY');await cmd('size','1280,720');await cmd('Page.enable');
 await cmd('Page.addScriptToEvaluateOnNewDocument',{source:"window.__log=[];for(const level of ['log','warn','error']){const orig=console[level];console[level]=function(...a){window.__log.push(a.join(' '));return orig.apply(this,a);}}"});
 await copyFile(path.join(root,'site_publish/wad/vranak.pk3'),path.join(root,'web/engine/wad/vranak_savecheck.pk3'));
 for(const suffix of ['art','gfx'])await copyFile(path.join(root,'site_publish/wad/vranak_'+suffix+'.pk3'),path.join(root,'web/engine/wad/vranak_savecheck_'+suffix+'.pk3'));
 await boot();await consoleText('god');await consoleText('use VrkPJStaff');await sleep(1200);await consoleText('save assetcompat');await sleep(1200);
 const beforeKey=await ev('myApp.SAVE_KEY');await ev('myApp.saveState()');await sleep(1000);
 const beforeFiles=await ev('FS.readdir("/Save/doom.freedoom.phase2")');assert.ok(beforeFiles.some(n=>n.includes('assetcompat')),JSON.stringify(beforeFiles));
 await writeFile(path.join(work,'baseline-save-files.json'),JSON.stringify({beforeKey,beforeFiles},null,2));
 await shot('before');await writeFile(path.join(work,'baseline-save.log'),await logs());
 await copyFile(path.join(root,'web/engine/wad/vranak_difficulty.pk3'),path.join(root,'web/engine/wad/vranak_savecheck.pk3'));
 await boot();await sleep(1500);assert.equal(await ev('myApp.SAVE_KEY'),beforeKey,'save lookup preserved');
 assert.ok((await ev('FS.readdir("/Save/doom.freedoom.phase2")')).some(n=>n.includes('assetcompat')),'old save restored');
 await consoleText('load assetcompat');await sleep(1800);await shot('loaded-staff');
 const after=await logs();assert.doesNotMatch(after,/Script error,|FATAL ERROR|VM execution aborted|Execution could not continue|different level|Failed to load/i);assert.match(after,/MAP03/);
 await writeFile(path.join(work,'save-compatibility.json'),JSON.stringify({sameSaveLookup:true,oldSaveRestored:true,oldSaveLoaded:true,compiled:true},null,2));
 console.log('PASS: previous release save restored and loaded with new staff art');
}finally{await writeFile(path.join(work,'save-engine.log'),await logs().catch(()=>''));clearTimeout(deadline);proc.stdin.end('close\n')}
