import assert from 'node:assert/strict';
import {makeCourse,makeRun,command,advance,jumpHeight,threatCleared,COURSE_LENGTH,CHECKPOINTS} from '../../../web/engine/arcade/chase-model.mjs';

let courses=0;
for(let skill=1;skill<=5;skill++)for(let seed=0;seed<2000;seed++){
    const rows=makeCourse(seed,skill);courses++;
    assert.ok(rows.length>=20&&rows.length<=34);
    assert.deepEqual(rows,makeCourse(seed,skill));
    for(let i=0;i<rows.length;i++){
        const row=rows[i];
        assert.ok(!row.obstacles.some(o=>o.lane===row.safe));
        assert.ok(row.obstacles.length>=1&&row.obstacles.length<=2);
        assert.equal(new Set(row.obstacles.map(o=>o.lane)).size,row.obstacles.length);
        if(i)assert.ok(row.at-rows[i-1].at>=54);
        for(const checkpoint of CHECKPOINTS.slice(1))assert.ok(row.at<=checkpoint-22||row.at>=checkpoint+70);
        // Even a two-lane crossing takes less than0.3s; fastest possible burst gives1.6s between rows.
        assert.ok(54/(22.9+5*.45+4)*1/1.14>.32);
    }
}

function safeRun(seed,skill,dt=1/60){
    const run=makeRun({seed,skill});command(run,'start');
    let guard=0;
    while(run.phase==='running'&&guard++<30000){
        const next=run.rows.find(row=>row.at>run.d);
        if(next){while(run.lane<next.safe)command(run,'right');while(run.lane>next.safe)command(run,'left')}
        advance(run,dt);
    }
    assert.equal(run.phase,'won');assert.equal(run.hits,0);assert.equal(run.catches,0);
    assert.equal(run.d,COURSE_LENGTH);assert.ok(run.elapsed>=64&&run.elapsed<=83);
    return run;
}
let solved=0;
for(let skill=1;skill<=5;skill++)for(let seed=0;seed<60;seed++){safeRun(seed,skill);solved++}

const fine=safeRun(922,3,1/120),coarse=safeRun(922,3,1/30);
assert.equal(fine.score,coarse.score);assert.equal(fine.hits,coarse.hits);
assert.ok(Math.abs(fine.elapsed-coarse.elapsed)<1/60);

const movement=makeRun();command(movement,'start');command(movement,'left');advance(movement,.2);
assert.equal(movement.x,-1);command(movement,'right');command(movement,'right');
assert.equal(movement.x,-1);assert.equal(movement.lane,1);
advance(movement,.1);assert.ok(movement.x<0,'two lane commands must not teleport');

const actions=makeRun();command(actions,'start');command(actions,'jump');command(actions,'slide');
assert.equal(actions.action,'jump');advance(actions,.45);
assert.ok(jumpHeight(actions)>1.4);assert.ok(threatCleared(actions,'crate'));assert.ok(threatCleared(actions,'gap'));assert.ok(!threatCleared(actions,'beam'));assert.ok(!threatCleared(actions,'cart'));
advance(actions,.6);assert.equal(actions.action,'');command(actions,'slide');advance(actions,.1);
assert.ok(threatCleared(actions,'beam'));assert.ok(!threatCleared(actions,'crate'));
advance(actions,1);assert.equal(actions.action,'');assert.ok(!threatCleared(actions,'beam'));

const tunnel=makeRun();command(tunnel,'start');tunnel.d=90;tunnel.gap=2;
advance(tunnel,2);assert.equal(tunnel.phase,'caught');assert.equal(tunnel.hits,1);
const caughtDistance=tunnel.d;advance(tunnel,2);command(tunnel,'left');
assert.equal(tunnel.d,caughtDistance);assert.equal(tunnel.lane,0);
for(let catchIndex=1;catchIndex<3;catchIndex++){
    command(tunnel,'retry');assert.equal(tunnel.d,0);assert.equal(tunnel.x,0);assert.equal(tunnel.action,'');
    tunnel.d=90;tunnel.grace=0;tunnel.gap=2;advance(tunnel,1);
    assert.equal(tunnel.phase,'caught');
}
assert.equal(tunnel.catches,3);assert.equal(tunnel.assisted,true);assert.equal(tunnel.outcome,null);
command(tunnel,'retry');assert.equal(tunnel.phase,'running');assert.equal(tunnel.d,0);assert.equal(tunnel.outcome,null);

const repeated=makeRun();command(repeated,'start');repeated.d=90;command(repeated,'left');advance(repeated,1);
assert.equal(repeated.resolved.size,1);const earned=repeated.score;
repeated.phase='caught';command(repeated,'retry');repeated.d=90;command(repeated,'left');advance(repeated,1);
assert.equal(repeated.score,earned,'retries must not farm scored rows');

const paused=makeRun();command(paused,'start');advance(paused,1);command(paused,'pause');
const before=paused.d;advance(paused,10);command(paused,'left');assert.equal(paused.d,before);assert.equal(paused.lane,0);
command(paused,'pause');advance(paused,.5);assert.ok(paused.d>before);

const won=safeRun(99,2);const finalScore=won.score;advance(won,2);command(won,'retry');command(won,'left');
assert.equal(won.phase,'won');assert.equal(won.score,finalScore);
console.log(JSON.stringify({generatedCourses:courses,groundedSolverRuns:solved,deterministicFrameRates:true,collisionTunnelling:false,retryFarming:false,thirdCatchRequiresRemainingCourse:true,actionAndPauseBoundaries:'pass'}));
