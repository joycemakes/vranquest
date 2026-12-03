import {makeRun,command,advance,takeEvents,nextThreat,COURSE_LENGTH,clamp} from './chase-model.mjs';
import {chaseArt,paint} from './chase-art.js';

const $=id=>document.getElementById(id),canvas=$('chase'),ctx=canvas.getContext('2d');
const params=new URLSearchParams(location.search);
const skill=clamp(Number(params.get('skill'))||3,1,5);
const seed=params.has('seed')?Number(params.get('seed')):14791;
const run=makeRun({skill,seed});
let last=0,clock=0,flash=0,calloutUntil=0,noticeUntil=0,posted=false,lastPhase='';
let reducedMotion=matchMedia('(prefers-reduced-motion: reduce)').matches;
$('reducedMotion').checked=reducedMotion;
$('reducedMotion').addEventListener('change',()=>reducedMotion=$('reducedMotion').checked);

function resize(){
    const rect=$('viewport').getBoundingClientRect();
    // A stable low-resolution world keeps the same chunky pixels as the main game.
    // CSS enlarges it to the viewport; the ornamental HUD never takes space from it.
    canvas.height=400;
    canvas.width=clamp(Math.round(400*rect.width/Math.max(1,rect.height)),320,960);
    ctx.imageSmoothingEnabled=false;
}
new ResizeObserver(resize).observe($('viewport'));resize();

function say(text,seconds=3){$('hint').textContent=text;noticeUntil=clock+seconds}
function celebrate(text,seconds=1.6){$('callout').textContent=text;$('callout').classList.add('show');calloutUntil=clock+seconds}
function begin(){if(run.phase==='ready'){command(run,'start');say('Follow the arrows. Jump crates, duck the beams and dodge the carts.',4)}}
function input(key){
    if(key==='pause'){command(run,'pause');return}
    if(run.phase==='ready'){begin();if(key==='start')return}
    if(run.phase==='caught'){if(key==='jump'||key==='start')command(run,'retry');return}
    if(run.phase==='paused'){if(key==='start')command(run,'pause');return}
    command(run,key);
}
function phaseView(){
    if(lastPhase===run.phase)return;lastPhase=run.phase;
    document.body.dataset.phase=run.phase;
    const open=run.phase!=='running';$('overlay').hidden=!open;$('warning').hidden=open;
    $('instructions').hidden=run.phase!=='ready';
    $('primary').hidden=run.phase==='won'&&parent!==window;
    if(run.phase==='paused'){
        $('eyebrow').textContent='A MOMENT TO BREATHE';$('heading').textContent='Chase paused';
        $('description').textContent='The guards can wait. Press P or resume when you are ready.';$('primary').textContent='Resume the chase';
    }else if(run.phase==='caught'){
        $('eyebrow').textContent=run.assisted?'A STAFFER KNOWS A SHORTCUT':'YOUR CHECKPOINT IS SAFE';
        $('heading').textContent=run.assisted?'Follow the marked route.':'They caught your coat!';
        $('description').textContent=run.assisted?'The pace eases and the guards fall back. Follow the bright arrows to the office.':`You slip free near ${run.checkpoint===0?'the lobby':run.checkpoint===600?'the gallery':'the final wing'}. Change lanes early and watch for the next obstacle.`;
        $('primary').textContent='Break free and run';
    }else if(run.phase==='won'){
        $('eyebrow').textContent='THE OFFICE DOOR';$('heading').textContent='Now there is nowhere to run.';
        $('description').textContent=`Justin is waiting inside. ${run.score.toLocaleString('en-GB')} points | best streak ${run.bestCombo}.`;
    }
    if(open&&!$('primary').hidden)$('primary').focus({preventScroll:true});
}
function finish(){
    if(posted)return;posted=true;
    window.vrqResult={game:'chase',result:run.outcome,score:run.score,catches:run.catches,hits:run.hits,bestCombo:run.bestCombo,seconds:Math.round(run.elapsed)};
    console.log('VRQCHASE complete '+JSON.stringify(window.vrqResult));
    if(parent!==window)parent.postMessage({type:'vrq-minigame',...window.vrqResult},location.origin);
    else{
        $('primary').hidden=false;$('primary').textContent='Run again';$('primary').onclick=()=>location.reload();
    }
}
function handleEvents(){
    for(const event of takeEvents(run)){
        if(event.type==='hit'){
            flash=.6;say({crate:'You clipped a crate. Jump sooner or change lanes.',gap:'Mind the broken floor. Jump over it or switch lanes.',beam:'Too tall for that gap. Slide under the low beam.',cart:'That cart is too high. Switch lanes.'}[event.obstacle],3.2);
            console.log('VRQCHASE hit '+event.obstacle+' distance='+Math.round(run.d));
        }else if(event.type==='stunt')celebrate(`CLEAN ${run.action==='slide'?'SLIDE':'JUMP'}  +${event.points}`);
        else if(event.type==='near')celebrate(`CLOSE CALL  +${event.points}`);
        else if(event.type==='clean'&&event.combo%5===0)celebrate(`${event.combo} IN A ROW`);
        else if(event.type==='coffee'){celebrate('COFFEE RUSH  +60');say('A burst of speed. Keep your eyes on the next lane.',2.6)}
        else if(event.type==='checkpoint'){
            celebrate(event.checkpoint===600?'THE GLASS GALLERY':'THE FINAL WING',2.2);say(event.checkpoint===600?'Checkpoint held. Keep moving through the gallery.':'Checkpoint held. Justin is beyond the doors ahead.',4);
            console.log('VRQCHASE checkpoint '+event.checkpoint);
        }else if(event.type==='caught')console.log('VRQCHASE caught '+run.catches+' checkpoint='+run.checkpoint+' assisted='+run.assisted);
        else if(event.type==='retry')say(event.assisted?'Follow the bright arrows. Take your time with each obstacle.':'The route ahead is clear for a moment. Get your rhythm back.',4);
        else if(event.type==='won')finish();
    }
}

