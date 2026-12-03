/* Parliament corridor renderer. World rules live in chase-model.mjs. */
import {COURSE_LENGTH, jumpHeight} from './chase-model.mjs';

const SOURCES={
    run1:'chase-vran-run1',run2:'chase-vran-run2',jump:'chase-vran-jump',slide:'chase-vran-slide',
    guard:'chase-guard',crate:'chase-crate',cart:'chase-barrier',beam:'chase-beam',door:'chase-door',
    oak:'chase-oak',stone:'chase-stone',carpet:'chase-carpet',ceiling:'chase-ceiling',
    floor:'chase-floor',green:'chase-green',window:'chase-window',portrait:'chase-portrait',
    flag:'chase-flag',lamp:'chase-lamp',oakDoor:'chase-door-oak'
};
export const chaseArt={images:{},missing:[],ready:null};
chaseArt.ready=Promise.all(Object.entries(SOURCES).map(([key,file])=>new Promise(resolve=>{
    const image=new Image();
    image.onload=()=>{chaseArt.images[key]=image;resolve(true)};
    image.onerror=()=>{chaseArt.missing.push(file);resolve(false)};
    image.src='art/'+file+'.png';
})));

function poly(ctx,points,fill,stroke=null,width=1){
    ctx.beginPath();points.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.closePath();
    if(fill){ctx.fillStyle=fill;ctx.fill()}if(stroke){ctx.strokeStyle=stroke;ctx.lineWidth=width;ctx.stroke()}
}
function label(ctx,text,x,y,size,colour='#fff2ca'){
    ctx.textAlign='center';ctx.textBaseline='middle';ctx.font=`${Math.max(10,Math.round(size))}px VPX,monospace`;
    ctx.lineWidth=Math.max(2,size*.18);ctx.strokeStyle='#17120d';ctx.strokeText(text,x,y);ctx.fillStyle=colour;ctx.fillText(text,x,y);
}
function sprite(ctx,key,x,base,height,widthLimit=Infinity){
    const image=chaseArt.images[key];if(!image?.naturalWidth)return false;
    const scale=Math.min(height/image.naturalHeight,widthLimit/image.naturalWidth);
    const w=image.naturalWidth*scale,h=image.naturalHeight*scale;
    ctx.drawImage(image,Math.round(x-w/2),Math.round(base-h),Math.round(w),Math.round(h));return true;
}
function fallbackPerson(ctx,x,y,height,guard=false,slide=false){
    const w=height*.36;
    ctx.fillStyle=guard?'#171f35':'#685346';ctx.fillRect(x-w*.5,y-height*.8,w,height*.52);
    ctx.fillStyle='#bd8764';ctx.fillRect(x-w*.35,y-height,w*.7,height*.22);
    ctx.fillStyle='#24232a';ctx.fillRect(x-w*.42,y-height*.3,w*.34,height*.3);ctx.fillRect(x+w*.08,y-height*.3,w*.34,height*.3);
    if(guard){ctx.fillStyle='#d5bc72';ctx.fillRect(x-w*.37,y-height*.7,w*.18,height*.1)}
}

