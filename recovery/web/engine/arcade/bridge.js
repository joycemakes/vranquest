// VRANQUEST arcade bridge (dev10): lays a web mini-game over the engine canvas when the engine asks for one, and
// hands the result back to the engine. Loaded by the engine page before script.js; script.js's print() passes every
// line the engine prints to VrkArcadeBridge.onPrint.
//
// Out:  the engine prints   VRKARCADE <game> <which>   (or the mini-game team's form   VRQ_MINIGAME <game> <which>).
//       The page puts arcade/<page>.html?hole=<hole> in an iframe over #canvas, lets go of the mouse, and gives the
//       iframe the keyboard, so the engine gets no input (the ZScript side also freezes the world and the player).
//   The marker's third word is the game's difficulty (1-5), passed on as skill=N.
//   game: aim or beam -> beam.html; bear -> bear.html; paws -> paws.html (win -> good, lose -> miss); desk -> desk.html
//   (the finale's six papers: good -> good, bad -> miss).  which (beam only): passport/jeff/editor/pm/OTTAWA, passed as
//   hole=...&target=... (see HOLES).
// Back: the mini-game posts {type:'vrq-minigame', game, result, ...} (or {type:'vrk-arcade', result}) to this window.
//       result clean/win/good -> good, delivered/fair -> fair, garbled/lose/miss -> miss.
//       The page removes the iframe, focuses the canvas and presses the key the mod binds for that result
//       (keyconf.arc: F15 good, F14 fair, F13 miss; second set keypad 9, 8, 7), which sets vrk_arcade_result.
//   The engine prints   VRKARCADE close   when it gave up waiting; the overlay is then removed with nothing sent.
// Test switches in the engine page address (none is needed in normal play):
//   arcadepage=standin   open arcade/standin.html (two buttons) instead of the real game page
//   arcadeauto=good|fair|miss   passed on to the page as auto=... (pages that support it end at once with it)
//   swipes=N             passed on to paws.html (a shorter game, for tests)
//   arcaderoute=kp       answer with the keypad keys instead of F13-F15;  arcaderoute=none   answer nothing (timeout test)
// Sound: the iframe gets sound=1 only when the engine page itself has sound=1, and is created with allow="autoplay 'none'".
'use strict';
(function ()
{
    const P = new URLSearchParams(location.search);
    // form: the Quebec queue-number form (Jeff and the ticket machine); ski: the Scandinavia ski chase after Jake's
    // farewell in MAP03 (both from the ChatGPT handoff of 2 December 2026, merged by dev30)
    const PAGES = {aim: 'beam', beam: 'beam', bear: 'bear', paws: 'paws', desk: 'desk', form: 'form', ski: 'ski', chase: 'chase'};   // paws: a bear has him pinned
    // the overlay's own last-resort close, per game (the mod's VrkWebArcade timeout is 300 s for form, 180 s for ski)
    const WATCHDOG_FOR = {form: 305000, ski: 305000, chase: 305000};
    // dev30: beam.html now picks its picture and cup by target (minigames/HANDOVER.md "Beam targets"), so the bridge
    // passes hole (kept for the page's result) and an explicit target. The mod's words:
    //   passport (the Passport Office, po_scenes)  jeff (Quebec, pq_handler)  editor (Toronto, p5_scenes)
    //   pm (the Ottawa chamber, the dark wizard, p6_scenes)  OTTAWA (Part 2 The Blue Light, the Letter to Ottawa,
    //   vrk_home_scenes h_letter: the planes over Surrey, NOT the wizard). Any other word goes through as both, and
    //   the page knows its own names (planes, camera, demon, searchlight, jake, ...).
    const HOLES = {passport: ['surrey', 'prime-minister'], surrey: ['surrey', 'prime-minister'],
                   jeff: ['quebec', 'horns'], quebec: ['quebec', 'horns'],
                   editor: ['toronto', 'editor'], toronto: ['toronto', 'editor'],
                   pm: ['ottawa', 'wizard'], ottawa: ['ottawa', 'planes']};
    const RESULTS = {clean: 'good', win: 'good', good: 'good', delivered: 'fair', fair: 'fair',
                     garbled: 'miss', lose: 'miss', miss: 'miss', bad: 'miss'};   // bad: desk.html, papers misfiled
    // dev30: when the page itself is missing (404 or a server error) nothing could ever answer, so the overlay goes at
    // once and this is sent instead of leaving the player frozen for the engine's 100 s timeout. paws/bear: good (the
    // bear just gets off; a broken page never costs him). desk: fair, which the desk never sends itself (it says good
    // or bad), so the finale can tell "no page" apart. beam: fair (delivered), which every caller lets land.
    const PAGE_FAILED = {paws: 'good', bear: 'good'};
    const KEYS = {
        f:  {miss: ['F13', 124], fair: ['F14', 125], good: ['F15', 126]},
        kp: {miss: ['Numpad7', 103], fair: ['Numpad8', 104], good: ['Numpad9', 105]},
    };
    // last resort only: the engine's own 100 s timeout (counted in game tics, which can run slower than the clock)
    // normally ends the wait first and prints VRKARCADE close
    const WATCHDOG_MS = 180000;
    const CLOSE_DELAY_MS = 3500;  // the game's closing line stays on screen this long after its result message

    let frame = null, current = null, watchdog = 0;
    let endingControls = [];
    const misses = new Map();

    function campaignResult(result)
    {
        if (!['aim', 'beam', 'paws'].includes(current.game)) return result;
        const encounter = current.game === 'paws' ? 'paws' : 'beam-' + current.which.toLowerCase();
        if (result === 'miss')
        {
            const count = (misses.get(encounter) || 0) + 1;
            if (count < 3) { misses.set(encounter, count); return result; }
            result = 'good';
            log('third miss at ' + encounter + ': passed');
        }
        misses.delete(encounter);
        return result;
    }

    function log(s) { console.log('VRKARCADE-BRIDGE ' + s); }

    function canvas() { return document.getElementById('canvas'); }

    function onPrint(text)
    {
        if (typeof text !== 'string' || text.indexOf('VR') < 0) return;
        if (window.VrkSecretVision) window.VrkSecretVision.onPrint(text);
        // the engine's console lines carry terminal colour and cursor codes (ESC[...m, ESC 7, ESC 8): take them out
        const clean = text.replace(/\x1b\[[0-9;?]*[A-Za-z]|\x1b[78]/g, '');
        if (/VRKENDING (?:finalquote|blackout) /.test(clean) && endingControls.length === 0)
        {
            endingControls = ['btnFullScreen', 'btnControls', 'controlPrompt', 'fullscreenHint']
                .map(id => document.getElementById(id)).filter(Boolean)
                .map(node => ({node, visibility: node.style.visibility}));
            endingControls.forEach(({node}) => { node.style.visibility = 'hidden'; });
        }
        if (clean.includes('P6DBG the end: credits shown'))
        {
            endingControls.forEach(({node, visibility}) => { node.style.visibility = visibility; });
            endingControls = [];
        }
        const m = /(?:^|[^\w-])(?:VRKARCADE|VRQ_MINIGAME)\s+(\S+)(?:\s+(\S+))?(?:\s+([1-5]))?\s*$/.exec(clean);
        if (!m) return;
        if (m[1] === 'close') { log('engine gave up waiting: closing'); close(); return; }
        if (m[1] === 'result') return;          // the engine's own report of a result
        open(m[1], m[2] && m[2] !== '-' ? m[2] : '', m[3] || '');
    }

    function pageUrl(game, which, skill)
    {
        const page = P.get('arcadepage') || PAGES[game] || game;
        const q = new URLSearchParams();
        const w = (which || '').toLowerCase();
        const ht = HOLES[w] || (w ? [w, w] : null);
        if (ht) { q.set('hole', ht[0]); q.set('target', ht[1]); }
        q.set('game', game);
        if (skill) q.set('skill', skill);        // the game's difficulty, 1 to 5 (pages that use it: paws)
        if (P.get('sound') === '1') q.set('sound', '1');
        if (P.get('arcadeauto')) q.set('auto', P.get('arcadeauto'));
        if (P.get('swipes')) q.set('swipes', P.get('swipes'));   // test only: a shorter paws game
        return 'arcade/' + page + '.html?' + q.toString();
    }

    function open(game, which, skill)
    {
        if (frame) close();
        current = {game, which, skill, at: performance.now()};
        try { if (document.pointerLockElement) document.exitPointerLock(); } catch (e) {}
        const div = document.getElementById('canvasDiv') || canvas().parentNode;
        if (getComputedStyle(div).position === 'static') div.style.position = 'relative';
        frame = document.createElement('iframe');
        frame.setAttribute('allow', "autoplay 'none'");
        frame.setAttribute('title', 'mini-game');
        frame.style.cssText = 'position:absolute;left:0;top:0;width:100%;height:100%;border:0;z-index:20;background:#05060c;';
        frame.src = pageUrl(game, which, skill);
        frame.addEventListener('load', () => { try { frame.contentWindow.focus(); } catch (e) {} });
        div.appendChild(frame);
        try { canvas().blur(); frame.focus(); } catch (e) {}
        clearTimeout(watchdog);
        watchdog = setTimeout(() => { log('no answer from the mini-game: closing, engine will time out'); close(); }, WATCHDOG_FOR[game] || WATCHDOG_MS);
        log('open ' + game + ' ' + which + ' -> ' + frame.src);
        // dev30: is the page there at all? (a network error proves nothing: the engine's own timeout covers that)
        const f = frame, cur = current;
        try
        {
            fetch(frame.src, {method: 'HEAD', cache: 'no-store'}).then((r) =>
            {
                if (r.ok || r.status === 405 || frame !== f || cur.answered) return;
                cur.answered = true;
                const res = PAGE_FAILED[game] || 'fair';
                log('page missing (' + r.status + '): closing, sending ' + res);
                close();
                deliver(res);
            }).catch(() => {});
        } catch (e) {}
    }

    function close()
    {
        clearTimeout(watchdog);
        if (frame) { frame.remove(); frame = null; }
        current = null;
        const c = canvas();
        if (c) { try { window.focus(); c.focus(); } catch (e) {} }
    }

    // a key press (down, then up) on the canvas; it bubbles to the document and window, wherever SDL listens
    function press(code, keyCode)
    {
        const c = canvas() || document;
        const send = (type) =>
        {
            const ev = new KeyboardEvent(type, {code, key: code, bubbles: true, cancelable: true});
            Object.defineProperty(ev, 'keyCode', {get: () => keyCode});
            Object.defineProperty(ev, 'which', {get: () => keyCode});
            c.dispatchEvent(ev);
        };
        send('keydown');
        setTimeout(() => send('keyup'), 120);
    }

    function deliver(result)
    {
        const route = P.get('arcaderoute') || 'f';
        if (route === 'none') { log('result ' + result + ' NOT sent (arcaderoute=none)'); return; }
        const k = (KEYS[route] || KEYS.f)[result];
        if (!k) return;
        // a moment for the canvas to take the focus back, then the key
        setTimeout(() => { press(k[0], k[1]); log('result ' + result + ' sent as key ' + k[0]); }, 150);
    }

    window.addEventListener('message', (e) =>
    {
        if (!frame || e.source !== frame.contentWindow) return;      // only the overlay we opened
        const d = e.data;
        if (d && d.type === 'vrq-minigame-heartbeat' && current && !current.answered &&
            ['ski', 'chase'].includes(current.game) && d.game === current.game)
        {
            clearTimeout(watchdog);
            watchdog = setTimeout(() => { log('mini-game stopped responding'); close(); }, WATCHDOG_FOR[current.game]);
            press('F16', 127);
            return;
        }
        if (!d || (d.type !== 'vrq-minigame' && d.type !== 'vrk-arcade')) return;
        if (current && current.answered) return;                    // the first answer counts
        if (!Object.hasOwn(RESULTS, d.result)) return;
        const r = campaignResult(RESULTS[d.result]);
        log('message ' + JSON.stringify(d) + ' -> ' + r);
        if (current) current.answered = true;
        // the pages post the moment the result is decided, just as their closing line comes up: leave the overlay
        // up long enough to read it, then close and answer
        const f = frame;
        setTimeout(() => { if (frame === f) { close(); deliver(r); } }, CLOSE_DELAY_MS);
    });

    window.VrkArcadeBridge = {onPrint, open, close, deliver, press, isOpen: () => !!frame, current: () => current};
})();
