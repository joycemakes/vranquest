/* Adapted from LittleJS Arcade by Frank Force, MIT. See vendor/LittleJSArcade/LICENSE. */
'use strict';
const TOTAL_SWIPES=Arcade.intParam('swipes',12,6,40);

// ?skill=N, 1 (easiest) to 5 (hardest), the game's own five difficulty levels; 2 when not given.
// Never shown on screen. Skill 3 is the tuning the owner first played.
//   fall: paw fall speed x   gap: time between swipes x   sway: weaver sway and slider speed x
//   bear: bear sway speed x  staff: half the staff's length (never under a paw's half, 1.25)
const SKILL=Arcade.skill;
const SKILLS = {
    1: {fall: 0.78, gap: 1.25, sway: 0.68, bear: 0.80, staff: 2.1},
    2: {fall: 0.90, gap: 1.10, sway: 0.85, bear: 0.90, staff: 1.75},
    3: {fall: 1,    gap: 1,    sway: 1,    bear: 1,    staff: 1.5},
    4: {fall: 1.10, gap: 0.90, sway: 1.12, bear: 1.10, staff: 1.38},
    5: {fall: 1.16, gap: 0.85, sway: 1.20, bear: 1.20, staff: 1.28},
};
const TUNING = SKILLS[SKILL];

// engine settings
canvasFixedSize = vec2(960, 540);
cameraScale = 24;               // the view is 40 x 22.5 world units

// the on-screen touch gamepad is off so a finger sliding on the screen moves the staff
touchGamepadEnable = false;

///////////////////////////////////////////////////////////////////////////////
// Layout (world units, centre of the screen is 0,0; the top edge is y = 11.25)

const FIELD_RIGHT  = 11.5;      // paws and staff stay inside -11.5 .. 11.5
const BEAR_RANGE   = 8;         // the bear sways this far either side
const BEAR_TOP     = 11.7;      // top of the bear picture (just off the top edge)
const BEAR_HEIGHT  = 10.4;      // the head-and-shoulders crop, drawn this tall
const BEAR_CROP    = 86;        // rows of the bear picture drawn (head and shoulders)
const PAW_HAND     = 3.2;       // a swipe comes down this far to the side of the bear's middle
const SPAWN_Y      = 2.4;       // where a swipe appears, at the bottom of the bear
const PAW_W        = 2.5;       // the paw as drawn
const PAW_R        = 0.5;       // half the width of the claws that must meet the staff
const PAW_REACH    = 0.95;      // from the paw's centre down to its claw tips
const STAFF_Y      = -6.3;      // the staff, held crosswise over Vran
const STAFF_HALF   = TUNING.staff*1.42;  // half the staff's length: only a little wider than a paw at skill 3
const STAFF_SPEED  = 28;        // keyboard steering, world units a second (as in Boomer)
const HURT_Y       = STAFF_Y - 1.1;  // claws this low have got past the staff
const VRAN_HEIGHT  = 7.2;

// Bursts: three, each quicker than the last; 5, 6 and 7 swipes by default.
// Tuned in a headless node simulation (see the report): the weavers of the third burst are what make it hard.
const BURSTS = 3;
const BURST_SHARE = [5, 6, 7];
const fallSpeed    = b => [5.6,7.0,8.6][b] * TUNING.fall;             // world units a second
const swipeGap     = b => [1.22,1.00,.85][b]*Math.min(1,18/TOTAL_SWIPES) * TUNING.gap;            // seconds between swipes
const bearSpeed    = b => [5, 7, 9][b] * TUNING.bear;
const bearFlipProb = b => 0.006 + b * 0.003;               // chance a frame of turning
const BREATH       = 1;          // seconds between bursts
const FIRST_DELAY  = 0.5;        // after the intro, before the first swipe

const TIME_LIMIT  = 39;
const START_HEARTS = SKILL <= 2 ? 5 : 4;
const INTRO_TIME  = .8;
const MISS_FREEZE = 0.9;         // the pause after a swipe gets through (as in Boomer)

// lines (never quotation marks on screen)
const LINE_BURST   = "VRAN: No weakness.";
const LINE_HIT     = "JAKE: He's on top of you, dude.";
const LINE_WIN     = "VRAN: I kind of reverse judo chopped him.";
const LINE_LOSE    = "JAKE: That's not real, dude. That happened.";