// A small software-rendered corridor uses the game's own textures. Sampling
// at classic-game resolution keeps perspective straight and avoids hundreds
// of clipped texture draws per frame on modest laptops.
const pixels={}, corridor=document.createElement('canvas');
const corridorContext=corridor.getContext('2d',{alpha:false});
let corridorFrame;
function sourcePixels(key){
    if(pixels[key])return pixels[key];
    const im=chaseArt.images[key];if(!im)return null;
    const c=document.createElement('canvas');c.width=im.width;c.height=im.height;
    const x=c.getContext('2d',{willReadFrequently:true});x.drawImage(im,0,0);
    return pixels[key]={w:c.width,h:c.height,data:x.getImageData(0,0,c.width,c.height).data};
}
function drawCorridor(ctx,run,W,H,centre,horizon,ground){
    const rw=Math.round(Math.min(420,W*.5)),rh=Math.round(H*rw/W);
    if(corridor.width!==rw||corridor.height!==rh){corridor.width=rw;corridor.height=rh;corridorFrame=corridorContext.createImageData(rw,rh)}
    const tex={};for(const k of ['oak','stone','carpet','ceiling','floor','green','window','portrait','oakDoor']){tex[k]=sourcePixels(k);if(!tex[k])return}
    const data=corridorFrame.data,span=ground-horizon;
    for(let y=0;y<rh;y++){
        const sy=(y+.5)*H/rh;
        for(let x=0;x<rw;x++){
            const sx=(x+.5)*W/rw,wallQ=Math.max(.0001,Math.abs(sx-centre)/(W*.23*2.1));
            const base=horizon+span*wallQ,top=base-H*1.04*wallQ;
            let key,u,v,z,side=0;
            if(sy>=base || sy<=top){
                const ceiling=sy<=top,q=Math.max(.0001,(sy-horizon)/(ceiling?span-H*1.04:span));
                z=(1/q-1)/.037;
                const lane=(sx-centre)/(W*.23*q),wing=wingAt(run.d+z);
                key=ceiling?'ceiling':Math.abs(lane)>1.5?'floor':wing===1?'green':'carpet';
                u=((lane%1)+1)%1;v=(((z+run.d)/24)%1+1)%1;
            }else{
                z=(1/wallQ-1)/.037;const distance=run.d+z,bay=Math.floor(distance/24),wing=wingAt(distance);
                u=((distance/24)%1+1)%1;const height=(base-sy)/(H*wallQ);v=1-height/1.04;
                key=wing===1?'stone':'oak';side=sx>centre?.1:0;
                const inset=wing===1?'window':bay%4===0?'portrait':bay%4===2?'oakDoor':null;
                if(inset && u>.125 && u<.875 && height>.23 && height<.89){
                    key=inset;u=(u-.125)/.75;v=(.89-height)/.66;
                }
            }
            const t=tex[key],tx=Math.min(t.w-1,Math.max(0,(u*t.w)|0)),ty=Math.min(t.h-1,Math.max(0,(v*t.h)|0));
            const source=(ty*t.w+tx)*4,dest=(y*rw+x)*4;
            const light=Math.max(.12,1-Math.max(0,z)/450-side);
            data[dest]=t.data[source]*light;data[dest+1]=t.data[source+1]*light;data[dest+2]=t.data[source+2]*light;data[dest+3]=255;
        }
    }
    corridorContext.putImageData(corridorFrame,0,0);ctx.drawImage(corridor,0,0,W,H);
}
const wingAt=distance=>Math.min(2,Math.floor(Math.max(0,distance)/600));
function architecture(ctx,run,project,W,H,time,reducedMotion){
    const wallPoint=(side,z,height)=>{const p=project(side*2.1,z);return[p.x,p.y-H*height*p.q]};
    const ceilingPoint=(lane,z)=>{const p=project(lane,z);return[p.x,p.y-H*1.04*p.q]};
    const floorPoint=(lane,z)=>{const p=project(lane,z);return[p.x,p.y]};
    const offset=run.d%24;
    for(let n=13;n>=0;n--){
        const z=n*24-offset;if(z<2)continue;
        const wing=wingAt(run.d+z),bay=Math.floor((run.d+z+1)/24);
        for(const side of [-1,1]){
            const p=project(side*2.06,z),pw=Math.max(1,W*.014*p.q),height=H*1.04*p.q;
            ctx.fillStyle=wing===1?'#83725b':'#422918';ctx.fillRect(p.x-pw/2,p.y-height,pw,height);
            ctx.fillStyle=wing===1?'#c5af87':'#a77d3c';ctx.fillRect(p.x-pw/2,p.y-height,Math.max(1,pw*.24),height);
            if(bay%2===0){
                const light=project(side*1.97,z+2),ly=light.y-H*.58*light.q;
                const radius=H*.11*light.q,glow=ctx.createRadialGradient(light.x,ly,0,light.x,ly,radius);
                glow.addColorStop(0,wing===1?'rgba(156,198,221,.3)':'rgba(255,178,68,.34)');glow.addColorStop(1,'rgba(255,178,68,0)');
                ctx.fillStyle=glow;ctx.fillRect(light.x-radius,ly-radius,radius*2,radius*2);
                ctx.fillStyle='#36251c';ctx.fillRect(light.x-3*light.q,ly-7*light.q,6*light.q,15*light.q);
                ctx.fillStyle=wing===1?'#d8e8ed':'#ffe3a2';ctx.fillRect(light.x-2*light.q,ly-5*light.q,4*light.q,8*light.q);
            }
            if(bay%4===1){const flag=project(side*1.87,z+5);sprite(ctx,'flag',flag.x,flag.y,H*.62*flag.q,W*.13*flag.q)}
            if(wing===1&&!reducedMotion){
                const panel=[wallPoint(side,z+3,.89),wallPoint(side,z+21,.89),wallPoint(side,z+21,.23),wallPoint(side,z+3,.23)];
                ctx.save();poly(ctx,panel);ctx.clip();ctx.strokeStyle='rgba(190,215,232,.25)';ctx.lineWidth=1;
                const left=Math.min(...panel.map(p=>p[0])),right=Math.max(...panel.map(p=>p[0]));
                const top=Math.min(...panel.map(p=>p[1])),bottom=Math.max(...panel.map(p=>p[1]));
                for(let k=0;k<4;k++){const x=left+(right-left)*((k*.237+time*.14)%1),y=top+(bottom-top)*((k*.31+time*.53)%1);ctx.beginPath();ctx.moveTo(x,y);ctx.lineTo(x-2,y+6);ctx.stroke()}
                ctx.restore();
            }
        }
        if(bay%3===0){const l=ceilingPoint(-2.1,z),r=ceilingPoint(2.1,z),p=project(0,z),th=H*.012*p.q;poly(ctx,[l,r,[r[0],r[1]+th],[l[0],l[1]+th]],'#a17b3d')}
    }
    for(const lane of [-1.5,-.5,.5,1.5]){
        const a=project(lane,-2),b=project(lane,310);ctx.strokeStyle=Math.abs(lane)>1?'#b08b46':'rgba(205,166,87,.25)';ctx.lineWidth=Math.abs(lane)>1?1.5:.7;
        ctx.beginPath();ctx.moveTo(a.x,a.y);ctx.lineTo(b.x,b.y);ctx.stroke();
    }
    // Broad, high doorways make checkpoint changes visible in the world itself.
    for(const [at,title] of [[600,'THE GLASS GALLERY'],[1200,'THE PRIVATE WING']]){
        const z=at-run.d;if(z< -3||z>290)continue;
        const p=project(0,z),l=project(-1.83,z),r=project(1.83,z),top=p.y-H*.88*p.q,t=H*.11*p.q;
        ctx.fillStyle='#3c2619';ctx.fillRect(l.x-W*.035*p.q,top,W*.035*p.q,p.y-top);ctx.fillRect(r.x,top,W*.035*p.q,p.y-top);
        ctx.fillStyle='#ac823b';ctx.fillRect(l.x-W*.04*p.q,top,r.x-l.x+W*.08*p.q,t);
        ctx.fillStyle='#241b14';ctx.fillRect(l.x,top+t*.17,r.x-l.x,t*.66);
        label(ctx,title,p.x,top+t*.5,Math.max(5,H*.035*p.q),'#ead19a');
    }
}

