// VRANQUEST arcade: what both mini-games share (written for VRANQUEST, not part of LittleJS Arcade).
//  - VRK.param(name)          a value from the page address (?hole=jeff)
//  - VRK.text(...)            the game's own pixel speech lettering (font/vpx.png, packed from mod/fonts/vpx)
//  - VRK.panel(...)           the game's dark blue box with the thin brass line
//  - VRK.finish(result, ...)  shows the end lines for a moment, then tells the page good, fair or miss
//                             (window.parent.postMessage {type:'vrk-arcade', game, which, result}) and stops
//  - ?auto=good|fair|miss     ends at once with that result (for testing the bridge without playing)
'use strict';

const VRK = (() =>
{
    const q = new URLSearchParams(location.search);
    const CREAM = '#f4ead2', GOLD = '#f2c85a', PALE = '#8a9ac8', PINK = '#e87a9a', BOX = '#0a0e22', BRASS = '#9c7a3c';

    // ---- the pixel font -------------------------------------------------------------------------------------
    const fontImg = new Image();
    let fontReady = false;
    fontImg.onload = () => fontReady = true;
    fontImg.src = new URL('../font/vpx.png', document.currentScript.src).href;   // arcade/font, wherever the page is
    const tinted = {};
    function tint(color)
    {
        if (tinted[color]) return tinted[color];
        if (!fontReady) return null;
        const c = document.createElement('canvas');
        c.width = fontImg.width; c.height = fontImg.height;
        const x = c.getContext('2d');
        x.drawImage(fontImg, 0, 0);
        x.globalCompositeOperation = 'source-in';
        x.fillStyle = color;
        x.fillRect(0, 0, c.width, c.height);
        return tinted[color] = c;
    }
    function glyph(ch)
    {
        const F = window.VPX_FONT; if (!F) return null;
        return F.glyphs[ch.codePointAt(0)] || F.glyphs[ch.toUpperCase().codePointAt(0)] || F.glyphs[63];
    }
    function textWidth(s, scale)
    {
        let w = 0;
        for (const ch of s) { const g = glyph(ch); w += ((g ? g[1] : 6) + 1) * scale; }
        return w - scale;
    }
    // draw s in screen pixels; align 'center' | 'left' | 'right'; a dark shadow one pixel down-right
    function text(s, x, y, scale = 4, color = CREAM, align = 'center', ctx = mainContext, shadow = true)
    {
        const F = window.VPX_FONT; if (!F) return;
        const img = tint(color), sh = shadow ? tint('#05060c') : null; if (!img) return;
        const w = textWidth(s, scale);
        let cx = align === 'center' ? x - w / 2 : align === 'right' ? x - w : x;
        cx = Math.round(cx); y = Math.round(y - F.height * scale / 2);
        ctx.save();
        ctx.imageSmoothingEnabled = false;
        for (const ch of s)
        {
            const g = glyph(ch);
            if (g)
            {
                if (sh) ctx.drawImage(sh, g[0], 0, g[1], F.height, cx + scale, y + scale, g[1] * scale, F.height * scale);
                ctx.drawImage(img, g[0], 0, g[1], F.height, cx, y, g[1] * scale, F.height * scale);
            }
            cx += ((g ? g[1] : 6) + 1) * scale;
        }
        ctx.restore();
    }
    // wrap s into lines no wider than maxW pixels
    function wrap(s, maxW, scale)
    {
        const out = []; let line = '';
        for (const word of s.split(' '))
        {
            const t = line ? line + ' ' + word : word;
            if (line && textWidth(t, scale) > maxW) { out.push(line); line = word; }
            else line = t;
        }
        if (line) out.push(line);
        return out;
    }
    // the game's box: dark blue, a thin brass line inside the edge
    function panel(x, y, w, h, alpha = .94, ctx = mainContext)
    {
        ctx.save();
        ctx.globalAlpha = alpha;
        ctx.fillStyle = BOX; ctx.fillRect(x, y, w, h);
        ctx.globalAlpha = 1;
        ctx.strokeStyle = BRASS; ctx.lineWidth = 3;
        ctx.strokeRect(x + 6.5, y + 6.5, w - 13, h - 13);
        ctx.restore();
    }

    // ---- ending ---------------------------------------------------------------------------------------------
    let ended = false, endAt = 0, endLines = [], endResult = '', sent = false;
    const game = document.documentElement.dataset.game || 'arcade';
    const which = q.get('hole') || q.get('which') || '';
    const HOLD_END = 3.2;   // seconds the end lines stay up

    function finish(result, lines)
    {
        if (ended) return;
        ended = true;
        endResult = result;
        endLines = lines || [];
        endAt = timeReal;
        console.log('VRKARCADE-PAGE end ' + game + ' ' + which + ' ' + result);
    }
    function send()
    {
        if (sent) return;
        sent = true;
        const msg = {type: 'vrk-arcade', game, which, result: endResult};
        console.log('VRKARCADE-PAGE send ' + JSON.stringify(msg));
        try { if (window.parent && window.parent !== window) window.parent.postMessage(msg, location.origin); } catch (e) {}
        window.VRK_RESULT = msg;    // for a test page that opens the game on its own
    }
    // the end card, drawn over everything; called by the game from gameRenderPost
    function drawEnd()
    {
        if (!ended) return;
        const t = timeReal - endAt;
        const a = Math.min(1, t / .35);
        const W = mainCanvasSize.x, H = mainCanvasSize.y;
        const scale = 5, lh = 16 * scale * 1.25;
        const lines = [];
        for (const L of endLines) for (const s of wrap(L.text, W * .7, scale)) lines.push({text: s, color: L.color || CREAM});
        const bh = lines.length * lh + 90, bw = W * .78;
        mainContext.save();
        mainContext.globalAlpha = a;
        panel((W - bw) / 2, (H - bh) / 2, bw, bh);
        lines.forEach((L, i) => text(L.text, W / 2, (H - bh) / 2 + 45 + lh * (i + .5), scale, L.color));
        mainContext.restore();
        if (t > HOLD_END) send();
    }

    // ?auto=good|fair|miss: end at once with that result
    const auto = q.get('auto');
    function autoCheck(lines)
    {
        if (!auto || ended || timeReal < 1.2) return;
        finish(auto, lines[auto] || [{text: auto}]);
    }

    return {param: n => q.get(n), text, textWidth, wrap, panel, finish, drawEnd, autoCheck,
        isEnded: () => ended, CREAM, GOLD, PALE, PINK, BOX, BRASS, game, which};
})();
