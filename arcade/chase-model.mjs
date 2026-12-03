/* Deterministic Parliament chase rules. No browser, artwork or engine state. */
export const COURSE_LENGTH = 1800;
export const CHECKPOINTS = [0, 600, 1200];
export const LANES = [-1, 0, 1];
export const FIXED_STEP = 1 / 120;
export const clamp = (n, lo, hi) => Math.max(lo, Math.min(hi, n));

export function randomSource(seed = 14791) {
    let value = Number(seed) >>> 0;
    return () => {
        value += 0x6D2B79F5;
        let t = value;
        t = Math.imul(t ^ t >>> 15, t | 1);
        t ^= t + Math.imul(t ^ t >>> 7, t | 61);
        return ((t ^ t >>> 14) >>> 0) / 4294967296;
    };
}

export function makeCourse(seed = 14791, skill = 3) {
    const random = randomSource(seed), rows = [];
    const types = ['crate', 'beam', 'gap', 'cart'];
    skill = clamp(Math.round(skill), 1, 5);
    let at = 96, previousSafe = 0;
    while (at < COURSE_LENGTH - 70) {
        // A restart always leaves more than two seconds of unobstructed runway.
        const checkpoint = CHECKPOINTS.find(cp => cp > 0 && at > cp - 22 && at < cp + 70);
        if (checkpoint !== undefined) at = checkpoint + 70;
        if (at >= COURSE_LENGTH - 70) break;
        const index = rows.length;
        const safe = index < 3 ? [-1, 1, -1][index] : LANES[Math.floor(random() * 3)];
        const obstacles = [];
        const two = index >= 4 && random() < .42 + skill * .09;
        const candidates = LANES.filter(lane => lane !== safe);
        const firstLane = index < 3 ? 0 : candidates[Math.floor(random() * candidates.length)];
        const firstType = index < 4 ? types[index] : types[Math.floor(random() * types.length)];
        obstacles.push({lane:firstLane, type:firstType});
        if (two) {
            const second = candidates.find(lane => lane !== firstLane);
            // Alternating action types reward planning without ever closing all lanes.
            let type = types[Math.floor(random() * types.length)];
            if (type === firstType) type = types[(types.indexOf(type) + 1) % types.length];
            obstacles.push({lane:second, type});
        }
        const stunt = obstacles.find(o => o.type !== 'cart');
        rows.push({id:index, at, safe, previousSafe, obstacles,
            tokenLane:index % 4 === 3 && stunt ? stunt.lane : safe,
            token:index % 4 === 3 ? 'coffee' : 'arrow'});
        previousSafe = safe;
        at += index < 3 ? 76 : 54 + Math.floor(random() * 15);
    }
    return rows;
}

export function makeRun({seed = 14791, skill = 3} = {}) {
    skill = clamp(Math.round(skill) || 3, 1, 5);
    return {
        seed, skill, rows:makeCourse(seed,skill), phase:'ready', d:0, x:0, lane:0,
        elapsed:0, checkpoint:0, catches:0, hits:0, assisted:false, gap:38,
        action:'', actionTime:0, actionDuration:0, buffered:'', bufferTime:0,
        grace:0, stumble:0, boost:0, combo:0, bestCombo:0, score:0,
        resolved:new Set(), rewarded:new Set(), events:[], accumulator:0,
        outcome:null, lastKind:'', cleanRows:0
    };
}

export function command(run, key) {
    if (key === 'start' && run.phase === 'ready') { run.phase='running'; run.events.push({type:'start'}); return true; }
    if (key === 'retry' && run.phase === 'caught') { retry(run); return true; }
    if (key === 'pause' && (run.phase === 'running' || run.phase === 'paused')) {
        run.phase = run.phase === 'paused' ? 'running' : 'paused';
        run.accumulator=0; return true;
    }
    if (run.phase !== 'running') return false;
    if (key === 'left' || key === 'right') {
        run.lane=clamp(run.lane+(key === 'left' ? -1 : 1),-1,1); return true;
    }
    if (key === 'jump' || key === 'slide') {
        if (!run.action) { beginAction(run,key); return true; }
        if (run.actionDuration-run.actionTime < .15) { run.buffered=key; run.bufferTime=.18; }
    }
    return false;
}

function beginAction(run,key) {
    run.action=key; run.actionTime=0; run.actionDuration=key === 'jump' ? .92 : .86;
    run.buffered=''; run.bufferTime=0;
    run.events.push({type:'action',action:key});
}

export function jumpHeight(run) {
    return run.action === 'jump' ? Math.sin(clamp(run.actionTime/run.actionDuration,0,1)*Math.PI)*1.5 : 0;
}

export function threatCleared(run,type) {
    if (type === 'crate') return jumpHeight(run) >= .9;
    if (type === 'gap') return jumpHeight(run) >= .38;
    if (type === 'beam') return run.action === 'slide' && run.actionTime > .015 && run.actionTime < run.actionDuration-.035;
    return false;
}

