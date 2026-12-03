(function () {
    'use strict';
    const api = 'https://vranquest-analytics.chrisgroz.chatgpt.site';
    const pageMaps = ['MAP01','MAP02','MAP09','MAP10','MAP03','MAP04','MAP12','MAP11','MAP05','MAP06','MAP07','MAP08'];
    function saved(key) { try { return localStorage.getItem(key) || ''; } catch (_) { return ''; } }
    let done = saved('vranak:vrk_done'), diary = saved('vranak:vrk_diary');
    let assisted = saved('vrq:assisted') === '1';
    let elapsedMs = 0, focusedMs = 0, playMs = 0, seq = 0, token = '';
    let lastTick = performance.now(), lastInput = lastTick, lastEngine = -Infinity, playing = false, map = '';
    let engineSeen = false, levelSeen = false, startupError = '';
    let focused = !document.hidden && document.hasFocus();
    let sending = false, lastSent = -Infinity;
    function miniGameOpen() { return !!document.querySelector('iframe[title="mini-game"]'); }
    function currentStatus(now = performance.now()) {
        if (!focused) return 'background';
        if (miniGameOpen()) return 'playing';
        if (!engineSeen) return 'loading';
        if (now - lastEngine >= 3500) return 'stalled';
        if (!map) return 'title';
        return playing && now - lastInput < 90000 ? 'playing' : 'paused';
    }
    // Only fixed categories leave the browser. Exception messages, URLs and local paths do not.
    function failureCategory(message, fallback = '') {
        const text = typeof message === 'string' ? message.slice(0, 1500) : '';
        if (!/error|fail|aborted|abort\(|out of memory|out of bounds|cannot|unreachable|context lost|could not|null function/i.test(text)) return fallback;
        if (/out of memory|cannot enlarge memory|allocation failed/i.test(text)) return 'Out of memory';
        if (/webgl|graphics context|context lost/i.test(text)) return 'WebGL graphics failed';
        if (/WebAssembly|wasm|memory access out of bounds|null function|RuntimeError.*unreachable/i.test(text)) return 'WebAssembly runtime failed';
        if (/Script error,/i.test(text)) return 'Game script error';
        if (/VM execution aborted|Aborted\(|abort\(|ENGINE ABORT|Execution could not continue|I_FatalError|I_Error|fatal error/i.test(text)) return 'Game engine stopped';
        if (/failed to fetch|NetworkError|network request|download|HTTP [45][0-9]{2}/i.test(text)) return 'Game data could not download';
        return fallback;
    }
    function recordFailure(category) {
        if (!category || startupError) return false;
        startupError = category;
        return true;
    }
    function startupStatus() {
        if (engineSeen || startupError) return;
        const message = document.getElementById?.('status')?.textContent || '';
        if (/^\s*Error:/i.test(message)) recordFailure(failureCategory(message, 'Game data could not download'));
    }
    function tick() {
        const now = performance.now(), delta = Math.max(0, now - lastTick);
        startupStatus();
        elapsedMs += delta;
        // A suspended laptop must not accumulate hours of focused play on wake.
        const awake = Math.min(delta, 3000);
        if (focused) {
            focusedMs += awake;
            if (currentStatus(now) === 'playing') playMs += awake;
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
        return {seq, elapsedMs:Math.floor(elapsedMs), focusedMs:Math.floor(focusedMs), playMs:Math.floor(playMs),
            map,assisted,levels:levels(),status:currentStatus(),startupError,engineSeen};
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
            engineSeen = true;
            // The idle allowance begins with the level, not with a potentially slow asset download.
            if (map && !levelSeen) {levelSeen=true;lastInput=lastEngine;}
            if (state[3]==='1') {assisted=true;try {localStorage.setItem('vrq:assisted','1');}catch(_) {}}
        }
        if (recordFailure(failureCategory(text))) void flush();
        const progress = /VRKPERSIST (vrk_done|vrk_diary)=([A-Za-z0-9_,]*)/.exec(text);
        if (progress) {if(progress[1]==='vrk_done')done=progress[2];else diary=progress[2];void flush();}
    }
    function focusChanged() {tick();focused=!document.hidden&&document.hasFocus();void flush(true);}
    window.addEventListener('focus',focusChanged);window.addEventListener('blur',focusChanged);
    document.addEventListener('visibilitychange',focusChanged);
    for (const event of ['keydown','pointerdown','pointermove','mousedown','mousemove','wheel','touchstart'])
        window.addEventListener(event,()=>{lastInput=performance.now();},{passive:true,capture:true});
    const engineScripts = new Set(['gzdoom.js','script.js','settings.js','campaign.js','mods.js','secret-vision.js','bridge.js']);
    const scriptName = source => typeof source === 'string' ? source.split(/[?#]/)[0].split(/[\\/]/).pop() : '';
    window.addEventListener('error', event => {
        let category = '';
        if (event.target?.tagName) {
            if (event.target.tagName === 'SCRIPT' && engineScripts.has(scriptName(event.target.src))) category = 'Engine script failed to load';
        } else if (!event.filename || engineScripts.has(scriptName(event.filename))) {
            category = failureCategory(event.message, engineSeen ? '' : 'JavaScript startup error');
        }
        if (recordFailure(category)) void flush();
    }, true);
    window.addEventListener('unhandledrejection', event => {
        const reason = typeof event.reason === 'string' ? event.reason : event.reason?.message;
        if (/pointer lock|fullscreen|user gesture/i.test(reason || '')) return;
        if (recordFailure(failureCategory(reason, engineSeen ? '' : 'Unexpected startup promise rejection'))) void flush();
    });
    window.addEventListener('pagehide',()=>{void flush(true);});
    setInterval(tick,1000);setInterval(()=>{void flush();},15000);
    window.VrkMetrics = {observe};
    window.VrkVisitor?.record.then(record=>{token=record?.token||'';void flush();});
}());
