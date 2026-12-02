/* Adapted from LittleJS Arcade by Frank Force, MIT. See vendor/LittleJSArcade/LICENSE. */
'use strict';
const BEAR_COUNT=Arcade.intParam('bears',1,1,5);

// engine settings
gravity = vec2(0, -0.005);
canvasFixedSize = vec2(960, 540);
cameraScale = 24;

// gamepad: physical gamepad A flaps and the left stick steers (as in Jouster);
// the on-screen touch gamepad is off so taps reach the game as clicks
touchGamepadEnable = false;

///////////////////////////////////////////////////////////////////////////////
// Constants

const LEVEL_WIDTH = 38;
const LEVEL_HEIGHT = 22;
const FLAP_FORCE = 0.09;
const MAX_SPEED = 0.2;
const HORIZONTAL_ACCEL = 0.002;
const AIR_FRICTION = 0.999;
const GROUND_FRICTION = 0.94;
const WRAP_MARGIN = 1.5;

const TIME_LIMIT = 37;
const START_HEARTS = Arcade.skill < 3 ? 5 : 4;
const INTRO_TIME = 0.8;

// sprite heights in world units, and collision boxes matched to what is drawn
const VRAN_HEIGHT = 3.2;
const BEAR_HEIGHT = 4;
const VRAN_BOX = vec2(1.4, 3.0);
const BEAR_BOX = vec2(4.0, 3.7);

// a clash is decided by whose feet are higher; the margins favour Vran a little
const WIN_MARGIN = [.12,.22,.32,.42,.52][Arcade.skill-1];    // Vran's feet this far above the bear's: bear thrown off
const LOSE_MARGIN = [1.9,1.7,1.5,1.35,1.2][Arcade.skill-1];   // bear's feet this far above Vran's: bear lands on him

// lines (never quotation marks on screen)
const LINE_PINNED  = "JAKE: He's on top of you, dude.";
const LINE_WIN     = "VRAN: Even bears won't mess with it.";   // the game expects the bears line at the end
const LINE_LOSE    = "JAKE: That's not real, dude. That happened.";
const LINE_JUMPING = "JAKE: You're just jumping, dude.";
const BEAM_COLOR = rgb(.62, .82, 1, .9);   // the pale blue of a mind beam
let flapExplained = false;

// Colors
const SNOW_COLOR = hsl(0.58, 0.25, 0.95);
const STAR_COLOR = hsl(0.14, 1, 0.6);

// Game state
let player;
let bear;                 // the one bear on screen (or null between bears)
let platforms = [];
let hearts = START_HEARTS;
let bearsCleared = 0;
let bearIndex = 0;        // which bear is on screen, 0-based
let gameState = 'intro';  // intro, playing, squash, outro, over
let stateTimer = 0;
let playTime = 0;
let nextBearTimer = 0;
let lineText = '';
let lineTimer = 0;
let decided = null;       // {result, hearts, seconds} once the outcome is known
let lastTouchTime = -1e9; // so a tap can be told apart from a mouse click


// Sprites
let vranTiles, bearTiles, bearDownTile, forestTile, ledgeTile;

addEventListener('touchstart', () => { lastTouchTime = performance.now(); }, {capture: true, passive: true});

///////////////////////////////////////////////////////////////////////////////
// Platform class: snowy rock ledges

class Platform
{
    constructor(x, y, width, height = 0.6)
    {
        this.pos = vec2(x, y);
        this.size = vec2(width, height);
    }

    render()
    {
        drawTile(this.pos,this.size,ledgeTile);
    }
}

///////////////////////////////////////////////////////////////////////////////
// Rider class (Vran and the bears)

class Rider
{
    constructor(x, y, isPlayer = false)
    {
        this.pos = vec2(x, y);
        this.vel = vec2(0, 0);
        this.isPlayer = isPlayer;
        this.size = isPlayer ? VRAN_BOX : BEAR_BOX;
        this.drawHeight = isPlayer ? VRAN_HEIGHT : BEAR_HEIGHT;
        this.facingRight = true;
        this.flapTimer = 0;
        this.grounded = false;
        this.invulnerable = 0;
        this.squash = 0;          // >0 while flattened under a bear
        this.flapForce = FLAP_FORCE;
        this.maxSpeed = MAX_SPEED;

        // bear only
        this.aiTimer = 0;
        this.ai = null;
        this.dazed = false;
        this.dazeTime = 0;        // time spent sitting after landing
        this.alpha = 1;
    }

