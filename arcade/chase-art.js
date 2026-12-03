/* Parliament corridor renderer. World rules live in chase-model.mjs. */
import {COURSE_LENGTH, jumpHeight} from './chase-model.mjs';

const SOURCES={
    run1:'chase-vran-run1',run2:'chase-vran-run2',jump:'chase-vran-jump',slide:'chase-vran-slide',
    guard:'chase-guard',crate:'chase-crate',cart:'chase-barrier',beam:'chase-beam',door:'chase-door',hall:'chase-hall'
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

export function paint(ctx,run,{time=0,reducedMotion=false,flash=0}={}){
    const W=ctx.canvas.width,H=ctx.canvas.height;
    const horizon=H*.25,ground=H*.91,centre=W*.5;
    const section=Math.min(2,Math.floor(run.d/600));
    const palettes=[['#152b24','#514032','#a17e44','#602630'],['#182d3b','#354452','#b69a68','#253e57'],['#291b26','#5d3c37','#d5a657','#6a2330']];
    const [ceiling,wall,gold,carpet]=palettes[section];
    const project=(lane,z)=>{const q=1/(1+Math.max(-2,z)*.037);return {x:centre+lane*W*.25*q,y:horizon+(ground-horizon)*q,q}};
    ctx.imageSmoothingEnabled=false;
    ctx.fillStyle=ceiling;ctx.fillRect(0,0,W,H);
    const hall=chaseArt.images.hall;
    if(hall){
        const ratio=Math.max(W/hall.naturalWidth,H/hall.naturalHeight);
        ctx.drawImage(hall,(W-hall.naturalWidth*ratio)/2,(H-hall.naturalHeight*ratio)/2,hall.naturalWidth*ratio,hall.naturalHeight*ratio);
        ctx.fillStyle=section===1?'rgba(13,33,48,.23)':'rgba(24,16,12,.18)';ctx.fillRect(0,0,W,H);
    }else{
        poly(ctx,[[0,0],[centre,horizon],[0,H]],wall);
        poly(ctx,[[W,0],[centre,horizon],[W,H]],wall);
    }
    poly(ctx,[[centre,horizon],[0,H],[W,H]],'#776b55');
    const left=project(-1.6,-2),right=project(1.6,-2);
    poly(ctx,[[centre,horizon],[left.x,H],[right.x,H]],carpet);
    // Continuous perspective lines make the three lanes readable, even without artwork.
    for(const lane of [-1.5,-.5,.5,1.5]){
        const end=project(lane,-2);ctx.strokeStyle=gold;ctx.lineWidth=lane===-.5||lane===.5?W*.002:W*.006;
        ctx.beginPath();ctx.moveTo(centre,horizon);ctx.lineTo(end.x,H);ctx.stroke();
    }
    // Passing floor seams, columns and lit signs give genuine forward motion.
    const offset=run.d%36;
    for(let n=10;n>=0;n--){
        const z=n*36-offset;if(z<1)continue;
        const l=project(-1.68,z),r=project(1.68,z),pillarH=H*.92*l.q;
        ctx.strokeStyle=`rgba(224,195,139,${.18+l.q*.2})`;ctx.lineWidth=Math.max(1,l.q*3);
        ctx.beginPath();ctx.moveTo(l.x,l.y);ctx.lineTo(r.x,r.y);ctx.stroke();
        for(const side of [-1,1]){
            const p=project(side*1.72,z),pw=Math.max(2,W*.036*p.q);
            ctx.fillStyle=wall;ctx.fillRect(p.x-pw/2,p.y-pillarH,pw,pillarH);
            ctx.fillStyle=gold;ctx.fillRect(p.x-pw/2,p.y-pillarH,pw*.19,pillarH);
            ctx.fillRect(p.x-pw*.66,p.y-pillarH,pw*1.32,pw*.32);
            if(n%2===0){ctx.fillStyle='#f0ca75';ctx.fillRect(p.x-pw*.18,p.y-pillarH*.55,pw*.36,pw*.65)}
        }
    }
    const door=project(0,Math.max(0,COURSE_LENGTH-run.d));
    if(COURSE_LENGTH-run.d<230){
        if(!sprite(ctx,'door',door.x,door.y,H*.85*door.q,W*.67*door.q)){
            ctx.fillStyle='#332923';ctx.fillRect(door.x-W*.28*door.q,door.y-H*.75*door.q,W*.56*door.q,H*.75*door.q);
            ctx.strokeStyle=gold;ctx.lineWidth=5*door.q;ctx.strokeRect(door.x-W*.28*door.q,door.y-H*.75*door.q,W*.56*door.q,H*.75*door.q);
        }
        label(ctx,'PRIME MINISTER',door.x,door.y-H*.72*door.q,H*.042*door.q);
    }
    const visible=run.rows.filter(row=>row.at-run.d>-6&&row.at-run.d<260).reverse();
    for(const row of visible){
        const z=row.at-run.d;
        if(run.assisted && z>7){
            const p=project(row.safe,z),s=W*.045*p.q;
            poly(ctx,[[p.x,p.y-s],[p.x-s,p.y+s*.3],[p.x-s*.35,p.y+s*.3],[p.x-s*.35,p.y+s],[p.x+s*.35,p.y+s],[p.x+s*.35,p.y+s*.3],[p.x+s,p.y+s*.3]],'#83efbe');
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
                label(ctx,hint,p.x,p.y-H*.45*p.q,Math.max(10,H*.041*p.q),obstacle.type==='beam'?'#b9dfff':'#ffe19a');
            }
        }
        if(!run.resolved.has(row.id)&&z>0){
            const p=project(row.tokenLane,z),s=H*.033*p.q;
            if(row.token==='coffee'){
                ctx.fillStyle='#f9e3b2';ctx.fillRect(p.x-s*.45,p.y-H*.24*p.q,s*.9,s);
                ctx.strokeStyle='#e7bb67';ctx.lineWidth=Math.max(1,2*p.q);ctx.strokeRect(p.x+s*.45,p.y-H*.24*p.q+s*.2,s*.3,s*.5);
            }else{
                poly(ctx,[[p.x,p.y-H*.15*p.q-s],[p.x+s,p.y-H*.15*p.q],[p.x,p.y-H*.15*p.q+s],[p.x-s,p.y-H*.15*p.q]],'#8ce5c5');
            }
        }
    }
    const runner=project(run.x,0),height=Math.min(H*.31,W*.19);
    const airborne=jumpHeight(run)*H*.11;
    const bob=!reducedMotion&&!run.action&&run.phase==='running'?Math.sin(time*16)*H*.004:0;
    ctx.fillStyle='rgba(10,8,7,.38)';ctx.beginPath();ctx.ellipse(runner.x,ground+3,height*.32,height*.075,0,0,Math.PI*2);ctx.fill();
    const key=run.action==='slide'?'slide':run.action==='jump'?'jump':Math.floor(time*7)%2?'run1':'run2';
    const drawH=height*(key==='slide'?.42:key==='jump'?.92:1);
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
        ctx.strokeStyle='rgba(122,243,210,.38)';ctx.lineWidth=2;
        for(let i=0;i<8;i++){const side=i%2?-1:1,yy=H*(.1+(i*.13)%1);ctx.beginPath();ctx.moveTo(centre+side*W*.38,yy);ctx.lineTo(centre+side*W*.5,yy+H*.08);ctx.stroke()}
    }
    if(flash>0){ctx.fillStyle=`rgba(188,37,35,${Math.min(.18,flash*.3)})`;ctx.fillRect(0,0,W,H)}
    const shade=ctx.createLinearGradient(0,0,0,H);shade.addColorStop(0,'rgba(0,0,0,.25)');shade.addColorStop(.24,'rgba(0,0,0,0)');shade.addColorStop(1,'rgba(0,0,0,.08)');ctx.fillStyle=shade;ctx.fillRect(0,0,W,H);
}
