/* Downhill acceleration, carve angle, friction and airborne motion adapted from
   Frank Force's LittleJS Arcade Skiing (MIT), d9d874adc8e898d31b7d6689c9c25974e191d983. */
'use strict';
const canvas = document.getElementById('slope'), ctx = canvas.getContext('2d');
const hint = document.getElementById('hint'), start = document.getElementById('start');
const distanceLabel = document.getElementById('distance'), progress = document.getElementById('progress');
const replay = document.getElementById('replay'), pauseButton = document.getElementById('pause');
const pausePanel = document.getElementById('paused'), routeLabel = document.getElementById('route');
const pressureLabel = document.getElementById('pressure'), scoreLabel = document.getElementById('score');
const params = new URLSearchParams(location.search);
const routes = {
    training: {
        title: 'The Punany Programme: Keep Your Head', length: 1800, spacing: 48, checkpoint: 360,
        goal: 'the training lodge', person: 'COACH', pressure: false,
        sections: ['Gentle meadow', 'Turning practice', 'Red flag jumps', 'Forest turns', 'Home stretch'],
        intro: 'Jake: Pick a clear line. A/D steers, Space jumps. Follow the gold flags to the lodge.',
        clear: 'Jake: Breathe, then look ahead. Gold flags help you practise a clean line.',
        ending: 'First run complete. Return to Jake for the obstacle course.',
        patterns: [[[0,'rope']], [[-10,'pine']], [[10,'hole']], [[-14,'rope'],[14,'rope']],
            [[0,'pine']], [[-16,'pine']], [[16,'pine']], [[-8,'hole'],[8,'hole']]]
    },
    proving: {
        title: 'The Punany Programme: Under Pressure', length: 2400, spacing: 38, checkpoint: 480,
        goal: 'the breathing clearing', person: 'JAKE', pressure: true,
        sections: ['Twilight trail', 'Slalom woods', 'Jump rhythm', 'The narrow line', 'Quiet clearing'],
        intro: 'Jake: Keep your head at speed. Reach the clearing. Gold flags restore composure.',
        clear: 'Hold a clean line. Gold flags restore composure. Blue signs save your progress.',
        ending: 'Pressure run complete. Return to Jake for the breathing drill.',
        patterns: [[[-10,'pine'],[10,'rope']], [[0,'hole']], [[14,'pine']], [[-8,'rope']],
            [[-14,'pine']], [[0,'rope']], [[-16,'hole'],[8,'hole']], [[16,'pine'],[-8,'pine']]]
    },
    escape: {
        title: 'The Last Run: Catch the Bus', length: 2800, spacing: 34, checkpoint: 560,
        goal: 'the bus', person: 'PUNANY', pressure: true,
        sections: ['The last descent', 'Pine switchbacks', 'Frozen stream', 'Road to the valley', 'The bus stop'],
        intro: 'The bus is downhill and Punany is behind you. Gold flags give you breathing room.',
        clear: 'Keep ahead of Punany. Follow the gold flags towards the bus.',
        ending: 'You catch the bus. Punany misses it. Next stop: the Peninsula.',
        patterns: [[[0,'rope'],[-16,'pine']], [[12,'hole']], [[-10,'pine'],[16,'pine']], [[0,'hole']],
            [[-14,'rope'],[14,'rope']], [[8,'pine']], [[-16,'hole']], [[0,'pine'],[16,'hole']],
            [[-8,'rope']], [[16,'pine']], [[-16,'pine'],[4,'hole']]]
    }
};
const requestedRoute = (params.get('target') || params.get('hole') || 'escape').toLowerCase();
const routeId = Object.prototype.hasOwnProperty.call(routes, requestedRoute) ? requestedRoute : 'escape';
const route = routes[routeId];
const requestedSkill = Number(params.get('skill') || 3);
const skill = Number.isFinite(requestedSkill) ? Math.max(1, Math.min(5, Math.round(requestedSkill))) : 3;
const finishLine = route.length, halfWidth = 19, step = 1 / 60, keys = new Set();