// colours
const HEART_COLOR = hsl(0.0, 0.85, 0.55);
const HEART_LOST_COLOR = hsl(0.0, 0, 0.3);
const STAR_COLOR = hsl(0.14, 1, 0.6);
const GLOW_COLOR = rgb(.62, .82, 1);       // the pale blue of the staff's tip
const SNOW_COLOR = hsl(0.58, 0.25, 0.9);
const CLAW_COLOR = rgb(.85, .08, .08);

///////////////////////////////////////////////////////////////////////////////
// State

let gameState = 'intro';   // intro, playing, outro, over
let stateTimer = 0;
let playTime = 0;
let hearts, blocked, hits;
let burst;                 // 0, 1, 2
let burstCounts = [];      // swipes in each burst
let burstTypes = [];       // the kinds of swipe in the current burst, in order
let swipesSpawned, swipesResolved, swipesInBurst;
let spawnTimer, burstStartDelay, burstClearTimer, missFreezeTimer;
let staffX = 0, staffTargetX = 0, vranX = 0;
let bear;                  // {x, vx, swipeTimer, hitTimer}
let paws = [];             // in flight: {pos, vel, type, ...}
let recoils = [];          // blocked paws pulling back up (picture only)
let clawFlash = 0;         // seconds left of the red claw marks
let clawCenter = vec2();
let lineText = '', lineTimer = 0;
let decided = null;        // {result, hearts, blocked, seconds} once the outcome is known
let winTime = 0;           // seconds since the win, for the bear sitting back and fading


// Sprites
let bearIdleTile, bearSwipeTile, bearSitTile, pawTile, vranTile, forestTile, staffTile;

///////////////////////////////////////////////////////////////////////////////
// Helpers

// One-shot bursts of square particles, as in bear.html
function spawnBurst(pos, color, count, speed, life, size, cone, angle = 0)
{
    const fade = rgb(color.r, color.g, color.b, 0);
    new ParticleEmitter(
        pos, angle,          // pos, angle
        0,                   // emitSize (point)
        count/400, 400,      // emitTime, emitRate -> ~count particles
        cone,                // emitConeAngle
        undefined,           // tileInfo (untextured square)
        color, color,        // colorStartA/B
        fade, fade,          // colorEndA/B (fade alpha to 0)
        life,                // particleTime
        size, size * 0.5,    // sizeStart, sizeEnd
        speed,               // speed (world units per frame)
        0, .92, 1,           // angleSpeed, damping, angleDamping
        .2,                  // gravityScale
        0,                   // particleConeAngle (axis-aligned squares)
        .15,                 // fadeRate
        .4,                  // randomness
        false, false         // collideLevel, additive
    );
}

// split the total over the three bursts in the proportions 5:6:7
function splitSwipes(total)
{
    const a = max(1, round(total * BURST_SHARE[0] / 18));
    const b = max(1, round(total * BURST_SHARE[1] / 18));
    return [a, b, max(1, total - a - b)];
}

// the kinds of swipe in a burst: the first is all straight, the second adds
// sideways sliders, the third adds weavers; shuffled, but the mix is fixed
function makeBurstTypes(b, n)
{
    let list = [];
    if (b === 0 || SKILL===1)
        for (let i = 0; i < n; i++) list.push('straight');
    else if (b === 1)
    {
        const slide = ceil(n / 2);
        for (let i = 0; i < n; i++) list.push(i < slide ? 'slide' : 'straight');
    }
    else
    {
        const weave = ceil(n * 3 / 7), slide = round(n * 2 / 7);
        for (let i = 0; i < n; i++) list.push(i < weave ? 'weave' : i < weave + slide ? 'slide' : 'straight');
    }
    for (let i = list.length; i-- > 1;)
    {
        const j = randInt(i + 1);
        [list[i], list[j]] = [list[j], list[i]];
    }
    // the first swipe of a burst is always a plain one, so each burst starts readably
    const k = list.indexOf('straight');
    if (k > 0) [list[0], list[k]] = [list[k], list[0]];
    return list;
}

function showLine(text, duration = Infinity)
{
    lineText = text;
    lineTimer = duration;
}

