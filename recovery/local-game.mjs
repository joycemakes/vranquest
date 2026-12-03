import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {createInterface} from 'node:readline';
import {mkdtemp, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const work=path.dirname(fileURLToPath(import.meta.url)), root=path.resolve(work,'../..');
const [name, ...rest]=process.argv.slice(2);
const profile=await mkdtemp(path.join(work,'test-profile-'));
const proc=spawn(path.join(root,'minigames/.qa/Preview.exe'),[path.join(root,'web/engine'),profile],{stdio:['pipe','pipe','pipe'],windowsHide:true});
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
const deadline=setTimeout(()=>{proc.kill();process.exitCode=1;console.error('Timed out');},(Number(rest[1])||220)*1000+90000);
try{
    assert.equal((await lines.next()).value,'READY');
    await cmd('size','1152,720');await cmd('Emulation.setDeviceMetricsOverride',{width:1152,height:720,deviceScaleFactor:1,mobile:false});
    await cmd('Page.enable');
    const capture=`window.__log=[];for(const level of ['log','warn','error']){const original=console[level];console[level]=function(...a){let s=a.join(' ').replace(/\\x1b\\[[0-9;?]*[a-z]/gi,'');if(!s.includes('[save]')&&!s.includes('Preparing...'))window.__log.push(s.slice(0,900));return original.apply(this,a);}};window.addEventListener('error',e=>window.__log.push('PAGEERROR '+e.message));`;
    await cmd('Page.addScriptToEvaluateOnNewDocument',{source:capture});
    const query=new URLSearchParams({build:rest[0]||'vranak_b12full',hires:'0',silent:'1',args:'-nosound '+(rest[2]||'+map MAP05')});
    if(process.env.VRQ_QA_URL)query.delete('build');
    await cmd('Page.navigate',{url:(process.env.VRQ_QA_URL||'https://vrq-preview.test/index.html')+'?'+query});
    const t0=Date.now();let nextClick=14, clicks=0, moved=false, formDone=false, skiDone=false, count=0, frame=-1;
    const log=[];
    while((Date.now()-t0)/1000 < (Number(rest[1])||220)){
        const t=(Date.now()-t0)/1000;
        await ev('if(!window.__log){'+capture+'}');
        const s=await ev(`(()=>{const f=document.querySelector('iframe[title="mini-game"]'),c=document.querySelector('#canvas'),r=c?.getBoundingClientRect();return {f:window.Browser?.mainLoop?.currentFrameNumber??-1,logs:(window.__log||[]).slice(${count}),url:f?.getAttribute('src')||'',x:r?.x+r?.width/2,y:r?.y+r?.height/2,ui:document.body?.innerText?.slice(-170)}})()`);
        count+=s.logs.length;log.push(...s.logs); if(s.logs.length)await writeFile(path.join(work,name+'-engine.log'),log.join('\n')); if(s.f>100)moved=true;
        if(s.url.includes('form.html')&&!formDone){const b=await ev(`(()=>{const f=document.querySelector('iframe'),r=f.getBoundingClientRect(),b=f.contentDocument?.querySelector('#help')?.getBoundingClientRect();return b?.width && [r.x+b.x+b.width/2,r.y+b.y+b.height/2]})()`);if(b){await shot('form');await click(...b,70);formDone=true;}}
        if(s.url.includes('ski.html')&&!skiDone){const b=await ev(`(()=>{const f=document.querySelector('iframe'),r=f.getBoundingClientRect(),e=f.contentDocument.querySelector('#start');if(!e||e.disabled)return null;const b=e.getBoundingClientRect();return [r.x+b.x+b.width/2,r.y+b.y+b.height/2]})()`);if(b){await shot('ski');await click(...b,75);await key(' ','Space',32);skiDone=true;}}
        if(moved && t>=nextClick && !s.url){await click(s.x,s.y,clicks%2?1500:70);clicks++;nextClick=t+10;}
        if(moved && t>90 && !globalThis.saved){await shot('mid');globalThis.saved=true;}
        if(Math.floor(t/15)>Math.floor(((frame===-1?0:globalThis.last||0))/15)){console.log(Math.round(t),s.f,s.url||'',s.ui||'');}
        globalThis.last=t;frame=s.f;await sleep(950);
    }
    await shot('end');await writeFile(path.join(work,name+'-engine.log'),log.join('\n'));
    console.log('Frames',frame,'short and held clicks',clicks,'form',formDone,'ski',skiDone);
    assert.ok(frame>100&&clicks>=2,'engine did not run with short and held input');
    assert.ok(!log.some(s=>/Script error,|FATAL ERROR|VM execution aborted/.test(s)),'engine reported an error');
    if(name.startsWith('ski-'))assert.ok(skiDone && log.some(s=>/MAP04 -|start MAP04/.test(s)),'ski to MAP04 incomplete');
    if(name.includes('queue'))assert.ok(formDone && log.some(s=>/queue roster: 30 plus/.test(s)),'queue did not open');
}finally{clearTimeout(deadline);proc.stdin.end('close\n');}

