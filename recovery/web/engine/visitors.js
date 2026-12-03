// One visit per page load, attached to a returning browser's signed player ID.
(function () {
    'use strict';
    const live = window.top === window.self && ['vranquest.com', 'www.vranquest.com', 'joycemakes.github.io'].includes(location.hostname);
    const api = 'https://vranquest-analytics.chrisgroz.chatgpt.site';
    function post(path, data, token) {
        const controller = new AbortController();
        const timer = setTimeout(() => controller.abort(), 8000);
        const headers = {'Content-Type': 'application/json'};
        if (token) headers.Authorization = 'Bearer ' + token;
        return fetch(api + path, {method: 'POST', headers, body: JSON.stringify(data), credentials: 'omit', keepalive: true, signal: controller.signal}).finally(() => clearTimeout(timer));
    }
    async function collect() {
        let playerToken = '';
        try { playerToken = localStorage.getItem('vrq:playerToken') || ''; } catch (_) {}
        const response = await post('/collect', {playerToken});
        const record = response.ok ? await response.json() : null;
        if (record?.playerToken) { try { localStorage.setItem('vrq:playerToken', record.playerToken); } catch (_) {} }
        return record;
    }
    const visit = live ? (navigator.locks ? navigator.locks.request('vrq-player-identity', collect) : collect()).catch(() => null) : Promise.resolve(null);
    let begin;
    window.VrkVisitor = {ready: new Promise(resolve => { begin = resolve; }), record: visit};
    const gate = document.createElement('section');
    gate.id = 'vrkNameGate';
    gate.setAttribute('role', 'dialog');
    gate.setAttribute('aria-modal', 'true');
    gate.setAttribute('aria-labelledby', 'vrkNameTitle');
    gate.innerHTML = '<form class="entry-arcade" autocomplete="off" novalidate><button type="submit" class="entry-portrait-button" aria-label="Begin game"><img class="entry-portrait" src="arcade/art/VPVRAN.png" alt="Vran" draggable="false"></button><label id="vrkNameTitle" for="vrkPlayerName">ENTER YOUR NAME HERE</label><div class="entry-input-wrap"><div class="entry-letters" aria-hidden="true"></div><input id="vrkPlayerName" type="text" autocomplete="off" autocapitalize="off" autocorrect="off" spellcheck="false" maxlength="60" enterkeyhint="go" aria-labelledby="vrkNameTitle"></div></form>';
    document.body.appendChild(gate);
    const input = gate.querySelector('input');
    gate.addEventListener('keydown', e => {
        e.stopPropagation();
        if (e.key === 'Enter' && !e.isComposing) { e.preventDefault(); gate.querySelector('form').requestSubmit(); }
        if (e.key === 'Tab') { const controls=[input,gate.querySelector('button')]; const next=(controls.indexOf(document.activeElement)+(e.shiftKey ? -1 : 1)+2)%2; controls[next].focus(); e.preventDefault(); }
    });
    let submitted = false;
    function arcadeSound() {
        if (new URLSearchParams(location.search).get('silent') === '1') return;
        try {
            const Audio = window.AudioContext || window.webkitAudioContext;
            if (!Audio) return;
            const ctx = new Audio();
            ctx.resume();
            const start = ctx.currentTime;
            [[0, 523.25, .07], [.075, 783.99, .07], [.15, 1046.5, .1], [.26, 1567.98, .19]].forEach(([offset, frequency, duration]) => {
                const oscillator = ctx.createOscillator(), gain = ctx.createGain();
                oscillator.type = 'square'; oscillator.frequency.value = frequency;
                gain.gain.setValueAtTime(0, start + offset);
                gain.gain.linearRampToValueAtTime(.035, start + offset + .008);
                gain.gain.exponentialRampToValueAtTime(.001, start + offset + duration);
                oscillator.connect(gain); gain.connect(ctx.destination);
                oscillator.start(start + offset); oscillator.stop(start + offset + duration + .02);
            });
            setTimeout(() => ctx.close().catch(() => {}), 800);
        } catch (_) { /* Sound support never blocks entry. */ }
    }
    gate.querySelector('form').addEventListener('submit', function (event) {
        event.preventDefault();
        if (submitted) return;
        const name = input.value.replace(/[\u0000-\u001f\u007f]/g, '').trim().slice(0, 60);
        if (!name) { input.focus(); paintLetters(true); return; }
        submitted = true;
        visit.then(record => record && post('/name', {name}, record.token)).catch(() => {});
        arcadeSound();
        gate.querySelector('form').classList.add('accepted');
        input.disabled = true;
        setTimeout(() => { document.removeEventListener('selectionchange', selectionChanged); window.removeEventListener('resize', selectionChanged); gate.remove(); document.getElementById('canvas')?.focus(); begin(); }, 580);
    });
    const letters = gate.querySelector('.entry-letters');
    function paintLetters(typed) {
        const chars = Array.from(input.value);
        const caret = Array.from(input.value.slice(0, input.selectionStart ?? input.value.length)).length;
        const selectedEnd = Array.from(input.value.slice(0, input.selectionEnd ?? input.value.length)).length;
        const capacity = window.innerWidth < 540 ? 10 : 16;
        const first = Math.max(0, caret - capacity + 1);
        const end = Math.min(Math.max(chars.length + 1, 1), first + capacity);
        letters.replaceChildren();
        for (let i = first; i < end; i++) {
            const glyph = document.createElement('span');
            glyph.className = 'entry-glyph';
            glyph.textContent = chars[i] || ' ';
            if (i === caret) glyph.classList.add('entry-cursor');
            if (i >= caret && i < selectedEnd) glyph.classList.add('entry-selected');
            if (typed && i === Math.max(0, caret - 1)) glyph.classList.add('entry-typed');
            letters.appendChild(glyph);
        }
    }
    function selectionChanged() { if (document.activeElement === input) paintLetters(false); }
    input.addEventListener('input', () => paintLetters(true));
    input.addEventListener('keyup', () => paintLetters(false));
    input.addEventListener('click', () => paintLetters(false));
    input.addEventListener('focus', () => paintLetters(false));
    document.addEventListener('selectionchange', selectionChanged);
    window.addEventListener('resize', selectionChanged);
    input.focus();
    paintLetters(false);
}());