function updateHud(){
    const progress=$('progress');progress.style.width=(100*run.d/COURSE_LENGTH).toFixed(2)+'%';
    progress.parentElement.setAttribute('aria-valuenow',Math.round(run.d));
    $('remaining').textContent=Math.ceil(Math.max(0,COURSE_LENGTH-run.d)).toLocaleString('en-GB')+' m to the office';
    $('sector').textContent=['CENTRAL LOBBY','GLASS GALLERY','THE FINAL WING'][Math.min(2,Math.floor(run.d/600))];
    const pressure=clamp(1-run.gap/48,0,1);$('pressure').style.width=(pressure*100).toFixed(1)+'%';
    $('pressure').style.background=pressure>.7?'#c54738':pressure>.45?'#db9b3b':'#b99b56';
    $('pursuit').textContent=run.assisted?'Clear route marked':pressure>.72?'Right behind you':pressure>.43?'They are gaining':'Room to breathe';
    $('score').textContent=String(run.score).padStart(4,'0');$('combo').textContent=run.combo>1?run.combo+' CLEAN STREAK':'';
    if(clock>calloutUntil)$('callout').classList.remove('show');
    const next=nextThreat(run,75),warning=$('warning');
    const obstacle=next?.obstacles.find(o=>Math.abs(o.lane-run.lane)<.1);
    warning.hidden=run.phase!=='running'||!obstacle||next.at-run.d>60;
    if(!warning.hidden)warning.textContent={crate:'SPACE | JUMP',gap:'SPACE | JUMP',beam:'S | SLIDE',cart:'A / D | SWITCH'}[obstacle.type];
    if(clock>noticeUntil&&run.phase==='running'){
        $('hint').textContent=run.assisted?'Bright arrows show a clear lane. Space jumps | S slides':run.gap<17?'Security are close. A clean run gives you breathing room.':'A/D change lanes | Space jumps | S slides | P pauses';
    }
}
function frame(now){
    const delta=last?Math.min(.1,(now-last)/1000):0;last=now;clock+=delta;
    advance(run,delta);flash=Math.max(0,flash-delta);handleEvents();phaseView();
    paint(ctx,run,{time:run.elapsed,reducedMotion,flash});updateHud();requestAnimationFrame(frame);
}

$('primary').onclick=()=>input('start');
for(const name of ['left','right','jump','slide','pause']){
    $(name).addEventListener('pointerdown',event=>{event.preventDefault();input(name)});
    $(name).addEventListener('click',event=>{if(event.detail===0)input(name)});
}
const keys={KeyA:'left',ArrowLeft:'left',KeyD:'right',ArrowRight:'right',Space:'jump',ArrowUp:'jump',KeyW:'jump',KeyS:'slide',ArrowDown:'slide',KeyP:'pause',Escape:'pause'};
addEventListener('keydown',event=>{
    if((event.code==='Space'||event.code==='Enter')&&event.target.closest?.('button,input'))return;
    const key=keys[event.code];if(!key)return;event.preventDefault();
    if(!event.repeat)input(key);
});
addEventListener('blur',()=>{if(run.phase==='running')command(run,'pause')});
document.addEventListener('visibilitychange',()=>{if(document.hidden&&run.phase==='running')command(run,'pause')});
let pointer=null;
canvas.addEventListener('pointerdown',event=>{pointer={x:event.clientX,y:event.clientY,id:event.pointerId};canvas.setPointerCapture(event.pointerId)});
canvas.addEventListener('pointerup',event=>{
    if(!pointer||pointer.id!==event.pointerId)return;
    const dx=event.clientX-pointer.x,dy=event.clientY-pointer.y;pointer=null;
    if(Math.max(Math.abs(dx),Math.abs(dy))<24){if(run.phase==='ready')begin();else input('jump');return}
    input(Math.abs(dx)>Math.abs(dy)?dx<0?'left':'right':dy<0?'jump':'slide');
});
canvas.addEventListener('pointercancel',()=>pointer=null);

// Pausing or retrying keeps the engine's chase watchdog alive without completing the scene.
const heartbeat=setInterval(()=>{
    if(parent!==window&&['ready','running','paused','caught'].includes(run.phase))
        parent.postMessage({type:'vrq-minigame-heartbeat',game:'chase'},location.origin);
},5000);
addEventListener('pagehide',()=>clearInterval(heartbeat),{once:true});

// Diagnostic output is read-only. It cannot change physics or produce a campaign result.
Object.defineProperty(window,'vrqChaseSnapshot',{value:()=>({phase:run.phase,distance:run.d,lane:run.lane,x:run.x,action:run.action,gap:run.gap,checkpoint:run.checkpoint,catches:run.catches,assisted:run.assisted,score:run.score,rows:run.rows.map(row=>({at:row.at,safe:row.safe,obstacles:row.obstacles})),missingArt:[...chaseArt.missing]})});
chaseArt.ready.then(()=>console.log('VRQCHASE artwork ready; missing='+chaseArt.missing.join(',')));
requestAnimationFrame(frame);
