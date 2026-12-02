/* Aim the beam. Adapted from Frank Force's LittleJS Arcade Mini Golf (MIT).
   Uses its Box2D ball, static course, cup contact, damping and directional putt. */
'use strict';
const names={planes:'The planes',camera:'Security camera','prime-minister':'Prime Minister',demon:'The demon',
    searchlight:'Police searchlight',jake:'Jake',horns:'Train horns',editor:'Magazine editor',wizard:'The dark wizard'};
const aliases={surrey:'prime-minister',passport:'prime-minister',pm:'prime-minister',quebec:'horns',jeff:'horns',
    toronto:'editor',ottawa:'wizard',chamber:'wizard','dark-wizard':'wizard','security-camera':'camera',
    'train-horns':'horns','police-searchlight':'searchlight','magazine-editor':'editor','the-planes':'planes'};
const normalise=value=>(value || '').trim().toLowerCase().replace(/[\s_]+/g,'-');
const resolve=value=>Object.hasOwn(names,value)?value:Object.hasOwn(aliases,value)?aliases[value]:null;
const holeName=normalise(Arcade.params.get('hole'));
const target=resolve(normalise(Arcade.params.get('target'))) || resolve(holeName) || 'planes';
const turns=[6,5,5,4,4][Arcade.skill-1], catchRadius=[4.4,3.9,3.5,3.1,2.8][Arcade.skill-1];
const COURSE_SIZE=vec2(36,18), BALL_DIAMETER=.76, THOUGHT_DAMPING=1.25, THOUGHT_BLUE=rgb(.67,.87,1);
const start=vec2(-13,-3.9);
const positions={planes:[4,2.8],camera:[6,1.5],'prime-minister':[7,-2.5],demon:[8,2.1],searchlight:[8,-1],
    jake:[7,-2.1],horns:[10,-3.6],editor:[7,-3.1],wizard:[10,1.4]};
const cup=vec2(...positions[target]);
let strokes=0,ball,hole,mapTile,vranTile,drag=null,ready=false,sunk=false;
let angle=0,power=.68,previousLie=start;
cameraScale=25;
function withAlpha(c,a){return rgb(c.r,c.g,c.b,a);}
function drawThought(pos,color,diameter=BALL_DIAMETER){
    drawCircleGradient(pos,diameter*2.3,withAlpha(color,.75),withAlpha(color,0));
    drawCircle(pos,diameter,color);drawCircle(pos,diameter*.4,WHITE);
}
class GolfBall extends Box2dObject
{
    constructor(pos)
    {
        super(pos);
        this.addCircle(BALL_DIAMETER, vec2(), 1, .25, .1);
        // damped so that power decides how far a thought gets
        this.setLinearDamping(THOUGHT_DAMPING);
        this.setAngularDamping(.14);
        this.setBullet(true);
        this.trail = [];

        this.launched = false;     // The putt stops where it lands.
        this.flightTimer = new Timer();
    }

    update()
    {
        super.update();
        // track trail samples, denser when moving fast
        if (this.getSpeed() > 1)
        {
            this.trail.unshift(this.pos.copy());
            if (this.trail.length > 10) this.trail.length = 10;
        }
        else if (this.trail.length)
            this.trail.pop();  // fade out when stopped
    }

    render()
    {
        const color = THOUGHT_BLUE;

        // short fading trail (drawn first so the thought covers the newest sample)
        const speed = this.getSpeed();
        if (speed > 1)
        {
            const intensity = clamp((speed - 1) / 6);
            for (let i = 0; i < this.trail.length; i++)
            {
                const t = i / this.trail.length;
                const a = (1 - t) * .45 * intensity;
                const d = BALL_DIAMETER * (1 - t * .55);
                drawCircle(this.trail[i], d, withAlpha(color, a));
            }
        }

        drawThought(this.pos, color);
    }