function swipesLeft() { return TOTAL_SWIPES - blocked - hits; }

///////////////////////////////////////////////////////////////////////////////
// Game flow (Boomer's startGame / startWave / spawnBomb / catchBomb / missBomb)

function startGame()
{
    hearts = START_HEARTS;
    blocked = 0;
    hits = 0;
    staffX = staffTargetX = vranX = 0;
    paws = [];
    recoils = [];
    burstCounts = splitSwipes(TOTAL_SWIPES);
    bear = { x: -BEAR_RANGE * 0.4, vx: bearSpeed(0), swipeTimer: 0, hitTimer: 0, side: 1 };
    missFreezeTimer = 0;
    startBurst(0);
    burstStartDelay = FIRST_DELAY;
}

function startBurst(b)
{
    burst = b;
    swipesSpawned = 0;
    swipesResolved = 0;
    swipesInBurst = burstCounts[b];
    burstTypes = makeBurstTypes(b, swipesInBurst);
    spawnTimer = 0;
    burstStartDelay = 0.3;
    burstClearTimer = 0;
    bear.vx = (bear.vx >= 0 ? 1 : -1) * bearSpeed(b);
}

function spawnSwipe()
{
    // the swipe comes down from the bear's paw on the side it is swaying toward,
    // or the other paw now and then
    const facing = bear.vx >= 0 ? 1 : -1;
    const side = rand() < 0.75 ? facing : -facing;
    const handX = clamp(bear.x + side * PAW_HAND, -FIELD_RIGHT + PAW_R, FIELD_RIGHT - PAW_R);
    const type = burstTypes[swipesSpawned] || 'straight';
    const fall = fallSpeed(burst);

    const p = {
        pos: vec2(handX, SPAWN_Y),
        vel: vec2(0, -fall),
        type,
        trail: [],
    };
    if (type === 'slide')
    {
        // Boomer's drift bomb: slides sideways and bounces off the inner edges
        p.vel.x = (rand() < 0.5 ? -1 : 1) * (burst >= 2 ? 4.4 : 3.6) * TUNING.sway;
    }
    else if (type === 'weave')
    {
        // Boomer's wavy bomb: weaves in a sine around a fixed (clamped) column
        p.waveAmp   = 3.8 * TUNING.sway;
        p.waveFreq  = 5.8;
        p.wavePhase = rand(0, PI * 2);
        const lim = FIELD_RIGHT - PAW_R - 0.2 - p.waveAmp;
        p.centerX = clamp(handX, -lim, lim);
        p.pos.x = p.centerX + sin(p.wavePhase) * p.waveAmp;
    }

    paws.push(p);
    bear.swipeTimer = 0.25;
    bear.side = side;

    swipesSpawned++;
}

function blockSwipe(p)
{
    blocked++;
    swipesResolved++;

    // pale blue sparks off the staff, and the paw pulls back up
    const hit = vec2(p.pos.x, STAFF_Y + 0.2);
    spawnBurst(hit, GLOW_COLOR, 14, .16, .45, .22, PI * 0.9);
    spawnBurst(hit, SNOW_COLOR, 6, .1, .35, .16, PI * 0.6);
    recoils.push({pos: p.pos.copy(), t: 0, angle: p.angle || 0});

    // the last swipe of a burst blocked (the win has its own line)
    if (swipesResolved >= swipesInBurst && burst < BURSTS - 1 && !decided)
        showLine(LINE_BURST, 1.3);
}

function swipeHits(p)
{
    hearts--;
    hits++;
    swipesResolved++;


    missFreezeTimer = MISS_FREEZE;
    clawFlash = 0.75;
    clawCenter = vec2(clamp(p.pos.x, -9, 9), -2.5);
    bear.hitTimer = 0.6;
    spawnBurst(vec2(p.pos.x, HURT_Y), SNOW_COLOR, 16, .2, .6, .18, PI * 0.8);

    // the other paws in the air pull back; they will come again (Boomer blows them up)
    for (const q of paws)
        if (q !== p)
        {
            recoils.push({pos: q.pos.copy(), t: 0, angle: q.angle || 0});
            swipesSpawned--;
        }
    paws = [];

    if (hearts <= 0)
    {
        decide('lose');
        gameState = 'outro';
        stateTimer = 1.3;
    }
    else
        showLine(LINE_HIT, 1.6);
}