    update()
    {
        // Apply gravity
        this.vel.y += gravity.y;

        // Air and ground friction
        this.vel = this.vel.scale(AIR_FRICTION);
        if (this.grounded)
            this.vel.x *= GROUND_FRICTION;

        // Clamp speed
        this.vel.x = clamp(this.vel.x, -this.maxSpeed, this.maxSpeed);
        this.vel.y = clamp(this.vel.y, -MAX_SPEED * 1.5, MAX_SPEED);

        // Move
        this.pos = this.pos.add(this.vel);

        // Screen wrapping (horizontal)
        if (this.pos.x < -WRAP_MARGIN)
            this.pos.x = LEVEL_WIDTH + WRAP_MARGIN;
        else if (this.pos.x > LEVEL_WIDTH + WRAP_MARGIN)
            this.pos.x = -WRAP_MARGIN;

        // Platform collision
        this.grounded = false;
        for (const platform of platforms)
        {
            if (this.vel.y <= 0 && this.checkPlatformCollision(platform))
            {
                this.pos.y = platform.pos.y + platform.size.y / 2 + this.size.y / 2;
                this.vel.y = 0;
                this.grounded = true;
            }
        }

        // safety net: the ground runs the full width, but never lose anyone
        if (this.pos.y < -2)
        {
            this.pos.y = LEVEL_HEIGHT - 4;
            this.vel = vec2();
        }

        // Ceiling bounce
        const ceiling = LEVEL_HEIGHT - this.size.y / 2 - 0.3;
        if (this.pos.y > ceiling)
        {
            this.pos.y = ceiling;
            this.vel.y = -abs(this.vel.y) * 0.5;
        }

        // Update timers
        if (this.flapTimer > 0) this.flapTimer -= timeDelta;
        if (this.invulnerable > 0) this.invulnerable -= timeDelta;
    }

    feetY() { return this.pos.y - this.size.y / 2; }

    checkPlatformCollision(platform)
    {
        const feetY = this.feetY();
        const prevFeetY = feetY - this.vel.y;
        const platformTop = platform.pos.y + platform.size.y / 2;

        if (prevFeetY >= platformTop - 0.1 && feetY <= platformTop + 0.1)
        {
            if (abs(this.pos.x - platform.pos.x) < platform.size.x / 2 + this.size.x / 2 - 0.3)
                return true;
        }
        return false;
    }

    flap()
    {
        this.vel.y = this.flapForce;
        this.flapTimer = 0.15;
        this.grounded = false;

        if (this.isPlayer)
        {
            // He is not flying: each press is a mind beam fired at the ground, which kicks him upward.
            spawnBurst(vec2(this.pos.x, this.feetY()), BEAM_COLOR, 10, .12, .4, .2, 1.0);
            if (!flapExplained && gameState === 'playing')
            {
                flapExplained = true;
                showLine(LINE_JUMPING, 2.2);
            }
        }
    }

    moveHorizontal(dir)
    {
        this.vel.x += dir * HORIZONTAL_ACCEL;
        if (dir !== 0) this.facingRight = dir > 0;
    }

    render()
    {
        if (this.alpha <= 0) return;
        const flicker = (this.invulnerable > 0 && sin(time * 20) > 0) ? 0.45 : 1;
        const color = rgb(1, 1, 1, this.alpha * flicker);

        // pick the frame: two frames alternate, fast in the air (the flap),
        // slower when walking, still when standing
        const frames = this.isPlayer ? vranTiles : bearTiles;
        let tileInfo;
        if (this.dazed && (this.grounded || this.dazeTime > 0))
            tileInfo = bearDownTile;
        else if (!this.grounded)
            tileInfo = frames[(time / (this.flapTimer > 0 ? 0.07 : 0.14) | 0) % 2];
        else if (abs(this.vel.x) > 0.01)
            tileInfo = frames[(time / 0.2 | 0) % 2];
        else
            tileInfo = frames[0];

        // keep pixels square: one scale per sprite set, width from each frame
        let h = this.drawHeight;
        let w = h * tileInfo.size.x / tileInfo.size.y;
        if (this.squash > 0)
        {
            h *= 0.45;
            w *= 1.35;
        }
        const bottom = this.feetY();
        // Vran's sprite is drawn facing left and the bear's facing right, so they mirror opposite ways
        const mirror = this.isPlayer ? this.facingRight : !this.facingRight;
        drawTile(vec2(this.pos.x, bottom + h / 2), vec2(w, h), tileInfo, color, 0, mirror);

        // a beaten bear sits with a ring of small stars circling its head
        if (this.dazed && this.dazeTime > 0)
        {
            const center = vec2(this.pos.x, bottom + BEAR_HEIGHT * 0.7);
            for (let i = 0; i < 5; i++)
            {
                const a = time * 4 + i * PI * 2 / 5;
                const p = center.add(vec2(cos(a) * 1.3, sin(a) * 0.35));
                drawStar(p, 0.27, STAR_COLOR.scale(1, this.alpha), time * 3);
            }
        }
    }
}