    beginContact(other)
    {
        // don't count or puff when sinking into the target
        if (other === hole)
            return;



        // A fast bank shot leaves a small puff at the cushion.
        const speed = this.getSpeed();
        const minSpeed = 2;


        if (speed > minSpeed)
        {
            

            // spark puff in the direction the thought came from
            const vel = this.getLinearVelocity();
            const dirAngle = vel.lengthSquared() ? vel.scale(-1).angle() : 0;
            const intensity = clamp((speed - minSpeed) / (30 - minSpeed));
            new ParticleEmitter(
                this.pos, dirAngle,
                0,                                          // emit point
                .08,                                        // emitTime
                40 + 200 * intensity,                       // emitRate
                2,                                          // emitCone
                undefined,
                rgb(.85,.93,1,.8), rgb(.6,.8,1,.7),         // colorStartA/B
                rgb(.85,.93,1,0), rgb(.6,.8,1,0),           // colorEndA/B
                .35,                                        // particleTime
                .18, .55,                                   // sizeStart/End
                .1 + .1 * intensity,                        // speed
                .03,                                        // angleSpeed
                .94, 1, 0,                                  // damping/angleDamping/gravityScale
                .7,                                         // particleCone
                .15,                                        // fadeRate
                .5,                                         // randomness
                false, false, true                          // collideLevel/additive/randomColorLinear
            );
        }
    }
}