function checkBurstClear()
{
    if (burstClearTimer > 0 || decided) return;
    if (swipesSpawned >= swipesInBurst && paws.length === 0)
    {
        if (burst >= BURSTS - 1)
            winGame();
        else
        {

            burstClearTimer = BREATH;
        }
    }
}

function winGame()
{
    decide('win');
    gameState = 'outro';
    stateTimer = 2.6;
    winTime = 0;
}

function decide(result)
{
    if (decided) return;
    const assisted = thirdTryPass('paws', result === 'win');
    decided = {
        result: assisted ? 'win' : result,
        assisted,
        hearts: max(0, hearts),
        blocked,
        seconds: round(min(TIME_LIMIT, max(0, Arcade.seconds() - INTRO_TIME)) * 10) / 10
    };
    showLine(decided.result === 'win' ? LINE_WIN : LINE_LOSE);
}

function finishGame(){
    gameState='over';const win=decided.result==='win';
    Arcade.art(win?'paws-block':'paws-raised',win?'Staff held':'Paw slipped through');
    const title = decided.assisted ? 'Third try. You pass.' : win ? 'Paws blocked' : 'Pinned';
    Arcade.finish({result:decided.result,hearts:decided.hearts,blocked:decided.blocked,seconds:decided.seconds},title,win?LINE_WIN:LINE_LOSE);
}

///////////////////////////////////////////////////////////////////////////////
// Update (Boomer's updateBomber / updateBucket / updateBombs)

function updateBear(dt)
{
    if (bear.swipeTimer > 0) bear.swipeTimer -= dt;
    if (bear.hitTimer > 0)   bear.hitTimer -= dt;
    if (burstClearTimer > 0 || burstStartDelay > 0) return;   // a breather between bursts

    // sway back and forth with random turns, quicker each burst
    bear.x += bear.vx * dt;
    if (bear.x > BEAR_RANGE)  { bear.x = BEAR_RANGE;  bear.vx = -abs(bear.vx); }
    if (bear.x < -BEAR_RANGE) { bear.x = -BEAR_RANGE; bear.vx =  abs(bear.vx); }
    if (rand() < bearFlipProb(burst)) bear.vx = -bear.vx;
}

function updateStaff(dt)
{
    const maxX = FIELD_RIGHT - 0.3;
    // keys: arrows or A/D; gamepad left stick or d-pad merged in
    let kx = keyDirection().x;
    if (keyIsDown('KeyA')) kx -= 1;
    if (keyIsDown('KeyD')) kx += 1;
    const sx = gamepadStick(0).x;
    if (sx) kx += sx;
    kx = clamp(kx, -1, 1);
    // follow whichever device is active, as in Boomer: the mouse (or a finger,
    // which the engine passes on as the mouse) only steers while it is the most
    // recently used device, so the keys do not snap back to the cursor
    if (usingMouseInput())
        staffTargetX = clamp(mousePos.x, -maxX, maxX);
    else
        staffTargetX = clamp(staffTargetX + kx * STAFF_SPEED * dt, -maxX, maxX);
    // direct assignment: paddle games live on instant response
    staffX = staffTargetX;
}