// five-point star, drawn as one simple (non-crossing) outline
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

///////////////////////////////////////////////////////////////////////////////
// Combat system

function checkJoustCombat()
{
    if (!player || !bear || bear.dazed) return;
    if (player.invulnerable > 0) return;
    if (!isOverlapping(player.pos, player.size, bear.pos, bear.size)) return;

    // Determine winner by height: whoever's feet are higher
    const heightDiff = player.feetY() - bear.feetY();

    if (heightDiff > WIN_MARGIN)
        bearThrownOff();
    else if (heightDiff < -LOSE_MARGIN)
        bearLandsOnVran();
    else
    {
        // Draw - both bounce away
        const bounceDir = sign(player.pos.x - bear.pos.x) || 1;
        player.vel.x = bounceDir * 0.06;
        bear.vel.x = -bounceDir * 0.05;
        player.vel.y = 0.04;
        bear.vel.y = 0.03;
    }
}

function bearThrownOff()
{
    bear.dazed = true;
    bear.dazeTime = 0;
    bear.grounded = false;
    bear.vel = vec2(sign(bear.pos.x - player.pos.x) * 0.02, -0.12);
    bearsCleared++;

    spawnBurst(bear.pos.add(vec2(0, bear.size.y / 2)), SNOW_COLOR, 14, .16, .6, .15, 1.2);

    // Bounce player up slightly
    player.vel.y = 0.07;

    if (bearsCleared >= BEAR_COUNT)
    {
        decide('win');
        gameState = 'outro';
        stateTimer = 1.8;
    }
}

function bearLandsOnVran()
{
    hearts--;
    gameState = 'squash';
    stateTimer = 0.9;
    player.squash = 1;
    player.vel = vec2();
    bear.vel = vec2();
    // sit the bear on the flattened wizard
    bear.pos = vec2(player.pos.x, player.feetY() + VRAN_HEIGHT * 0.45 + bear.size.y / 2);

    spawnBurst(vec2(player.pos.x, player.feetY()), SNOW_COLOR, 18, .2, .7, .18, 2.5);

    if (hearts <= 0)
    {
        decide('lose');
    }
    else
        showLine(LINE_PINNED, 2.2);
}

///////////////////////////////////////////////////////////////////////////////
// Bear AI: each bear a little quicker than the last; the first is slow and
// flaps rarely

function bearSettings(i)
{
    i = Math.max(-.75,i*.45 + (Arcade.skill-3)*.3);
    const thinkMin = max(0.25, 0.6 - 0.15 * i);
    return {
        thinkMin,
        thinkMax: thinkMin + 0.35,
        chaseFlap: min(0.95, 0.6 + 0.15 * i), // chance to flap at a think when Vran is above
        idleFlap: min(0.4, 0.1 + 0.08 * i),   // chance to flap at a think anyway
        pounce: min(0.98, 0.8 + 0.1 * i),     // chance to hop at a think when close and not above him
        walk: 3 + 0.8 * i,                    // push per frame while walking on the ground
        airFlap: 0.012 + 0.008 * i,           // chance per frame to flap while airborne
        push: 1.6 + 0.6 * i,                  // horizontal push at a think
        rear: min(0.3, 0.1 + 0.06 * i),       // chance per frame to rear up when Vran hovers just above
        rearRest: max(0.9, 1.6 - 0.3 * i),    // seconds before it can rear again: the player's opening
        maxSpeed: min(0.18, 0.1 + 0.03 * i),
        flapForce: min(0.095, 0.085 + 0.005 * i),
    };
}

