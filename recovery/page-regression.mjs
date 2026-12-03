import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';

function page(game, skill = 3) {
    const elements = new Map(), messages = [], timers = [];
    function element(id) {
        if (!elements.has(id)) elements.set(id,{
            id, dataset:{}, classList:{add(){}}, setAttribute(){}, append(){}, replaceChildren(){},
            addEventListener(event, fn){this[event]=fn;},getContext(){return {};},
        });
        return elements.get(id);
    }
    const document = {
        getElementById:element, querySelector:element, createElement:element,
        querySelectorAll:()=>[], addEventListener(){},
    };
    const ctx = {document,location:{search:'?skill='+skill,origin:'https://game.test'},URLSearchParams,
        parent:{postMessage(data){messages.push(data);}}, Image:class{async decode(){}},
        setTimeout(fn,ms){timers.push({fn,ms});},clearTimeout(){},requestAnimationFrame(){},
        addEventListener(){},thirdTryPass:()=>false,skiArt:{ready:Promise.resolve(),paint(){}}
    };
    ctx.window=ctx;
    vm.createContext(ctx);
    const run=src=>vm.runInContext(src,ctx);
    run(fs.readFileSync('minigames/'+game+'.js','utf8'));
    return {ctx,element,run,timers,messages};
}
for(let skill=1;skill<=5;skill++){
    const f=page('form',skill);
    f.element('help').onclick();
    assert.equal(f.messages.length,1);
    assert.equal(f.messages[0].extraGuards,4+skill*2);
    assert.equal(f.messages[0].moves,0);
    f.run('finish(true)');assert.equal(f.messages.length,1);
}
const f=page('form');
for(const k of 'UULURRLDDRRR')f.run('move('+JSON.stringify(({U:'up',L:'left',D:'down',R:'right'})[k])+')');
assert.equal(f.messages[0].result,'good');
assert.equal(f.messages[0].moves,12);
const ski=page('ski');
await new Promise(r=>setImmediate(r));
assert.equal(ski.run('started'),false);
ski.timers.find(t=>t.ms===5000).fn();
assert.equal(ski.run('started'),true);
let steps=0;
while(!ski.messages.length && steps<120*60){ski.run('tick(step)');steps++;}
assert.equal(ski.messages.length,1);
assert.equal(ski.run('d'),480);
assert.equal(ski.run('checkpoint'),360);
const assisted=page('ski');
await new Promise(r=>setImmediate(r));
assisted.run('begin();catchUp();catchUp();');
assert.equal(assisted.run('assisted'),false);
assisted.run('catchUp();');
assert.equal(assisted.run('assisted'),true);
const desk=page('desk');
await new Promise(r=>setImmediate(r));
assert.equal(desk.element('main').dataset.state,'playing');
assert.equal(desk.element('tray').click,undefined);
assert.equal(desk.element('main').pointerup,undefined);
for(const item of ['beam','sign','sign','beam','sign','beam']){
    desk.element(item).click();desk.timers.findLast(t=>t.ms===275).fn();
}
assert.equal(desk.ctx.vrqResult.correct,6);
console.log('PASS: 12-move filing, all five zero-move resignations, third-catch assistance, 480 m idle run in '+(5+steps/60).toFixed(1)+' simulated seconds and six intentional desk choices.');