function updatePaws(dt)
{
    if (missFreezeTimer > 0) return;
    if (burstClearTimer > 0) return;

    // spawn cadence
    if (burstStartDelay > 0)
        burstStartDelay -= dt;
    else if (swipesSpawned < swipesInBurst)
    {
        spawnTimer -= dt;
        if (spawnTimer <= 0)
        {
            spawnSwipe();
            spawnTimer = swipeGap(burst) * rand(0.8, 1.2);
        }
    }

    for (let i = paws.length; i--;)
    {
        const p = paws[i];
        const lastY = p.pos.y;
        p.pos.y += p.vel.y * dt;

        // sideways movement by kind (Boomer's drift and wavy code)
        if (p.type === 'weave')
        {
            p.wavePhase += dt * p.waveFreq;
            p.pos.x = p.centerX + sin(p.wavePhase) * p.waveAmp;
            p.angle = -cos(p.wavePhase) * 0.25;
        }
        else if (p.type === 'slide')
        {
            p.pos.x += p.vel.x * dt;
            const lim = FIELD_RIGHT - PAW_R - 0.2;
            if (p.pos.x < -lim) { p.pos.x = -lim; p.vel.x =  abs(p.vel.x); }
            if (p.pos.x >  lim) { p.pos.x =  lim; p.vel.x = -abs(p.vel.x); }
            p.angle = -sign(p.vel.x) * 0.2;
        }
        p.trail.unshift(p.pos.copy());
        p.trail.length > 6 && p.trail.pop();

        // block: the claws meet the staff while it is under them
        const claws = p.pos.y - PAW_REACH;
        const lastClaws = lastY - PAW_REACH;
        const dx = abs(p.pos.x - staffX);
        if (dx < STAFF_HALF + PAW_R && claws <= STAFF_Y + 0.25 && lastClaws > STAFF_Y - 0.6)
        {
            blockSwipe(p);
            paws.splice(i, 1);
            continue;
        }

        // past the staff: it gets through
        if (claws < HURT_Y)
        {
            swipeHits(p);
            return;     // paws was emptied inside swipeHits
        }
    }
}

///////////////////////////////////////////////////////////////////////////////
// Render

function drawBackground(){
    drawTile(cameraPos,getCameraSize(),forestTile);
}

// keep pixels square: one scale for the bear pictures
const BEAR_PX = BEAR_HEIGHT / BEAR_CROP;

function drawBear()
{
    let alpha = 1;
    if (decided && decided.result === 'win')
    {
        // the bear sits back with stars circling its head, then fades
        const t = winTime;
        alpha = clamp(1 - (t - 1.4) / 0.9, 0, 1);
        const info = bearSitTile;
        const h = 112 * BEAR_PX * 0.8, w = h * info.size.x / info.size.y;
        const pos = vec2(bear.x, BEAR_TOP - 1.6 - h / 2 + min(t, 0.4) * 1.0);
        drawTile(pos, vec2(w, h), info, rgb(1, 1, 1, alpha));
        const center = vec2(bear.x, pos.y + h * 0.5 - h * 0.27);
        for (let i = 0; i < 5; i++)
        {
            const a = time * 4 + i * PI * 2 / 5;
            const p = center.add(vec2(cos(a) * 3, sin(a) * 0.7));
            drawStar(p, 0.5, STAR_COLOR.scale(1, alpha), time * 3);
        }
        return;
    }

    // the head and shoulders, looming across the top, swaying and leaning into each swipe
    const info = (bear.swipeTimer > 0 || bear.hitTimer > 0) ? bearSwipeTile : bearIdleTile;
    const w = info.size.x * BEAR_PX, h = info.size.y * BEAR_PX;
    const lean = bear.swipeTimer > 0 ? 0.35 : bear.hitTimer > 0 ? 0.7 : 0;
    const pos = vec2(bear.x + info.offsetX * BEAR_PX + (bear.side || 0) * lean * 0.4, BEAR_TOP - h / 2 - lean);
    const tilt = -bear.vx * 0.006 * (burstClearTimer > 0 || burstStartDelay > 0 ? 0 : 1);
    drawTile(pos, vec2(w, h), info, WHITE, tilt);
    // the cut-off body fades into shadow below the shoulders
    const bottom = BEAR_TOP - h - lean;
    drawRectGradient(vec2(bear.x, bottom + 0.8), vec2(w + 2, 1.8), rgb(.12, .05, .08, 0), rgb(.12, .05, .08, .75));
}

// five-point star, drawn as one simple outline (as in bear.html)
const STAR_POINTS = [];
for (let i = 0; i < 10; i++)
{
    const r = i % 2 ? 0.45 : 1;
    const a = i * PI / 5;
    STAR_POINTS.push(vec2(sin(a) * r, cos(a) * r));
}
function drawStar(pos, radius, color, angle)
{
    drawPoly(STAR_POINTS.map(p => p.scale(radius)), color, 0, BLACK, pos, angle);
}