function updateBearAI(enemy)
{
    if (!player || enemy.dazed) return;
    const ai = enemy.ai;

    enemy.aiTimer -= timeDelta;
    if (enemy.aiTimer <= 0)
    {
        enemy.aiTimer = rand(ai.thinkMin, ai.thinkMax);

        // Simple AI: try to get above the player
        const dx = player.pos.x - enemy.pos.x;
        const dy = player.feetY() - enemy.feetY();

        // Horizontal movement toward player
        if (abs(dx) > 2)
            enemy.moveHorizontal(sign(dx) * ai.push);

        // Flap to get higher or chase
        if ((dy > 0.5 && rand() < ai.chaseFlap) || rand() < ai.idleFlap)
            enemy.flap();
        // The pounce: close to Vran and not yet clearly above him, hop up so as
        // to come down on top. Without this a bear only ever bumps into him.
        // (One flap lifts a bear only about half a unit, so the pounce is a real
        // jump, sized so that it comes down on him from just inside its range.)
        else if (enemy.grounded && abs(dx) < 2.7 + enemy.maxSpeed * 40
            && dy > -(LOSE_MARGIN + 0.6) && rand() < ai.pounce)
        {
            enemy.vel.y = 0.14;
            enemy.vel.x = sign(dx) * enemy.maxSpeed;
            enemy.flapTimer = 0.3;
            enemy.grounded = false;
            enemy.facingRight = dx > 0;
        }
    }

    // Random flapping to stay aloft
    if (!enemy.grounded && rand() < ai.airFlap)
        enemy.flap();

    // Rearing up: a bear on the ground with Vran hovering just over it does not sit and wait to be
    // landed on. It rears, which can carry it above him. Then it needs a moment before it can do it again,
    // and that moment is the player's opening.
    enemy.rearCooldown = max(0, (enemy.rearCooldown || 0) - timeDelta);
    {
        const ddx = player.pos.x - enemy.pos.x;
        const ddy = player.feetY() - enemy.feetY();
        if (enemy.grounded && enemy.rearCooldown <= 0 && abs(ddx) < 5 && ddy > 0.6 && ddy < 6
            && rand() < ai.rear)
        {
            enemy.vel.y = min(0.19, 0.05 + Math.sqrt(2 * 0.005 * (ddy + LOSE_MARGIN + 0.4)));
            enemy.grounded = false;
            enemy.flapTimer = 0.3;
            enemy.rearCooldown = ai.rearRest;
        }
    }

    // Move toward player. On the ground the friction eats a gentle push (a bear
    // took minutes to cross), so a walking bear pushes much harder than a flying one.
    const dx = player.pos.x - enemy.pos.x;
    enemy.moveHorizontal(sign(dx) * (enemy.grounded ? ai.walk : 0.1));
}

function updateDazedBear(enemy)
{
    // drops until it lands, then sits (after 2.5 s of falling it sits anyway)
    enemy.fallTime = (enemy.fallTime || 0) + timeDelta;
    if (enemy.grounded || enemy.dazeTime > 0 || enemy.fallTime > 2.5)
        enemy.dazeTime += timeDelta;

    // sits with stars for a second, then fades
    if (enemy.dazeTime > 1)
        enemy.alpha = 1 - (enemy.dazeTime - 1) / 0.6;
    if (enemy.alpha <= 0)
    {
        bear = null;
        nextBearTimer = 0.5;
    }
}

function spawnBear()
{
    // the bear comes in on the side away from Vran, standing on the ground
    const onRight = !player || player.pos.x < LEVEL_WIDTH / 2;
    const x = onRight ? LEVEL_WIDTH - 4 : 4;
    bear = new Rider(x, groundTop() + BEAR_BOX.y / 2, false);
    bear.ai = bearSettings(bearIndex);
    bear.maxSpeed = bear.ai.maxSpeed;
    bear.flapForce = bear.ai.flapForce;
    bear.facingRight = !onRight;
    bear.aiTimer = 0.8;   // a breath before it starts moving

}

///////////////////////////////////////////////////////////////////////////////
// Particle system

