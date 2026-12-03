(function () {
    'use strict';
    const api = 'https://vranquest-analytics.chrisgroz.chatgpt.site';
    const pageMaps = ['MAP01','MAP02','MAP09','MAP10','MAP03','MAP04','MAP12','MAP11','MAP05','MAP06','MAP07','MAP08'];
    function saved(key) { try { return localStorage.getItem(key) || ''; } catch (_) { return ''; } }
    let done = saved('vranak:vrk_done'), diary = saved('vranak:vrk_diary');
    let assisted = saved('vrq:assisted') === '1';
    let elapsedMs = 0, focusedMs = 0, playMs = 0, seq = 0, token = '';
    let lastTick = performance.now(), lastInput = lastTick, lastEngine = -Infinity, playing = false, map = '';
    let focused = !document.hidden && document.hasFocus();
    let sending = false, lastSent = -Infinity;
    function tick() {
        const now = performance.now(), delta = Math.max(0, now - lastTick);
        elapsedMs += delta;
        // A suspended laptop must not accumulate hours of focused play on wake.
        const awake = Math.min(delta, 3000);
        if (focused) {
            focusedMs += awake;
            const miniGame = !!document.querySelector('iframe[title="mini-game"]');
            if (miniGame || (playing && now - lastEngine < 3500 && now - lastInput < 90000)) playMs += awake;
        }
        lastTick = now;
    }
    function levels() {
        const completed = new Set(done.split(','));
        const scores = new Map();
        for (const entry of diary.split(',')) {
            const match = /^([a-l])\d+_(\d+)_\d+_\d+$/.exec(entry);
            if (match) scores.set(pageMaps[match[1].charCodeAt(0)-97], Number(match[2]));
        }
        return pageMaps.filter(id => id !== 'MAP12' && completed.has(id)).map(id => ({map:id,score:scores.get(id)||0}));
    }
    function snapshot() {
        return {seq, elapsedMs:Math.floor(elapsedMs), focusedMs:Math.floor(focusedMs), playMs:Math.floor(playMs),map,assisted,levels:levels()};
    }
    async function flush(final = false) {
        tick();
        if (!token || (!final && (sending || performance.now()-lastSent < 5000))) return;
        seq++;lastSent = performance.now();sending = true;
        const controller = new AbortController(), timer = setTimeout(() => controller.abort(), 8000);
        try {
            await fetch(api+'/activity',{method:'POST',headers:{'Content-Type':'application/json',Authorization:'Bearer '+token},
                body:JSON.stringify(snapshot()),credentials:'omit',keepalive:true,signal:controller.signal});
        } catch (_) { /* The next cumulative heartbeat includes any unsent time. */ }
        finally {clearTimeout(timer);sending = false;}
    }
    function observe(text) {
        if (typeof text !== 'string') return;
        const state = /VRKANALYTICS map=(MAP\d{2}|NONE) playing=([01]) assisted=([01])/.exec(text);
        if (state) {
            tick();map=state[1]==='NONE'?'':state[1];playing=state[2]==='1';lastEngine=performance.now();
            if (state[3]==='1') {assisted=true;try {localStorage.setItem('vrq:assisted','1');}catch(_) {}}
        }
        const progress = /VRKPERSIST (vrk_done|vrk_diary)=([A-Za-z0-9_,]*)/.exec(text);
        if (progress) {if(progress[1]==='vrk_done')done=progress[2];else diary=progress[2];void flush();}
    }
    function focusChanged() {tick();focused=!document.hidden&&document.hasFocus();void flush(true);}
    window.addEventListener('focus',focusChanged);window.addEventListener('blur',focusChanged);
    document.addEventListener('visibilitychange',focusChanged);
    for (const event of ['keydown','pointerdown','pointermove','wheel','touchstart'])
        window.addEventListener(event,()=>{lastInput=performance.now();},{passive:true,capture:true});
    window.addEventListener('pagehide',()=>{void flush(true);});
    setInterval(tick,1000);setInterval(()=>{void flush();},15000);
    window.VrkMetrics = {observe};
    window.VrkVisitor?.record.then(record=>{token=record?.token||'';void flush();});
}());