function drawPaw(pos, angle = 0, alpha = 1, trail)
{
    const h = PAW_W * pawTile.size.y / pawTile.size.x;
    // motion streaks: where the paw has just been
    if (trail)
        for (let i = 1; i < trail.length; i++)
        {
            const a = alpha * 0.35 * (1 - i / trail.length);
            for (const off of [-0.6, 0, 0.6])
                drawLine(trail[i - 1].add(vec2(off, -0.6)), trail[i].add(vec2(off, -0.6)), 0.14, rgb(.95, .88, .75, a));
        }
    // the foreleg the paw hangs from, fading up into the dusk
    drawRectGradient(pos.add(vec2(0, h * 0.5 + 0.9)), vec2(PAW_W * 0.78, 1.8),
        rgb(.36, .2, .12, 0), rgb(.36, .2, .12, alpha), angle);
    drawTile(pos, vec2(PAW_W, h), pawTile, rgb(1, 1, 1, alpha), angle);
}

function drawStaff()
{
    const width=STAFF_HALF*2;
    drawTile(vec2(staffX,STAFF_Y),vec2(width,width*staffTile.size.y/staffTile.size.x),staffTile);
}

function drawVran()
{
    const info = vranTile;
    const h = VRAN_HEIGHT, w = h * info.size.x / info.size.y;
    // the staff crosses his chest; he shifts under it
    const pos = vec2(vranX + 0.4, STAFF_Y + 3.6 - h / 2);
    drawTile(pos, vec2(w, h), info);
}

// the claw marks picture, art/paws_claws.png, loaded apart from the engine so a missing
// file cannot stop the game starting; until (unless) it loads, the marks are drawn as lines
let clawImageReady = false;
const CLAW_IMAGE = typeof Image !== 'undefined' ? new Image() : null;
if (CLAW_IMAGE)
{
    CLAW_IMAGE.onload = () => { clawImageReady = CLAW_IMAGE.naturalWidth > 0; };
    CLAW_IMAGE.onerror = () => { clawImageReady = false; };
    CLAW_IMAGE.src = 'art/paws_claws.png';
}

// the picture, in screen space, about 40% of the screen wide, centred where the lines would be
function drawClawImage()
{
    if (!clawImageReady || clawFlash <= 0) return;
    const ctx = (typeof drawContext !== 'undefined' && drawContext) || mainContext;
    const W = mainCanvasSize.x;
    const w = W * 0.4, h = w * CLAW_IMAGE.naturalHeight / CLAW_IMAGE.naturalWidth;
    const c = worldToScreen(clawCenter);
    ctx.save();
    ctx.imageSmoothingEnabled = false;
    ctx.globalAlpha = min(1, clawFlash / 0.35);
    ctx.drawImage(CLAW_IMAGE, Math.round(c.x - w / 2), Math.round(c.y - h / 2), Math.round(w), Math.round(h));
    ctx.restore();
}

function drawClawMarks()
{
    if (clawFlash <= 0 || clawImageReady) return;
    const a = min(1, clawFlash / 0.35);
    const c = clawCenter;
    for (let i = -1; i <= 1; i++)
    {
        const o = vec2(i * 2.2, 0);
        drawLine(c.add(o).add(vec2(-5, 8)), c.add(o).add(vec2(3, -8)), 0.9, rgb(.3, 0, 0, a * .6));
        drawLine(c.add(o).add(vec2(-5, 8)), c.add(o).add(vec2(3, -8)), 0.55, CLAW_COLOR.scale(1, a));
    }
}

///////////////////////////////////////////////////////////////////////////////
// Game callbacks

function gameInit()
{
    cameraPos = vec2(0, 0);

    // pictures, drawn without smoothing (pixel art; no textureGenerator.js here)
    const whole = i => new TileInfo(vec2(), textureInfos[i] ? textureInfos[i].size : vec2(1), textureInfos[i]);
    // head and shoulders only; offsetX centres each frame on the bear's own middle
    const crop = (i, cx, imgW) =>
    {
        const t = new TileInfo(vec2(), vec2(imgW, BEAR_CROP), textureInfos[i]);
        t.offsetX = imgW / 2 - cx;
        return t;
    };
    bearIdleTile  = crop(0, 66.5, 139);    // P3BRA1, facing the viewer
    bearSwipeTile = crop(1, 68.5, 138);    // P3BRB1, facing the viewer, snarling, paw forward
    bearSitTile   = whole(2);              // P3BRF0, sitting back
    // the paw: cropped from P3BRE0, its front-left paw, claws down
    pawTile = new TileInfo(vec2(17, 86), vec2(28, 25), textureInfos[3]);
    vranTile = whole(4);                   // P3CLK0 knocked back, dropped staff erased

    forestTile=whole(5);staffTile=whole(6);
    Arcade.art('paws-ready','Catch the paws');
    Arcade.ready(TIME_LIMIT+INTRO_TIME,()=>{if(!decided)decide('lose');finishGame();});

    startGame();
    gameState = 'intro';
    stateTimer = INTRO_TIME;
}

