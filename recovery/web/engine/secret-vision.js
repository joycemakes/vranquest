// Prism Spectacles mirror the current world frame without changing aim or the HUD.
// Copy immediately after the engine renders: its WebGL buffer is not preserved.
'use strict';
(function () {
    let active = false, heartbeat = 0, lastFrame = 0, overlay, ctx, sample, sampleCtx;
    let hooked = false, suspended = false;
    function hide() { if (overlay) overlay.hidden = true; }
    function onPrint(text) {
        if (typeof text !== 'string') return;
        const clean = text.replace(/\x1b\[[0-9;?]*[A-Za-z]|\x1b[78]/g, '');
        const match = /(?:^|[^\w-])VRKPRISM ([01])(?:\s|$)/.exec(clean);
        if (match) {
            active = match[1] === '1'; heartbeat = performance.now();
            if (!active) hide();
        }
        if (/VRKENDING|VRKARCADE (?!close|result)|P6DBG the end:/.test(clean)) {
            active = false; hide();
        }
    }
    function prepare(source) {
        if (overlay) return;
        overlay = document.createElement('canvas');
        overlay.id = 'prismVision'; overlay.hidden = true;
        overlay.setAttribute('aria-hidden', 'true');
        overlay.style.cssText = 'position:absolute;pointer-events:none;z-index:3;';
        source.parentElement.appendChild(overlay);
        ctx = overlay.getContext('2d', {alpha:true});
        sample = document.createElement('canvas');
        sampleCtx = sample.getContext('2d', {alpha:false});
    }
    function render() {
        const now = performance.now();
        if (!active || suspended || document.hidden || now-heartbeat > 1600 || document.querySelector('#canvasDiv iframe')) {
            hide(); return;
        }
        if (now-lastFrame < 50) return; // A capped 20 fps effect avoids a second full-rate renderer.
        lastFrame = now;
        const source = document.getElementById('canvas');
        if (!source || !source.width || !source.height) return;
        prepare(source);
        if (!ctx || !sampleCtx) { hide(); return; }
        const box = source.getBoundingClientRect(), parent = source.parentElement.getBoundingClientRect();
        // The middle remains usable for aiming. Text along the top and the entire lower HUD stay clear.
        const width = Math.min(800, source.width), height = Math.round(width*source.height/source.width);
        const top = Math.round(height*0.17), bottom = Math.round(height*0.73), viewHeight = bottom-top;
        if (overlay.width !== width || overlay.height !== height) {
            overlay.width = width; overlay.height = height;
            sample.width = width; sample.height = viewHeight;
        }
        overlay.style.left = (box.left-parent.left)+'px'; overlay.style.top = (box.top-parent.top)+'px';
        overlay.style.width = box.width+'px'; overlay.style.height = box.height+'px';
        ctx.clearRect(0,0,width,height);
        try {
            sampleCtx.drawImage(source,0,source.height*0.17,source.width,source.height*0.56,0,0,width,viewHeight);
            ctx.save();
            ctx.beginPath(); ctx.rect(0,top,width,viewHeight); ctx.clip();
            const cx=width/2, cy=(top+bottom)/2, radius=Math.hypot(width,viewHeight), step=Math.PI/4;
            ctx.globalAlpha=0.73;
            for(let i=0;i<8;i++) {
                ctx.save(); ctx.translate(cx,cy); ctx.rotate(i*step);
                ctx.beginPath(); ctx.moveTo(0,0); ctx.lineTo(radius,0);
                ctx.lineTo(radius*Math.cos(step),radius*Math.sin(step)); ctx.closePath(); ctx.clip();
                if(i%2) { ctx.rotate(step); ctx.scale(1,-1); }
                ctx.drawImage(sample,-width/2,-viewHeight/2,width,viewHeight);
                ctx.restore();
            }
            // Static spectral glass, with no flashes or continuously rotating pattern.
            ctx.globalAlpha=0.13;
            const tint=ctx.createLinearGradient(0,0,width,0);
            tint.addColorStop(0,'#68e5ff'); tint.addColorStop(0.5,'#b191ff'); tint.addColorStop(1,'#ffb96a');
            ctx.fillStyle=tint; ctx.fillRect(0,top,width,viewHeight);
            ctx.globalAlpha=1; ctx.globalCompositeOperation='destination-out';
            const clear=ctx.createRadialGradient(cx,cy,width*0.12,cx,cy,width*0.3);
            clear.addColorStop(0,'rgba(0,0,0,1)'); clear.addColorStop(0.65,'rgba(0,0,0,1)'); clear.addColorStop(1,'rgba(0,0,0,0)');
            ctx.fillStyle=clear; ctx.fillRect(0,top,width,viewHeight);
            ctx.restore(); overlay.hidden=false;
        } catch (error) {
            active=false; hide(); console.warn('Prism view unavailable:',error.message);
        }
    }
    function install() {
        if (hooked || !window.Module) return;
        const previous=Module.postMainLoop;
        Module.postMainLoop=function(){if(previous)previous.apply(this,arguments);render();};
        hooked=true;
    }
    // Hide immediately when opening a menu. The next valid gameplay heartbeat restores the effect.
    window.addEventListener('keydown',e=>{
        if(['Escape','KeyP','KeyI','Backquote'].includes(e.code)){active=false;hide();}
    },true);
    window.addEventListener('blur',()=>{suspended=true;hide();});
    window.addEventListener('focus',()=>{suspended=false;});
    document.addEventListener('visibilitychange',()=>{if(document.hidden)hide();});
    window.VrkSecretVision={onPrint,render,install};
    const timer=setInterval(()=>{install();if(hooked)clearInterval(timer);},250);
})();