export function speedFor(run) {
    const speed = 22.9+run.skill*.45+4.0*(run.d/COURSE_LENGTH);
    return speed*(run.assisted ? .85 : 1)*(run.stumble > 0 ? .66 : 1)*(run.boost > 0 ? 1.14 : 1);
}

function catchRunner(run) {
    run.catches++;
    run.assisted=run.catches>=3;
    run.phase='caught'; run.action=''; run.buffered=''; run.accumulator=0;
    run.events.push({type:'caught',assisted:run.assisted,checkpoint:run.checkpoint});
}

export function retry(run) {
    if (run.phase !== 'caught') return false;
    run.phase='running'; run.d=run.checkpoint; run.x=0; run.lane=0; run.gap=42;
    run.action=''; run.actionTime=0; run.buffered=''; run.bufferTime=0;
    run.grace=2; run.stumble=0; run.boost=0; run.combo=0; run.accumulator=0;
    run.resolved=new Set(run.rows.filter(row => row.at<=run.checkpoint).map(row => row.id));
    run.events.push({type:'retry',assisted:run.assisted});
    return true;
}

function resolveRow(run,row) {
    if (run.resolved.has(row.id)) return;
    run.resolved.add(row.id);
    const touched = row.obstacles.filter(o => Math.abs(run.x-o.lane) <= .63);
    const hit = touched.find(o => !threatCleared(run,o.type));
    if (hit && run.grace <= 0) {
        run.hits++; run.combo=0; run.cleanRows=0; run.stumble=.65; run.grace=.55;
        run.gap-=run.assisted ? 3 : 10+run.skill;
        run.lastKind=hit.type; run.events.push({type:'hit',obstacle:hit.type});
        if (run.assisted) run.gap=Math.max(9,run.gap);
        else if (run.gap<=0) catchRunner(run);
        return;
    }
    if (run.grace>0 && hit) return;
    const stunt=touched.length>0;
    const near=!stunt && row.obstacles.some(o => Math.abs(run.x-o.lane)<.9);
    run.combo++; run.bestCombo=Math.max(run.bestCombo,run.combo); run.cleanRows++;
    run.gap=Math.min(48,run.gap+(stunt ? 2.4 : .65));
    if (!run.rewarded.has(row.id)) {
        run.rewarded.add(row.id);
        const points=(stunt ? 50 : near ? 30 : 15)+Math.min(run.combo,10)*3;
        run.score+=points;
        run.events.push({type:stunt ? 'stunt' : near ? 'near' : 'clean',points,combo:run.combo});
        if (Math.abs(run.x-row.tokenLane)<.45 && row.token==='coffee') {
            run.score+=60; run.boost=2.7; run.gap=Math.min(48,run.gap+4);
            run.events.push({type:'coffee'});
        }
    }
}

function step(run,dt) {
    run.elapsed+=dt;
    run.x+=clamp(run.lane-run.x,-dt*7,dt*7);
    for (const key of ['grace','stumble','boost','bufferTime']) run[key]=Math.max(0,run[key]-dt);
    if (run.action) {
        run.actionTime+=dt;
        if (run.actionTime>=run.actionDuration) {
            run.action=''; run.actionTime=0;
            if (run.buffered && run.bufferTime>0) beginAction(run,run.buffered);
        }
    }
    if (run.bufferTime===0) run.buffered='';
    const old=run.d;
    run.d=Math.min(COURSE_LENGTH,run.d+speedFor(run)*dt);
    run.gap=Math.max(run.assisted ? 9 : 0,run.gap-(.09+run.skill*.02)*dt);
    for (const row of run.rows) {
        if (row.at>old && row.at<=run.d) {
            resolveRow(run,row);
            if (run.phase!=='running') return;
        }
    }
    for (const checkpoint of CHECKPOINTS) {
        if (old<checkpoint && run.d>=checkpoint && checkpoint>run.checkpoint) {
            run.checkpoint=checkpoint; run.gap=Math.max(run.gap,32);
            run.events.push({type:'checkpoint',checkpoint});
        }
    }
    if (run.gap<=0 && !run.assisted) { catchRunner(run); return; }
    if (run.d>=COURSE_LENGTH) {
        run.phase='won'; run.outcome=run.assisted ? 'fair' : 'good';
        run.events.push({type:'won',result:run.outcome});
    }
}

export function advance(run,seconds) {
    if (run.phase!=='running' || !Number.isFinite(seconds) || seconds<=0) return;
    // A long rendering frame is processed as real movement, including every crossed obstacle.
    run.accumulator+=Math.min(seconds,2);
    while (run.accumulator>=FIXED_STEP && run.phase==='running') {
        run.accumulator-=FIXED_STEP; step(run,FIXED_STEP);
    }
}

export function takeEvents(run) { const result=run.events; run.events=[]; return result; }

export function nextThreat(run,limit=110) {
    return run.rows.find(row => row.at>run.d && row.at-run.d<limit) || null;
}