// Reproducible rows with open snow around each checkpoint. Mirroring each section
// changes the line without hiding a trap behind a checkpoint sign or the finish.
function makeCourse(config) {
    const obstacles = [], checkpoints = [], gates = [];
    for (let at = config.checkpoint; at < config.length; at += config.checkpoint) checkpoints.push(at);
    for (let section = 0; section < config.sections.length; section++) {
        const from = section * config.checkpoint, until = Math.min(config.length, from + config.checkpoint);
        let row = 0;
        for (let at = from + 85; at < until - 50; at += config.spacing, row++) {
            const pattern = config.patterns[(row + section * 3) % config.patterns.length];
            const mirror = section % 2 ? -1 : 1;
            for (const [lane, type] of pattern) obstacles.push([at, lane * mirror, type]);
            if (row % 3 === 1) {
                const safe = [-12, 0, 12].filter(lane => pattern.every(([ox, type]) =>
                    Math.abs(lane - ox * mirror) > (type === 'rope' ? 6 : 4)));
                gates.push([at + config.spacing * .5, safe[(section + row) % safe.length]]);
            }
        }
    }
    return {obstacles, checkpoints, gates};
}
const course = makeCourse(route), {obstacles, checkpoints, gates} = course;
const collides = (obstacle, position, height) => Math.abs(obstacle[1] - position) <=
    (obstacle[2] === 'rope' ? 4.8 : 2.9) && (obstacle[2] === 'pine' || height <= .55);

let x = 0, d = 0, vx = 0, vd = 0, angle = 0, z = 0, vz = 0, gap = 30, enemyX = -2;
let checkpoint = 0, catches = 0, contacts = 0, collected = 0, elapsed = 0, sectionIndex = 0;
let artReady = false, started = false, done = false, paused = false, grace = 0, notice = 0, assisted = false;
let mouseAim = null, consumed = new Set(), passedGates = new Set();
const collectedGates = new Set(), tracks = [];
routeLabel.textContent = route.title;
document.title = route.title;
canvas.setAttribute('aria-label', routeId === 'escape' ? 'Vran skis to the bus with Punany in pursuit' :
    'Vran practises skiing with Jake as his coach');
progress.max = finishLine;