// One-shot bursts via the engine's ParticleEmitter (as in Jouster)
function spawnBurst(pos, color, count, speed, life, size, cone)
{
    const fade = rgb(color.r, color.g, color.b, 0);
    new ParticleEmitter(
        pos, 0,              // pos, angle
        0,                   // emitSize (point)
        count/400, 400,      // emitTime, emitRate -> ~count particles
        cone,                // emitConeAngle (upward fan)
        undefined,           // tileInfo (untextured square)
        color, color,        // colorStartA/B
        fade, fade,          // colorEndA/B (fade alpha to 0)
        life,                // particleTime
        size, size,          // sizeStart, sizeEnd (constant)
        speed,               // speed (world units per frame)
        0, 1, 1,             // angleSpeed, damping (none), angleDamping
        .3,                  // gravityScale
        0,                   // particleConeAngle (axis-aligned squares)
        .15,                 // fadeRate
        .4,                  // randomness
        false, false         // collideLevel, additive
    );
}

///////////////////////////////////////////////////////////////////////////////
// Level setup

function createPlatforms()
{
    platforms = [];

    // Ground: one snowy shelf the full width (nothing to fall into here)
    platforms.push(new Platform(LEVEL_WIDTH / 2, 0.2, LEVEL_WIDTH + 2 * WRAP_MARGIN + 2, 1.6));

    // Ledges
    platforms.push(new Platform(7, 6, 8));
    platforms.push(new Platform(LEVEL_WIDTH - 7, 6, 8));
    platforms.push(new Platform(LEVEL_WIDTH / 2, 10.5, 10));
    platforms.push(new Platform(5, 15, 6));
    platforms.push(new Platform(LEVEL_WIDTH - 5, 15, 6));
}

function groundTop() { return platforms[0].pos.y + platforms[0].size.y / 2; }

function renderBackground(){
    drawTile(cameraPos,getCameraSize(),forestTile);
}

///////////////////////////////////////////////////////////////////////////////
// Lines and result hand-off

function showLine(text, duration = Infinity)
{
    lineText = text;
    lineTimer = duration;
}

function decide(result)
{
    if (decided) return;
    const assisted = thirdTryPass('bear', result === 'win');
    decided = {
        result: assisted ? 'win' : result,
        assisted,
        hearts: max(0, hearts),
        seconds: round(min(TIME_LIMIT, max(0, Arcade.seconds() - INTRO_TIME)) * 10) / 10
    };
    showLine(decided.result === 'win' ? LINE_WIN : LINE_LOSE);
}

function finishGame()
{
    gameState = 'over';
    const win=decided.result==='win';
    Arcade.art(win?'bear-free':'bear-pin',win?'Vran breaks free':'The bear pins Vran');
    const title = decided.assisted ? 'Third try. You pass.' : win ? 'Bear thrown off' : 'Pinned';
    Arcade.finish({result:decided.result,hearts:decided.hearts,seconds:decided.seconds},title,win?LINE_WIN:LINE_LOSE);
}

function resetPositions()
{
    player = new Rider(4, groundTop() + VRAN_BOX.y / 2, true);
    player.invulnerable = 2.4;
    spawnBear();
}

///////////////////////////////////////////////////////////////////////////////
// Game callbacks

function gameInit()
{
    cameraPos = vec2(LEVEL_WIDTH / 2, LEVEL_HEIGHT / 2);

    // whole-image tiles, drawn without smoothing (pixel art)
    const whole = i => tile(0, textureInfos[i].size, i);
    vranTiles = [whole(0), whole(1)];
    bearTiles = [whole(2), whole(3)];
    bearDownTile = whole(4);

    forestTile=whole(5);ledgeTile=whole(6);
    createPlatforms();
    Arcade.art('bear-pin','Get above the bear');
    Arcade.ready(TIME_LIMIT+INTRO_TIME,()=>{
        if(!decided)decide('lose');
        finishGame();
    });

    // intro: Vran on the left, the first bear on the right, two lines
    hearts = START_HEARTS;
    bearsCleared = 0;
    bearIndex = 0;
    player = new Rider(4, groundTop() + VRAN_BOX.y / 2, true);
    spawnBear();
    gameState = 'intro';
    stateTimer = INTRO_TIME;
}