class Hole extends Box2dStaticObject {
    constructor(pos){
        super(pos);this.addCircle(catchRadius*2-BALL_DIAMETER,vec2(),0,0,0,true);
    }
    beginContact(other){if(other===ball && ball.launched) sink();}
    render(){
        drawCircle(this.pos,catchRadius*2,rgb(.05,.09,.14,.80),.16,rgb(1,.87,.54));
        drawCircle(this.pos,catchRadius*.66,rgb(.74,.93,1));
    }
}
function finish(success){
    if(Arcade.ended)return;
    drag=null;
    const assisted=thirdTryPass('beam.'+(holeName || target)+'.'+target,success);
    const result=success?(strokes===1?'clean':'delivered'):assisted?'delivered':'garbled';
    Arcade.counter(strokes+(strokes===1?' putt':' putts'));
    Arcade.finish({hole:holeName || target,result,strokes},assisted?'Third try. Letter passed.':success?'Thought delivered':'Letter garbled',
        result==='clean'?"VRAN: Just a coincidence, I'm sure.":result==='delivered'?"VRAN: I'll look up who the authority is.":'');
}
function sink(){
    if(sunk || Arcade.ended)return;
    sunk=true;ball.setLinearVelocity(vec2());finish(true);
}
function towardsCup(){return Math.atan2(cup.y-ball.pos.y,cup.x-ball.pos.x);}
function aimVector(){return vec2(Math.cos(angle),Math.sin(angle));}
function canPutt(){return ready && !Arcade.ended && !sunk && !ball.launched && strokes<turns;}
function showTurns(){
    const left=turns-strokes;
    Arcade.counter(left+(left===1?' putt left':' putts left'));
}
function putt(direction,strength){
    if(!canPutt())return;
    previousLie=ball.pos.copy();
    const toCup=cup.subtract(ball.pos).normalize();
    const assist=Math.cos([12,10,9,7,6][Arcade.skill-1]*Math.PI/180);
    if(direction.dot(toCup)>assist) direction=toCup;
    ball.applyAcceleration(direction.scale(strength*53),ball.getCenterOfMass());
    ball.launched=true;ball.flightTimer.set(3.0);
    strokes++;showTurns();Arcade.note('Rolling…');
}
function settle(escaped){
    const pos=escaped?previousLie:vec2(clamp(ball.pos.x,-17.4,17.4),clamp(ball.pos.y,-8.4,8.4));
    ball.destroy();ball=new GolfBall(pos);angle=towardsCup();
    power=clamp(ball.pos.distance(cup)*THOUGHT_DAMPING/53+.09,.18,.86);
    if(strokes===turns)finish(false);
    else Arcade.note('Putt again from here.');
}
// A drag is measured from its own start, so a player can putt even beside a boundary.
function dragPoint(e){
    const bounds=Arcade.field.getBoundingClientRect();
    return vec2((e.clientX-bounds.left)/bounds.width*38.4,-(e.clientY-bounds.top)/bounds.height*21.6);
}
Arcade.field.addEventListener('pointerdown',e=>{
    if(!e.isPrimary || e.button!==0 || !canPutt())return;
    e.preventDefault();Arcade.field.focus({preventScroll:true});Arcade.field.setPointerCapture(e.pointerId);
    drag={id:e.pointerId,start:dragPoint(e),pull:vec2()};
});
Arcade.field.addEventListener('pointermove',e=>{
    if(drag?.id===e.pointerId)drag.pull=dragPoint(e).subtract(drag.start);
});
Arcade.field.addEventListener('pointerup',e=>{
    if(drag?.id!==e.pointerId)return;
    const pull=dragPoint(e).subtract(drag.start);drag=null;
    if(pull.length()>=.36)putt(pull.normalize(),clamp(pull.length()/7,.14,1));
});
for(const type of ['lostpointercapture','pointercancel'])Arcade.field.addEventListener(type,e=>{if(drag?.id===e.pointerId)drag=null;});
addEventListener('blur',()=>{drag=null;});
addEventListener('keydown',e=>{
    if(e.code==='Escape'){drag=null;return;}
    if(e.code==='Space' && !e.repeat && canPutt()){
        e.preventDefault();drag=null;putt(aimVector(),power);
    }
});
function wall(pos,size,rotation=0){
    const w=new Box2dStaticObject(pos);
    w.addBox(size,vec2(),rotation,0,.25,.9);w.isWall=true;w.render=()=>{};
}
async function gameInit(){
    await box2dInit();
    mapTile=tile(0,textureInfos[0].size,0);vranTile=tile(0,textureInfos[1].size,1);
    wall(vec2(0,9.5),vec2(38,1));wall(vec2(0,-9.5),vec2(38,1));
    wall(vec2(-18.5,0),vec2(1,18));wall(vec2(18.5,0),vec2(1,18));
    hole=new Hole(cup);ball=new GolfBall(start);angle=towardsCup();
    power=clamp(cup.distance(start)*THOUGHT_DAMPING/53+.09,.18,.86);
    Arcade.art(target,names[target]);showTurns();Arcade.note('Drag towards the cup.');
    ready=true;Arcade.ready(48,()=>finish(sunk));
}
function gameUpdate(){
    if(!ready || Arcade.ended)return;
    if(ball.launched){
        if(ball.pos.distance(cup)<catchRadius){sink();return;}
        const escaped=Math.abs(ball.pos.x)>19 || Math.abs(ball.pos.y)>10;
        if(escaped || ball.getSpeed()<.8 || ball.flightTimer.elapsed())settle(escaped);
    }else if(!drag){
        const steer=Number(keyIsDown('ArrowLeft'))-Number(keyIsDown('ArrowRight'));
        angle+=steer*timeDelta*1.45;
        power=clamp(power+(Number(keyIsDown('ArrowUp'))-Number(keyIsDown('ArrowDown')))*timeDelta*.55,.14,1);
    }
}
function gameRender(){
    if(!ready)return;
    drawTile(vec2(),COURSE_SIZE,mapTile,rgb(.79,.83,.85));
    // The first ball sits at the forehead of the reference-based portrait.
    const size=5.7;
    drawTile(start.add(vec2(-size*.16,-size*.30)),vec2(size),vranTile);
}
function gameRenderPost(){
    if(!canPutt())return;
    const aimed=drag && drag.pull.length()>=.36;
    const direction=aimed?drag.pull.normalize():aimVector();
    const strength=aimed?clamp(drag.pull.length()/7,.14,1):power;
    const gap=ball.pos.distance(cup);
    for(let d=1.0;d<Math.min(gap,2+strength*10);d+=.70)drawCircle(ball.pos.add(direction.scale(d)),.20,rgb(.76,.94,1,.86));
}
engineInit(gameInit,gameUpdate,undefined,gameRender,gameRenderPost,['art/beam-map.webp','art/vran-focus.webp'],Arcade.field);