function say(line, seconds = 3) { hint.textContent = line; notice = seconds; }
function updateHud() {
    distanceLabel.textContent = Math.ceil(Math.max(0, finishLine - d)) + ' m to ' + route.goal;
    progress.value = d;
    pressureLabel.textContent = routeId === 'training' ? 'Coached run' : assisted ? 'Jake is helping' :
        routeId === 'escape' ? 'Punany: ' + Math.round(gap) + ' m behind' : 'Composure: ' + Math.round(gap / 32 * 100) + '%';
    scoreLabel.textContent = 'Gold flags: ' + collected + '/' + gates.length;
}
function begin() {
    if (started || !artReady || paused || done) return;
    started = true;
    start.hidden = true;
    say(route.intro, 5);
}
function jump() {
    if (paused || done || !artReady) return;
    if (!started) begin();
    if (z === 0) { z = .1; vz = 12; }
}
function clearInput() { keys.clear(); mouseAim = null; }
function setPaused(value) {
    if (done || !artReady) return;
    paused = value;
    clearInput();
    acc = 0;
    pausePanel.hidden = !paused;
    pauseButton.textContent = paused ? 'Resume (P)' : 'Pause (P)';
    pauseButton.setAttribute('aria-pressed', String(paused));
    if (paused) document.getElementById('resume').focus();
    else canvas.focus();
}
function finish() {
    // Neither a failed asset load nor a reset is a completed session.
    if (done || d < finishLine) return;
    done = true;
    clearInput();
    pauseButton.disabled = true;
    document.getElementById('keys').hidden = true;
    say(route.ending + (assisted ? ' Jake helped you through the final stretch.' : ''), 99);
    window.vrqResult = {game: 'ski', route: routeId, result: assisted ? 'fair' : 'good',
        catches, contacts, flags: collected, flagTotal: gates.length, seconds: Math.round(elapsed)};
    if (parent !== window) parent.postMessage({type: 'vrq-minigame', ...window.vrqResult}, location.origin);
    else replay.hidden = false;
}
function catchUp() {
    catches++;
    x = 0; d = checkpoint; vx = 0; vd = 7; angle = 0; z = vz = 0; gap = 30; enemyX = -3; grace = 2;
    tracks.length = 0;
    consumed = new Set(obstacles.map((o, i) => o[0] <= checkpoint ? i : -1).filter(i => i >= 0));
    passedGates = new Set(gates.map((gate, i) => gate[0] <= checkpoint ? i : -1).filter(i => i >= 0));
    if (catches >= 3) assisted = true;
    say(assisted ? 'Jake marks a safer line. Keep skiing: you can finish this run.' : routeId === 'escape' ?
        'Punany catches your coat. You break free at the last blue sign.' :
        'Take a breath. Jake brings you back to the last blue sign to try that section again.', 5);
    updateHud();
}
function tick(dt) {
    if (!started || done || paused) return;
    elapsed += dt;
    grace = Math.max(0, grace - dt); notice -= dt;
    const old = d, oldX = x, oldZ = z;
    let turn = Number(keys.has('right')) - Number(keys.has('left'));
    if (!turn && mouseAim !== null) turn = Math.max(-1, Math.min(1, (mouseAim - x) / 4));
    angle += (turn * 1.12 - angle) * 4 * dt;
    if (z === 0) {
        const downhill = Math.cos(angle), acceleration = 40 * downhill * dt;
        vx = (vx + Math.sin(angle) * acceleration) * .98;
        vd = (vd + downhill * acceleration) * .98;
    } else { vz -= 25 * dt; z = Math.max(0, z + vz * dt); }
    x = Math.max(-halfWidth, Math.min(halfWidth, x + vx * dt)); d += vd * dt;
    if (Math.abs(x) >= halfWidth) vx = 0;
    const pace = routeId === 'escape' ? 23 + skill * .45 : 21 + skill * .4;
    gap = route.pressure ? Math.min(32, gap + (vd - pace) * .075 * dt) : 28;
    enemyX += (x - enemyX) * .85 * dt;
    for (let i = 0; i < obstacles.length; i++) {
        const obstacle = obstacles[i], at = obstacle[0];
        if (old > at || d < at || consumed.has(i)) continue;
        consumed.add(i);
        const fraction = (at - old) / Math.max(.001, d - old);
        if (grace > 0 || !collides(obstacle, oldX + (x - oldX) * fraction, oldZ + (z - oldZ) * fraction)) continue;
        contacts++;
        gap -= assisted ? 2 : 8 + skill;
        vd *= routeId === 'training' ? .74 : .58;
        grace = .7;
        const warning = obstacle[2] === 'pine' ? 'Branches catch your coat. Turn round trees.' :
            obstacle[2] === 'hole' ? 'Deep snow! Jump the next drift or turn round it.' : 'Red cord! Jump or steer round it.';
        say(routeId === 'training' ? 'Jake: ' + warning : warning);
    }
    for (let i = 0; i < gates.length; i++) {
        const [at, lane] = gates[i];
        if (old > at || d < at || passedGates.has(i)) continue;
        passedGates.add(i);
        if (Math.abs(lane - x) <= 4.5 && !collectedGates.has(i)) {
            collectedGates.add(i); collected++; gap = Math.min(32, gap + 5);
            say(routeId === 'training' ? 'Jake: Clean line. Keep looking ahead.' : 'Gold flag. Room to breathe.', 1.6);
        }
    }
    for (const at of checkpoints) {
        if (old < at && d >= at && at > checkpoint) {
            checkpoint = at;
            gap = Math.max(gap, 24);
            say('Blue sign: checkpoint saved. ' + route.sections[Math.floor(at / route.checkpoint)] + ' ahead.', 4);
        }
    }
    if (route.pressure && !assisted && gap <= 5) { catchUp(); return; }
    if (assisted) gap = Math.max(gap, 14);
    sectionIndex = Math.min(route.sections.length - 1, Math.floor(d / route.checkpoint));
    if (d >= finishLine) { d = finishLine; finish(); }
    if (notice <= 0) {
        const next = obstacles.find(o => o[0] > d && o[0] - d < 38 && Math.abs(o[1] - x) < (o[2] === 'rope' ? 6 : 4));
        const warnings = {rope: 'Red cord ahead. Jump or turn round it.', hole: 'Deep snow ahead. Jump or steer clear.', pine: 'Tree ahead. Turn round it.'};
        hint.textContent = next ? warnings[next[2]] : gap < 15 && route.pressure && !assisted ?
            routeId === 'escape' ? 'Punany is closing. Find clear snow.' : 'Breathe. Find clear snow to recover composure.' : route.clear;
    }
    if (z === 0 && (!tracks.length || d - tracks[tracks.length - 1][1] > .8)) {
        tracks.push([x, d]); if (tracks.length > 160) tracks.shift();
    }
    updateHud();
}
function draw() {
    if (!artReady) return;
    skiArt.paint(ctx, {d, x, z, angle, gap, enemyX, obstacles, tracks, finishLine, checkpoints, gates,
        collectedGates, routeId, sectionIndex, section: route.sections[sectionIndex], person: route.person, assisted});
}
let last = 0, acc = 0;
function frame(now) {
    acc += Math.min(.12, (now - (last || now)) / 1000); last = now;
    while (acc >= step) { tick(step); acc -= step; }
    draw(); requestAnimationFrame(frame);
}
start.onclick = begin;
replay.onclick = () => window.location.reload();
pauseButton.onclick = () => setPaused(!paused);
document.getElementById('resume').onclick = () => setPaused(false);
document.getElementById('jump').onclick = jump;
for (const dir of ['left', 'right']) {
    const button = document.getElementById(dir);
    button.onpointerdown = e => {
        if (paused || done) return;
        begin(); mouseAim = null; keys.add(dir); button.setPointerCapture(e.pointerId);
    };
    button.onlostpointercapture = () => keys.delete(dir);
    button.onpointerup = () => keys.delete(dir);
    button.onpointercancel = () => keys.delete(dir);
}
const mapped = {ArrowLeft: 'left', KeyA: 'left', ArrowRight: 'right', KeyD: 'right'};
document.addEventListener('keydown', e => {
    if (e.code === 'KeyP' && !e.repeat) { e.preventDefault(); setPaused(!paused); return; }
    if (paused || done) return;
    if (mapped[e.code]) { e.preventDefault(); begin(); mouseAim = null; keys.add(mapped[e.code]); }
    else if ((e.code === 'Space' || e.code === 'ArrowUp') && !e.repeat) { e.preventDefault(); jump(); }
});
document.addEventListener('keyup', e => keys.delete(mapped[e.code]));
window.addEventListener('blur', () => { clearInput(); if (started) setPaused(true); });
document.addEventListener('visibilitychange', () => { if (document.hidden) { clearInput(); if (started) setPaused(true); } });
function aim(e) {
    const rect = canvas.getBoundingClientRect();
    mouseAim = Math.max(-halfWidth, Math.min(halfWidth, ((e.clientX - rect.left) / rect.width * 480 - 240) / 4.4));
}
canvas.onpointerdown = e => { if (paused || done) return; if (!started) begin(); else jump(); aim(e); };
canvas.onpointermove = e => { if (started && !paused && !done) aim(e); };
canvas.onpointerleave = () => { mouseAim = null; };
function heartbeat() {
    if (artReady && !done && parent !== window) {
        parent.postMessage({type: 'vrq-minigame-heartbeat', game: 'ski'}, location.origin);
    }
}
setInterval(heartbeat, 5000);
skiArt.ready.then(() => {
    artReady = true; start.disabled = false; pauseButton.disabled = false;
    heartbeat();
    say(route.intro + ' P pauses. Push off when ready.', 6);
}).catch(() => {
    hint.textContent = 'The slope artwork could not load. Reload this run to try again.';
    replay.hidden = false; replay.textContent = 'Reload';
});
updateHud();
requestAnimationFrame(frame);
