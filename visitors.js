// One visit per page load, followed by the player name. No play-time tracking.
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
    const visit = live ? post('/collect', {}).then(r => r.ok ? r.json() : null).catch(() => null) : Promise.resolve(null);
    let begin;
    window.VrkVisitor = {ready: new Promise(resolve => { begin = resolve; })};
    const style = document.createElement('link');
    style.rel = 'stylesheet'; style.href = 'visitor-entry.css?v=20261203'; document.head.appendChild(style);
    const gate = document.createElement('section');
    gate.id = 'vrkNameGate';
    gate.setAttribute('role', 'dialog');
    gate.setAttribute('aria-modal', 'true');
    gate.setAttribute('aria-labelledby', 'vrkNameTitle');
    gate.innerHTML = '<form class="entry-cabinet"><div class="entry-body"><div class="entry-top"><span>NEW GAME</span><span class="entry-player">PLAYER 01</span></div><h1 id="vrkNameTitle" class="entry-title">VRANQUEST</h1><p class="entry-subtitle">ENTER THE QUEST</p><div class="entry-card"><img class="entry-portrait" src="arcade/art/VPVRAN.png" alt="Vran"><div><strong>A NEW PLAYER<br>APPROACHES</strong><span>YOUR NAME GOES HERE.<br>YOUR QUEST STARTS NOW.</span></div></div><label for="vrkPlayerName">ENTER YOUR NAME</label><div class="entry-input-wrap"><input id="vrkPlayerName" name="playerName" type="text" autocomplete="nickname" maxlength="60" required placeholder="NAME OR NICKNAME" aria-describedby="vrkEntryHint"></div><div class="entry-meter"><span>LETTERS REGISTERED</span><output class="entry-number" aria-hidden="true">00</output></div><button type="submit">PRESS ENTER TO BEGIN</button><p id="vrkEntryHint" class="entry-key">TYPE YOUR NAME. HIT ENTER.</p></div></form>';
    document.body.appendChild(gate);
    const input = gate.querySelector('input');
    gate.addEventListener('keydown', e => {
        e.stopPropagation();
        if (e.key === 'Enter') { e.preventDefault(); gate.querySelector('form').requestSubmit(); }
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
        if (!name) { input.setCustomValidity('Enter a name or nickname.'); input.reportValidity(); return; }
        submitted = true;
        visit.then(record => record && post('/name', {name}, record.token)).catch(() => {});
        arcadeSound();
        gate.querySelector('.entry-player').textContent = 'READY';
        gate.querySelector('button').textContent = 'PLAYER REGISTERED';
        gate.querySelector('form').classList.add('accepted');
        input.disabled = true;
        setTimeout(() => { gate.remove(); document.getElementById('canvas')?.focus(); begin(); }, 580);
    });
    input.addEventListener('input', () => {
        input.setCustomValidity('');
        const number = gate.querySelector('.entry-number');
        number.textContent = String(input.value.trim().length).padStart(2, '0');
        number.classList.remove('tick'); void number.offsetWidth; number.classList.add('tick');
    });
    input.focus();
}());
