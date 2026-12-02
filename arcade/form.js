/* Push, occupancy and undo rules adapted from Frank Force's LittleJS Arcade Sokoban (MIT).
   Upstream d9d874adc8e898d31b7d6689c9c25974e191d983. See vendor/LittleJSArcade/LICENSE. */
'use strict';
const plan = ['########','#   .  #','#  #   #','# $ $ .#','# @    #','########'];
const directions = {up:[0,-1],down:[0,1],left:[-1,0],right:[1,0]};
const keys = {ArrowUp:'up',KeyW:'up',ArrowDown:'down',KeyS:'down',ArrowLeft:'left',KeyA:'left',ArrowRight:'right',KeyD:'right'};
const width = plan[0].length, sheet = plan.join('');
const requestedSkill=Number(new URLSearchParams(location.search).get('skill')||3);
const skill=Number.isInteger(requestedSkill)?Math.max(1,Math.min(5,requestedSkill)):3;
const extraGuards=4+2*skill;
document.getElementById('help').textContent='Resign form (+'+extraGuards+' guards)';
const goals = [...sheet].flatMap((ch,i)=>ch==='.'?[i]:[]);
let pen, stamps, history, finished=false, moves=0;
const board=document.getElementById('board'), statusBox=document.getElementById('status');
function start(){
    pen=sheet.indexOf('@'); stamps=[...sheet].flatMap((ch,i)=>ch==='$'?[i]:[]); history=[]; moves=0; draw();
}
function draw(){
    board.replaceChildren();
    for(let i=0;i<sheet.length;i++){
        const cell=document.createElement('span');
        cell.className=['cell',sheet[i]==='#'?'wall':'',goals.includes(i)?'goal':'',stamps.includes(i)?'seal':'',i===pen?'nib':''].join(' ');
        board.append(cell);
    }
    document.getElementById('count').textContent=stamps.filter(i=>goals.includes(i)).length+' of 2 stamps filed';
    board.setAttribute('aria-label','Pen at column '+(pen%width+1)+', row '+(Math.floor(pen/width)+1)+'. Stamps at '+stamps.map(i=>(i%width+1)+','+(Math.floor(i/width)+1)).join(' and '));
}
function finish(withdrawn){
    if(finished)return;
    finished=true; statusBox.textContent=withdrawn?'WITHDRAWN':'ACCEPTED';if(!withdrawn)statusBox.classList.add('filed');
    document.getElementById('instruction').textContent=withdrawn?'Application withdrawn. '+extraGuards+' extra guards report to the waiting room.':'Both boxes stamped. Your number is called.';
    document.querySelectorAll('button').forEach(b=>b.disabled=true);
    window.vrqResult={game:'form',result:withdrawn?'miss':'good',moves,extraGuards:withdrawn?extraGuards:0}; 
    if(parent!==window)parent.postMessage({type:'vrq-minigame',...window.vrqResult},location.origin);
}
function move(dir){
    if(finished||!dir)return;
    const [dx,dy]=directions[dir], delta=dx+dy*width, next=pen+delta, index=stamps.indexOf(next);
    if(sheet[next]==='#')return;
    if(index!==-1&&(sheet[next+delta]==='#'||stamps.includes(next+delta)))return;
    history.push([pen,stamps.slice()]);
    if(index!==-1)stamps[index]=next+delta;
    pen=next; moves++; draw();
    if(stamps.every(i=>goals.includes(i)))finish(false);
}
function undo(){if(finished||!history.length)return;[pen,stamps]=history.pop();moves--;draw();}
for(const b of document.querySelectorAll('[data-dir]'))b.onclick=()=>move(b.dataset.dir);
document.getElementById('undo').onclick=undo;
document.getElementById('reset').onclick=()=>{if(!finished)start();};
document.getElementById('help').onclick=()=>finish(true);
document.addEventListener('keydown',e=>{if(e.code==='Escape'){e.preventDefault();finish(true);return;}if(keys[e.code]){e.preventDefault();move(keys[e.code]);}if(e.code==='KeyZ'){e.preventDefault();undo();}});
start();