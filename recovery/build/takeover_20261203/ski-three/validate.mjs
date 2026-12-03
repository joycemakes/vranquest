import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
const root = new URL('../../../', import.meta.url);
const source = fs.readFileSync(new URL('web/engine/arcade/ski.js', root), 'utf8');
const html = fs.readFileSync(new URL('web/engine/arcade/ski.html', root), 'utf8');
const ids = [...html.matchAll(/\bid="([^"]+)"/g)].map(m => m[1]);
async function load(route = 'escape', skill = 3, failArt = false) {
    const elements = Object.fromEntries(ids.map(id => [id, {hidden: false, disabled: false, textContent: '',
        value: 0, style: {}, setAttribute() {}, focus() {}, setPointerCapture() {},
        getContext: () => ({}), getBoundingClientRect: () => ({left: 0, width: 960})}]));
    const listeners = {}, posts = [], heartbeats = [], document = {hidden: false, title: '', getElementById(id) {
        assert.ok(elements[id], 'HTML is missing #' + id); return elements[id];
    }, addEventListener: (type, f) => {listeners['document.' + type] = f;}};
    const context = vm.createContext({document, URLSearchParams, console,
        location: {search: '?target=' + route + '&skill=' + skill, origin: 'https://test.invalid'},
        skiArt: {ready: failArt ? Promise.reject(new Error('asset failed')) : Promise.resolve(), paint() {}},
        parent: {postMessage: (data, origin) => (data.type === 'vrq-minigame-heartbeat' ? heartbeats : posts).push({data, origin})},
        requestAnimationFrame() {}, setInterval() {},
        addEventListener: (type, f) => {listeners['window.' + type] = f;}});
    context.window = context;
    vm.runInContext(source, context, {filename: 'ski.js'});
    await new Promise(resolve => setImmediate(resolve));
    return {context, elements, listeners, posts, heartbeats, run: text => vm.runInContext(text, context)};
}
const stats = [];
for (const name of ['training', 'proving', 'escape']) {
    const game = await load(name), {run, posts} = game;
    const config = JSON.parse(run('JSON.stringify(route)'));
    const course = JSON.parse(run('JSON.stringify(course)'));
    assert.equal(run('JSON.stringify(makeCourse(route))'), JSON.stringify(course), 'Course must be deterministic');
    assert.equal(course.checkpoints.length, 4);
    assert.ok(course.obstacles.length > 25);
    for (const [at, x, type] of course.obstacles) {
        assert.ok(at >= 85 && at <= config.length - 50);
        assert.ok(Math.abs(x) <= 16 && ['rope', 'hole', 'pine'].includes(type));
        assert.ok(course.checkpoints.every(cp => Math.abs(cp - at) >= 50), 'Checkpoint needs safe snow');
    }
    for (const [at, x] of course.gates) assert.ok(Number.isFinite(at) && Number.isFinite(x));
    const rows = [...new Set(course.obstacles.map(o => o[0]))];
    let reachable = [0], previous = 0, narrowest = 100;
    for (const at of rows) {
        const hazards = course.obstacles.filter(o => o[0] === at);
        const safe = Array.from({length: 37}, (_, i) => i - 18).filter(x =>
            hazards.every(o => Math.abs(x - o[1]) > (o[2] === 'rope' ? 4.8 : 2.9) + 1));
        const possible = safe.filter(x => reachable.some(before => Math.abs(x - before) <= (at - previous) / 33 * 8));
        assert.ok(possible.length, name + ': no grounded path through row ' + at);
        reachable = possible; previous = at; narrowest = Math.min(narrowest, safe.length);
    }
    assert.equal(run("collides([1,0,'rope'],0,0)"), true);
    assert.equal(run("collides([1,0,'rope'],0,1)"), false);
    assert.equal(run("collides([1,0,'hole'],0,1)"), false);
    assert.equal(run("collides([1,0,'pine'],0,1)"), true);
    assert.equal(run("collides([1,0,'pine'],8,0)"), false);
    run('finish()'); assert.equal(posts.length, 0, 'Cannot finish before crossing the line');
    run('begin(); keys.add("left"); setPaused(true); tick(10)');
    assert.equal(run('d'), 0); assert.equal(run('keys.size'), 0);
    const beatCount = game.heartbeats.length;
    run('heartbeat()'); assert.equal(game.heartbeats.length, beatCount + 1, 'Pause must keep the host alive');
    run('setPaused(false); tick(1/60)'); assert.ok(run('d') > 0);
    game.listeners['window.blur'](); assert.equal(run('paused'), true);
    run('setPaused(false)'); game.context.document.hidden = true;
    game.listeners['document.visibilitychange'](); assert.equal(run('paused'), true);
    const clean = await load(name);
    clean.run(`begin(); for (let i=0;i<20000&&!done;i++) {
        const next = obstacles.find(o=>o[0]>d+8);
        let target=0;
        if(next) {
            const row=obstacles.filter(o=>o[0]===next[0]);
            const safe=[-16,-8,0,8,16].filter(px=>row.every(o=>!collides(o,px,0)&&Math.abs(o[1]-px)>(o[2]==='rope'?6:4)));
            target=safe.sort((a,b)=>Math.abs(a-x)-Math.abs(b-x))[0] ?? 0;
        }
        const steering=(target-x)*.17-vx*.15;
        keys.clear(); if(steering<-.12)keys.add('left'); else if(steering>.12)keys.add('right');
        tick(1/60);
    }`);
    assert.equal(clean.run('done'), true, name + ' keyboard physics simulation did not finish');
    assert.equal(clean.posts.length, 1);
    assert.equal(clean.posts[0].data.route, name);
    assert.equal(clean.posts[0].data.result, 'good');
    assert.equal(clean.run('catches'), 0);
    assert.ok(clean.run('elapsed') >= config.length / 33);
    assert.ok(clean.run('elapsed') < 150);
    clean.run('finish(); tick(10)'); assert.equal(clean.posts.length, 1, 'Result must post exactly once');
    const finishedBeats = clean.heartbeats.length;
    clean.run('heartbeat()'); assert.equal(clean.heartbeats.length, finishedBeats);
    const retry = await load(name);
    retry.run('begin(); checkpoint=checkpoints[1]; d=checkpoint+100; catchUp(); catchUp(); catchUp()');
    assert.equal(retry.run('d'), course.checkpoints[1]);
    assert.equal(retry.run('assisted'), true);
    assert.equal(retry.posts.length, 0, 'A checkpoint retry must not complete the run');
    retry.run('d=finishLine; finish()'); assert.equal(retry.posts[0].data.result, 'fair');
    stats.push({route:name, metres:config.length, obstacles:course.obstacles.length, rows:rows.length,
        checkpoints:course.checkpoints, goldFlags:course.gates.length, minimumClearPositions:narrowest,
        keyboardSeconds:Math.round(clean.run('elapsed')*10)/10, contacts:clean.run('contacts'), catches:clean.run('catches')});
}
assert.equal((await load('scandinavia')).run('routeId'), 'escape');
assert.equal((await load('unknown')).run('routeId'), 'escape');
const failure = await load('training', 3, true);
assert.equal(failure.posts.length, 0); assert.equal(failure.run('done'), false);
assert.equal(failure.elements.replay.textContent, 'Reload');
const assetSource = fs.readFileSync(new URL('web/engine/arcade/ski-art.js', root), 'utf8');
for (const [, file] of assetSource.matchAll(/'((?:art\/)[^']+\.png)'/g)) {
    assert.ok(fs.existsSync(new URL('web/engine/arcade/' + file, root)), 'Missing artwork ' + file);
}
const drawCalls = [];
class TestImage {
    naturalWidth = 100; naturalHeight = 100;
    set src(value) {this.path = value; queueMicrotask(() => this.onload());}
}
const artContext = vm.createContext({Image: TestImage});
vm.runInContext(assetSource, artContext);
await vm.runInContext('skiArt.ready', artContext);
const drawing = {canvas:{width:960,height:456}};
for (const method of ['setTransform', 'fillRect', 'save', 'restore', 'translate', 'drawImage', 'fillText']) {
    drawing[method] = (...args) => {
        for (const arg of args) if (typeof arg === 'number') assert.ok(Number.isFinite(arg), 'Non-finite ' + method);
        drawCalls.push({method,args});
    };
}
const art = vm.runInContext('skiArt', artContext);
for (const name of ['training', 'proving', 'escape']) {
    const game = await load(name);
    for (let section = 0; section < 5; section++) {
        const state = game.run('({d:0,x:0,z:0,angle:0,gap:28,enemyX:-2,obstacles,tracks:[],finishLine,checkpoints,gates,collectedGates:new Set(),routeId,sectionIndex:0,section:route.sections[0],person:route.person,assisted:false})');
        state.d = section * game.run('route.checkpoint') + 10;
        state.sectionIndex = section; state.section = game.run('route.sections[' + section + ']');
        art.paint(drawing,state);
        state.d = state.finishLine;
        drawCalls.length = 0; art.paint(drawing,state);
        const busVisible = drawCalls.some(call=>call.method==='drawImage' && call.args[0].path.endsWith('ski-bus.png'));
        assert.equal(busVisible, name === 'escape', 'Only the escape finishes at the bus');
    }
}
fs.writeFileSync(new URL('validation.json', import.meta.url), JSON.stringify({passed: true, stats,
    checked: ['deterministic courses', 'grounded path with safety margin', 'checkpoint clearings', 'actual steering physics',
        'collision and jump rules', 'pause and blur', 'third-retry assist', 'completion only after finish',
        'single route-specific result', 'legacy alias', 'asset-failure recovery', 'art asset files',
        'paused heartbeat', 'all 15 scenery sections render with finite geometry', 'bus only on escape']}, null, 2));
console.log(JSON.stringify({passed:true,stats}, null, 2));