export function paint(ctx,run,{time=0,reducedMotion=false,flash=0}={}){
    const W=ctx.canvas.width,H=ctx.canvas.height;
    const sway=reducedMotion?0:Math.sin(run.d*.045)*W*.003;
    const horizon=H*.29,ground=H*.89,centre=W*.5+sway-run.x*W*.016;
    const gold='#b89553';
    const project=(lane,z)=>{const q=1/(1+Math.max(-2,z)*.037);return {x:centre+lane*W*.23*q,y:horizon+(ground-horizon)*q,q}};
    ctx.imageSmoothingEnabled=false;ctx.fillStyle='#101610';ctx.fillRect(0,0,W,H);
    drawCorridor(ctx,run,W,H,centre,horizon,ground);
    architecture(ctx,run,project,W,H,time,reducedMotion);
    // The destination is an actual office door emerging through the corridor.
    const toDoor=COURSE_LENGTH-run.d,door=project(0,Math.max(0,toDoor));
    if(toDoor<250){
        sprite(ctx,'door',door.x,door.y,H*.87*door.q,W*.68*door.q);
        label(ctx,'PRIME MINISTER',door.x,door.y-H*.81*door.q,Math.max(6,H*.038*door.q));
        if(toDoor<80){ctx.fillStyle='rgba(255,213,126,.14)';ctx.fillRect(door.x-W*.2*door.q,door.y-H*.66*door.q,W*.4*door.q,H*.66*door.q)}
    }
    const visible=run.rows.filter(row=>row.at-run.d>-6&&row.at-run.d<260).reverse();
    for(const row of visible){
        const z=row.at-run.d;
        if(run.assisted && z>7){
            const p=project(row.safe,z),s=W*.045*p.q;
            poly(ctx,[[p.x,p.y-s],[p.x-s,p.y+s*.3],[p.x-s*.35,p.y+s*.3],[p.x-s*.35,p.y+s],[p.x+s*.35,p.y+s],[p.x+s*.35,p.y+s*.3],[p.x+s,p.y+s*.3]],'#f4d47b');
        }
        for(const obstacle of row.obstacles){
            const p=project(obstacle.lane,z),width=W*.215*p.q;
            if(obstacle.type==='gap'){
                const back=project(obstacle.lane,z+7),front=project(obstacle.lane,z-4);
                poly(ctx,[[back.x-width*.38,back.y],[back.x+width*.38,back.y],[front.x+width*.53,front.y],[front.x-width*.53,front.y]],'#100f14','#d99c57',Math.max(1,3*p.q));
                ctx.fillStyle='#07080b';ctx.fillRect(p.x-width*.3,p.y,width*.6,Math.max(2,H*.02*p.q));
            }else{
                const height=H*({crate:.1,cart:.39,beam:.39}[obstacle.type])*p.q;
                if(!sprite(ctx,obstacle.type,p.x,p.y,height,width)){
                    ctx.fillStyle=obstacle.type==='crate'?'#9b7342':'#343e4a';
                    if(obstacle.type==='beam'){
                        ctx.fillRect(p.x-width*.5,p.y-height,width,height*.25);
                        ctx.fillRect(p.x-width*.5,p.y-height,width*.06,height);ctx.fillRect(p.x+width*.44,p.y-height,width*.06,height);
                    }else ctx.fillRect(p.x-width*.43,p.y-height,width*.86,height);
                    ctx.fillStyle='#edbf5c';ctx.fillRect(p.x-width*.42,p.y-height+height*.18,width*.84,Math.max(3,8*p.q));
                }
            }
            if(z>15&&z<105){
                const hint={crate:'JUMP',gap:'JUMP',beam:'SLIDE',cart:'SWITCH'}[obstacle.type];
                label(ctx,hint,p.x,p.y-H*.45*p.q,Math.max(10,H*.041*p.q),obstacle.type==='beam'?'#e7d2a6':'#ffe19a');
            }
        }
        if(!run.resolved.has(row.id)&&z>0){
            const p=project(row.tokenLane,z),s=H*.033*p.q;
            if(row.token==='coffee'){
                ctx.fillStyle='#f9e3b2';ctx.fillRect(p.x-s*.45,p.y-H*.24*p.q,s*.9,s);
                ctx.strokeStyle='#e7bb67';ctx.lineWidth=Math.max(1,2*p.q);ctx.strokeRect(p.x+s*.45,p.y-H*.24*p.q+s*.2,s*.3,s*.5);
            }else{
                poly(ctx,[[p.x,p.y-H*.15*p.q-s],[p.x+s,p.y-H*.15*p.q],[p.x,p.y-H*.15*p.q+s],[p.x-s,p.y-H*.15*p.q]],'#d6ad50');
            }
        }
    }
    // Paper flecks and boot dust stay away from the central obstacle silhouettes.
    if(!reducedMotion && run.phase==='running'){
        for(let i=0;i<12;i++){
            const t=(time*.31+i*.173)%1,side=i%2?-1:1;
            const x=centre+side*W*(.33+t*.2),y=H*(.22+t*.65);
            ctx.fillStyle=i%3?'rgba(207,185,138,.4)':'rgba(228,215,177,.55)';
            ctx.fillRect(Math.round(x+Math.sin(time*2+i)*5),Math.round(y),2+i%3,1+i%2);
        }
    }
    const runner=project(run.x,0),height=Math.min(H*.32,W*.21);
    const airborne=jumpHeight(run)*H*.11;
    const bob=!reducedMotion&&!run.action&&run.phase==='running'?Math.sin(time*16)*H*.004:0;
    ctx.fillStyle='rgba(10,8,7,.55)';ctx.beginPath();ctx.ellipse(runner.x,ground+3,height*.32,height*.075,0,0,Math.PI*2);ctx.fill();
    const key=run.action==='slide'?'slide':run.action==='jump'?'jump':Math.floor(time*7)%2?'run1':'run2';
    const drawH=height*(key==='slide'?.42:key==='jump'?.92:1);
    if(!reducedMotion && run.phase==='running' && !run.action){ctx.fillStyle='rgba(189,151,98,.24)';for(let k=0;k<5;k++){const f=(time*3+k*.23)%1;ctx.fillRect(runner.x+(k-2)*5,ground+f*H*.025,2+f*3,2)}}
    const lean=!reducedMotion?(run.lane-run.x)*.09:0;
    ctx.save();ctx.translate(runner.x,ground-airborne+bob);ctx.rotate(lean);
    if(!sprite(ctx,key,0,0,drawH,height*(key==='slide'?1.5:1.1)))fallbackPerson(ctx,0,0,drawH);
    ctx.restore();
    // Pursuers appear in peripheral vision as the pressure rises.
    if(run.gap<32){
        const pressure=(32-run.gap)/32,guardH=H*(.16+pressure*.3);
        for(const side of [-1,1]){
            const gx=centre+side*W*(.42-pressure*.05),gy=H+guardH*.25;
            ctx.globalAlpha=.7+pressure*.3;
            if(!sprite(ctx,'guard',gx,gy,guardH,W*.23))fallbackPerson(ctx,gx,gy,guardH,true);
        }
        ctx.globalAlpha=1;
    }
    if(run.boost>0&&!reducedMotion){
        ctx.strokeStyle='rgba(237,199,116,.32)';ctx.lineWidth=2;
        for(let i=0;i<8;i++){const side=i%2?-1:1,yy=H*(.1+(i*.13)%1);ctx.beginPath();ctx.moveTo(centre+side*W*.38,yy);ctx.lineTo(centre+side*W*.5,yy+H*.08);ctx.stroke()}
    }
    if(flash>0){ctx.fillStyle=`rgba(188,37,35,${Math.min(.18,flash*.3)})`;ctx.fillRect(0,0,W,H)}
    const shade=ctx.createLinearGradient(0,0,0,H);shade.addColorStop(0,'rgba(0,0,0,.25)');shade.addColorStop(.24,'rgba(0,0,0,0)');shade.addColorStop(1,'rgba(0,0,0,.08)');ctx.fillStyle=shade;ctx.fillRect(0,0,W,H);
}
