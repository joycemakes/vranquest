import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
const root=process.cwd(),repo=root+'/site_publish';
const oldScript=execFileSync('git',['show','ea49b3edc6988eb62782d593486b3d7202ef8e50:script.js'],{cwd:repo,encoding:'utf8'});
const oldCore=execFileSync('git',['show','ea49b3edc6988eb62782d593486b3d7202ef8e50:wad/vranak.pk3'],{cwd:repo,maxBuffer:50000000});
const newScript=readFileSync(repo+'/script.js','utf8').replace(/\r\n/g,'\n'),newCore=readFileSync(repo+'/wad/vranak.pk3');
const body=s=>s.match(/    buildTag\(\) \{([\s\S]*?)\n    \}\n/)[1];
for(const hires of [false,true]){
 const paths=['vranak.pk3','vranak_art.pk3','vranak_gfx.pk3',...(hires?['vranak_hires.pk3']:[])];
 const run=(s,core)=>new Function('FS',body(s)).call({args:['-file',...paths]},{readFile:n=>n==='vranak.pk3'?core:readFileSync(repo+'/wad/'+n)});
 assert.equal(run(newScript,newCore),run(oldScript,oldCore),'production save key with hires='+hires);
}
assert.equal(newScript.replace(/                \/\/ This artwork\/voice release[\s\S]*?tag \+= '\|' \+ a\[k\]\.split\('\/'\)\.pop\(\) \+ ':' \+ signature;/,"                tag += '|' + a[k].split('/').pop() + ':' + bytes.length + ':' + h.toString(16);"),oldScript,'only intended lookup change');
writeFileSync(root+'/build/takeover_20261203/asset-finish/production-save-check.json',JSON.stringify({hiresEnabled:true,hiresDisabled:true,keysMatchPreviousRelease:true,onlyIntendedScriptChange:true},null,2));
console.log('PASS: exact production save keys preserved with and without hires');