function gameUpdate()
{
    // camera back to the middle each frame, so the gameFx screen shake nudges cleanly
    cameraPos = vec2(0, 0);
    if(Arcade.ended || gameState==='over')return;

    const dt = timeDelta;
    if (lineTimer !== Infinity && lineTimer > 0)
    {
        lineTimer -= dt;
        if (lineTimer <= 0) lineText = '';
    }
    if (clawFlash > 0) clawFlash -= dt;
    for (let i = recoils.length; i--;)
    {
        const r = recoils[i];
        r.t += dt;
        r.pos.y += dt * 9;
        if (r.t > 0.35) recoils.splice(i, 1);
    }
    vranX = lerp(vranX, staffX, 1 - Math.pow(0.02, dt));

    if (gameState === 'intro')
    {
        stateTimer -= dt;
        updateStaff(dt);
        if (stateTimer <= 0)
            gameState = 'playing';
        return;
    }

    if (gameState === 'outro')
    {
        winTime += dt;
        stateTimer -= dt;
        if (stateTimer <= 0)
            finishGame();
        return;
    }

    // the clock runs until the outcome is decided
    playTime += dt;
    if (playTime >= TIME_LIMIT)
    {
        playTime = TIME_LIMIT;
        decide('lose');
        paws = [];
        finishGame();
        return;
    }

    if (missFreezeTimer > 0)
    {
        missFreezeTimer -= dt;
        updateStaff(dt);
        updateBear(dt);
        return;
    }

    if (burstClearTimer > 0)
    {
        burstClearTimer -= dt;
        if (burstClearTimer <= 0) startBurst(burst + 1);
        updateStaff(dt);
        updateBear(dt);
        return;
    }

    updateStaff(dt);
    updateBear(dt);
    updatePaws(dt);
    checkBurstClear();
}

function gameUpdatePost() {}

function gameRender()
{
    drawBackground();
    drawBear();
    drawVran();
    for (const r of recoils)
        drawPaw(r.pos, r.angle, 1 - r.t / 0.35);
    for (const p of paws)
        drawPaw(p.pos, p.angle || 0, 1, p.trail);
    drawStaff();
    drawClawMarks();

    // end: dim the scene, the last line stays on screen
    if (gameState === 'over')
        drawRect(vec2(0, 0), vec2(46, 28), rgb(0, 0, 0, 0.6));
}

function gameRenderPost(){
    drawClawImage();if(Arcade.ended)return;
    Arcade.counter(hearts+(hearts===1?' heart':' hearts')+' / '+swipesLeft()+' left');
    Arcade.art(recoils.length?'paws-block':paws.length?'paws-raised':'paws-ready',recoils.length?'Blocked':paws.length?'Paw falling':'Staff ready');
    Arcade.note(lineText || 'Burst '+(burst+1)+' of '+BURSTS);
}

engineInit(gameInit, gameUpdate, gameUpdatePost, gameRender, gameRenderPost, [
    'art/paws_bear_a.png',   // 0: P3BRA1, the bear facing the viewer, walking
    'art/paws_bear_b.png',   // 1: P3BRB1, facing the viewer, snarling, one paw forward
    'art/paws_bear_sit.png', // 2: P3BRF0, sitting back, facing the viewer
    'art/paws_bear_e.png',   // 3: P3BRE0, crouched forward; only its paw is drawn
    'art/paws_vran.png',     // 4: P3CLK0, Vran knocked back, head to the left (dropped staff erased)
    'art/forest.webp', 'art/staff.webp',
],Arcade.field);

