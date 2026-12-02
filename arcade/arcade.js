/* The game pages share the HUD, difficulty, wall clock and engine result contract. */
'use strict';
const Arcade = (() => {
    const params = new URLSearchParams(location.search);
    const game = document.body.dataset.game;
    const options = {
        beam: ['Aim the beam','Drag to putt','Left / right aim. Space putts.'],
        bear: ['The bear on top','Hold to rise','Mouse or Space. Release to drop.'],
        paws: ['Catch the paws','Slide the staff','Mouse or left / right arrows.']
    };
    const [title, control, help] = options[game];
    const main = document.querySelector('main');
    main.innerHTML = '<header><h1></h1><time aria-label="Seconds remaining"></time></header>' +
        '<div class="middle"><section class="field" aria-label="Play area" tabindex="0"></section>' +
        '<aside><img class="portrait" alt=""><h2 class="subject"></h2><p class="counter"></p><p class="note"></p></aside></div>' +
        '<footer><strong class="control"></strong><p class="help"></p><button hidden type="button">Play again</button></footer>' +
        '<div class="loading">Loading artwork…</div>';
    main.querySelector('h1').textContent=title;
    main.querySelector('.control').textContent=control;
    main.querySelector('.help').textContent=help;
    const field=main.querySelector('.field'), button=main.querySelector('button');
    const put=(selector,value)=>{
        const node=main.querySelector(selector);
        if(node.textContent!==String(value)) node.textContent=value;
    };
    const intParam=(key,def,min,max)=>{
        const value=params.get(key);
        return value && /^-?\d+$/.test(value)?Math.min(max,Math.max(min,Number(value))):def;
    };
    const skill=intParam('skill',2,1,5);
    let deadline=0, started=0, interval=0, ended=false, replayAt=Infinity, currentArt='';
    function seconds(){return started ? Math.max(0,(performance.now()-started)/1000) : 0;}
    function art(file,label) {
        if(file!==currentArt){currentArt=file;main.querySelector('.portrait').src='art/'+file+'.webp';}
        main.querySelector('.portrait').alt=label;put('.subject',label);
    }
    function ready(duration,onTimeout){
        started=performance.now();deadline=started+duration*1000;
        main.querySelector('.loading').hidden=true;main.dataset.state='playing';
        const clock=()=>{
            if(ended)return;
            const remaining=Math.max(0,Math.ceil((deadline-performance.now())/1000));
            put('time',remaining+'s');
            if(!remaining)onTimeout();
        };
        clock();interval=setInterval(clock,125);
    }
    function finish(fields,title,caption){
        if(ended)return;
        ended=true;clearInterval(interval);main.dataset.state='finished';
        const msg={game,...fields};window.vrqResult=msg;
        window.parent.postMessage({type:'vrq-minigame',...msg},'*');
        put('.subject',title);put('.note',caption || '');put('.control','Round complete');
        put('.help',window===window.parent?'':'Returning to the game…');
        if(window===window.parent){
            replayAt=performance.now()+1500;
            setTimeout(()=>{button.hidden=false;},1500);
        }
    }
    button.addEventListener('click',()=>{if(performance.now()>=replayAt)location.reload();});
    addEventListener('keydown',e=>{
        if(e.repeat || !ended || performance.now()<replayAt || !['Space','Enter'].includes(e.code))return;
        e.preventDefault();location.reload();
    });
    return {field,params,skill,intParam,seconds,art,ready,finish,counter:s=>put('.counter',s),note:s=>put('.note',s),get ended(){return ended;}};
})();
showEngineVersion=false;
setSoundEnable(false);
soundVolume=0;
touchGamepadEnable=false;
canvasFixedSize=vec2(960,540);