function gameUpdate()
{
    if (Arcade.ended || gameState === 'over') return;

    if (lineTimer !== Infinity && lineTimer > 0)
    {
        lineTimer -= timeDelta;
        if (lineTimer <= 0) lineText = '';
    }

    if (gameState === 'intro')
    {
        stateTimer -= timeDelta;
        if (stateTimer <= 0)
            gameState = 'playing';
        return;
    }

    // the clock runs until the outcome is decided
    if (!decided)
    {
        playTime += timeDelta;
        if (playTime >= TIME_LIMIT)
        {
            playTime = TIME_LIMIT;
            decide('lose');
            finishGame();
            return;
        }
    }

    if (gameState === 'squash')
    {
        // brief squash under the bear, then both back to opposite sides
        stateTimer -= timeDelta;
        if (stateTimer <= 0)
        {
            if (decided)
                finishGame();
            else
            {
                resetPositions();
                gameState = 'playing';
            }
        }
        return;
    }

    // Player input (none once the outcome is decided)
    if (gameState === 'playing')
    {
        // Flapping - gamepad: A button (0) flaps as a tap, same as keyboard/mouse
        const tapped = mouseWasPressed(0);
        const lift = keyIsDown('Space') || keyIsDown('ArrowUp') || keyIsDown('KeyW') || mouseIsDown(0) || gamepadIsDown(0);
        if (tapped || (lift && player.flapTimer<=0)) player.flap();

        // a tap on the left or right half of the screen also nudges him that way
        if (tapped && performance.now() - lastTouchTime < 600)
        {
            const dir = mousePosScreen.x < mainCanvasSize.x / 2 ? -1 : 1;
            player.vel.x += dir * 0.06;
            player.facingRight = dir > 0;
        }

        // Horizontal movement - keys A/D or arrows; gamepad left stick merged in
        let move = keyDirection('ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight');
        if (keyIsDown('KeyA')) move = move.add(vec2(-1, 0));
        if (keyIsDown('KeyD')) move = move.add(vec2(1, 0));
        const stick = gamepadStick(0);
        if (stick.lengthSquared() > .04) move = move.add(stick);
        if (!move.x && usingMouseInput()) move.x=clamp((mousePos.x-player.pos.x)/2,-1,1);
        const moveDir = clamp(move.x, -1, 1);
        if (moveDir !== 0)
            player.moveHorizontal(moveDir);
    }

    // Update player
    player.update();

    // Update the bear
    if (bear)
    {
        if (bear.dazed)
        {
            bear.update();
            updateDazedBear(bear);
        }
        else
        {
            updateBearAI(bear);
            bear.update();
        }
    }

    // Combat
    if (gameState === 'playing')
        checkJoustCombat();

    // next bear
    if (!bear && gameState === 'playing')
    {
        nextBearTimer -= timeDelta;
        if (nextBearTimer <= 0)
        {
            bearIndex++;
            spawnBear();
        }
    }

    if (gameState === 'outro')
    {
        stateTimer -= timeDelta;
        if (stateTimer <= 0)
            finishGame();
    }
}

function gameUpdatePost()
{
    cameraPos = vec2(LEVEL_WIDTH / 2, LEVEL_HEIGHT / 2);
}

function gameRender()
{
    renderBackground();

    // Draw platforms
    for (const platform of platforms)
        platform.render();

    // Draw Vran, then the bear (so a bear on top of him is drawn over him)
    if (player)
        player.render();
    if (bear)
        bear.render();

    // end: dim the scene, the last line stays on screen
    if (gameState === 'over')
        drawRect(cameraPos, getCameraSize().add(vec2(4)), rgb(0, 0, 0, 0.6));
}

function gameRenderPost(){
    if(Arcade.ended)return;
    Arcade.counter(hearts+(hearts===1?' heart':' hearts')+(BEAR_COUNT>1?' / '+(BEAR_COUNT-bearsCleared)+' left':''));
    const lifted=player && !player.grounded && gameState==='playing';
    Arcade.art(lifted?'bear-push':'bear-pin','Bear grapple');
    Arcade.note(lineText || (gameState==='intro'?'VRAN: Wolverine.':'Release to land on the bear.'));
}

engineInit(gameInit, gameUpdate, gameUpdatePost, gameRender, gameRenderPost, [
    'art/bear_vran1.png',     // 0: Vran in his cloak, side view, stride 1
    'art/bear_vran2.png',     // 1: Vran, stride 2
    'art/bear_bear1.png',     // 2: bear walking, side view, frame 1
    'art/bear_bear2.png',     // 3: bear walking, frame 2
    'art/bear_bear_down.png', // 4: bear lying down, beaten
    'art/forest.webp', 'art/ledge.webp',
],Arcade.field);

