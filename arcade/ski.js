/* Downhill acceleration, carve angle, friction and airborne motion adapted from
   Frank Force's LittleJS Arcade Skiing (MIT), d9d874adc8e898d31b7d6689c9c25974e191d983. */
'use strict';
const canvas=document.getElementById('slope'), ctx=canvas.getContext('2d');
const hint=document.getElementById('hint'), start=document.getElementById('start');
const distanceLabel=document.getElementById('distance'), progress=document.getElementById('progress');
const replay=document.getElementById('replay');
let artReady=false;
skiArt.ready.then(()=>{
    artReady=true;start.disabled=false;
    say('A/D to steer. Space to jump. Push off now or the run starts in 5 seconds.',5);
    setTimeout(begin,5000);
}).catch(()=>{
    if(parent!==window){
        assisted=true;
        finish();
        hint.textContent='The slope could not load. The bus takes you to the next stop.';
    }else{
        hint.textContent='The slope artwork could not load. Reload the chase to try again.';
        replay.hidden=false;replay.textContent='Reload';
    }
});
replay.onclick=()=>window.location.reload();
const finishLine=480, halfWidth=19, step=1/60, keys=new Set();
const obstacles=[
    [32,0,'rope'],[50,17,'rope'],[59,-10,'pine'],[83,8,'hole'],[108,-9,'rope'],[125,3,'pine'],[137,-17,'hole'],
    [154,0,'hole'],[177,10,'pine'],[193,-8,'rope'],[220,0,'rope'],[244,9,'hole'],[252,17,'rope'],
    [265,-10,'pine'],[290,0,'hole'],[315,-8,'rope'],[340,6,'pine'],[360,0,'rope'],[372,-17,'rope'],
    [385,-8,'hole'],[411,6,'rope'],[435,0,'hole'],[454,-11,'pine']
];
let x=0,d=0,vx=0,vd=0,angle=0,z=0,vz=0,gap=28,enemyX=-2,checkpoint=0,catches=0,contacts=0;
let started=false,done=false,grace=0,notice=0,assisted=false,mouseAim=null,consumed=new Set();
const tracks=[];
function say(line,seconds=2.3){hint.textContent=line;notice=seconds;}
function begin(){if(started||!artReady)return;started=true;start.hidden=true;say('The bus is downhill. Watch for red flags.',1);}
function jump(){if(!started){begin();return;}if(!done&&z===0){z=.1;vz=12;}}
function finish(){
    if(done)return;done=true;say(assisted?'You make the bus with a torn ski pass.':'You catch the bus. Punany misses it.',99);
    window.vrqResult={game:'ski',result:assisted?'fair':'good',catches,contacts};
    if(parent!==window)parent.postMessage({type:'vrq-minigame',...window.vrqResult},location.origin);
    else replay.hidden=false;
}
function catchUp(){
    catches++;x=0;d=checkpoint;vx=0;vd=7;angle=0;z=vz=0;gap=29;enemyX=-3;grace=2;tracks.length=0;
    consumed=new Set(obstacles.filter(o=>o[0]<=checkpoint).map(o=>o[0]));
    if(catches>=3)assisted=true;
    say(assisted?'Punany loses a ski. The remaining traps have been flagged.':'Punany catches your coat. You break free at the last blue sign.',4);
}
function tick(dt){
    if(!started||done)return;
    grace=Math.max(0,grace-dt);notice-=dt;
    let turn=Number(keys.has('right'))-Number(keys.has('left'));
    if(!turn&&mouseAim!==null)turn=Math.max(-1,Math.min(1,(mouseAim-x)/4));
    angle+=(turn*1.12-angle)*4*dt;
    if(z===0){
        const downhill=Math.cos(angle), acceleration=40*downhill*dt;
        vx=(vx+Math.sin(angle)*acceleration)*.98;
        vd=(vd+downhill*acceleration)*.98;
    }else{vz-=25*dt;z=Math.max(0,z+vz*dt);}
    const old=d;
    x=Math.max(-halfWidth,Math.min(halfWidth,x+vx*dt));d+=vd*dt;
    if(Math.abs(x)>=halfWidth)vx=0;
    gap=Math.min(30,gap+(vd-24)*.056*dt);
    enemyX+=(x-enemyX)*.85*dt;
    for(const [at,lane,type] of obstacles){
        if(old>at||d<at||consumed.has(at))continue;
        consumed.add(at);
        if(Math.abs(lane-x)>(type==='rope'?4.8:2.9)||grace>0||(type!=='pine'&&z>.55))continue;
        contacts++;gap-=assisted?2:13;vd*=.52;grace=1;
        say(type==='pine'?'Branches catch your coat!':type==='hole'?'Soft snow! Punany gains ground.':'A red cord catches your skis!');
    }
    if(Math.floor(d/120)>Math.floor(old/120)&&d<finishLine){checkpoint=Math.floor(d/120)*120;say('Blue trail sign. Checkpoint reached.');}
    if(!assisted&&gap<=5){catchUp();return;}
    if(assisted)gap=Math.max(gap,13);
    if(d>=finishLine){d=finishLine;finish();}
    if(notice<=0){
        const next=obstacles.find(([at,lane,type])=>at>d&&at-d<27&&Math.abs(lane-x)<(type==='rope'?6:4));
        const warning={rope:'Red cord ahead. Jump or carve round it.',hole:'Weak snow ahead. Jump or steer clear.',pine:'Tree ahead. Carve round it.'};
        const line=next?warning[next[2]]:gap<15?'Punany is closing. Find clear snow.':'Follow the blue signs to the bus.';
        if(hint.textContent!==line)hint.textContent=line;
    }
    if(z===0&&(!tracks.length||d-tracks[tracks.length-1][1]>.8)){tracks.push([x,d]);if(tracks.length>160)tracks.shift();}
    const left=Math.ceil(finishLine-d);
    if(progress.value!==finishLine-left){
        progress.value=finishLine-left;
        distanceLabel.textContent=left+' m to the bus';
    }
}
function draw(){skiArt.paint(ctx,{d,x,z,angle,gap,enemyX,obstacles,tracks,finishLine});}
let last=0,acc=0;function frame(now){acc+=Math.min(.12,(now-(last||now))/1000);last=now;while(acc>=step){tick(step);acc-=step;}draw();requestAnimationFrame(frame);}
start.onclick=begin;document.getElementById('jump').onclick=jump;
for(const dir of ['left','right']){
    const b=document.getElementById(dir);
    b.onpointerdown=e=>{begin();mouseAim=null;keys.add(dir);b.setPointerCapture(e.pointerId);};
    b.onlostpointercapture=()=>keys.delete(dir);
}
const mapped={ArrowLeft:'left',KeyA:'left',ArrowRight:'right',KeyD:'right'};
document.addEventListener('keydown',e=>{if(mapped[e.code]){e.preventDefault();begin();mouseAim=null;keys.add(mapped[e.code]);}else if(e.code==='Space'&&!e.repeat){e.preventDefault();jump();}});
document.addEventListener('keyup',e=>keys.delete(mapped[e.code]));window.addEventListener('blur',()=>{keys.clear();mouseAim=null;});
function aim(e){const r=canvas.getBoundingClientRect();mouseAim=Math.max(-19,Math.min(19,((e.clientX-r.left)/r.width*480-240)/4.4));}
canvas.onpointerdown=e=>{if(!started)begin();else jump();aim(e);};canvas.onpointermove=e=>{if(started)aim(e);};
requestAnimationFrame(frame);
