// VRANQUEST mini games: the game's own pixel lettering and speech box, so the pages match the rest of the game.
// The font is the game's pixel speech font (mod/fonts/vpx), as packed by the game side into font/vpx.png + vpx.js.
// The drawing follows the game side's web/engine/arcade/templates/vrkArcade.js (text, wrap, panel), so that
// swapping these pages onto that helper later is a rename.
//   VRQ.text(s, x, y, scale, color, align)   one line, in screen pixels (mainCanvasSize units), centred on y
//   VRQ.say(lines, cy, scale)                speech lines in the dark blue box with the thin brass line
//   VRQ.label(s, worldPos, scale, color)     queue a small label at a world position; VRQ.flushLabels() draws them
'use strict';

const VRQ = (() =>
{
    const CREAM = '#f4ead2', GOLD = '#f2c85a', PALE = '#8a9ac8', PINK = '#e87a9a', BOX = '#0a0e22', BRASS = '#9c7a3c';

    const fontImg = new Image();
    let fontReady = false;
    fontImg.onload = () => fontReady = true;
    fontImg.src = new URL('font/vpx.png', document.currentScript.src).href;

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
    function ctx2d() { return (typeof drawContext !== 'undefined' && drawContext) || mainContext; }

    // one line; a dark shadow one font pixel down and right
    function text(s, x, y, scale = 4, color = CREAM, align = 'center', shadow = true)
    {
        const F = window.VPX_FONT; if (!F) return;
        const img = tint(color), sh = shadow ? tint('#05060c') : null; if (!img) return;
        const ctx = ctx2d();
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
    function panel(x, y, w, h, alpha = .94)
    {
        const ctx = ctx2d();
        ctx.save();
        ctx.globalAlpha = alpha;
        ctx.fillStyle = BOX; ctx.fillRect(x, y, w, h);
        ctx.globalAlpha = 1;
        ctx.strokeStyle = BRASS; ctx.lineWidth = 3;
        ctx.strokeRect(x + 6.5, y + 6.5, w - 13, h - 13);
        ctx.restore();
    }
    // speech: each line is NAME: words; the name is gold, the words cream. Boxed, centred on cy.
    function say(lines, cy, scale = 4, wordColor = CREAM)
    {
        if (!fontReady || !lines.length) return;
        const W = mainCanvasSize.x;
        const lh = 16 * scale * 1.3;
        const rows = [];
        for (const L of lines)
        {
            const cut = L.indexOf(': ');
            const name = cut > 0 && cut < 26 ? L.slice(0, cut + 1) : '';
            const parts = wrap(L, W * .8, scale);
            parts.forEach((p, i) => rows.push({text: p, name: i === 0 ? name : ''}));
        }
        let bw = 0;
        for (const r of rows) bw = Math.max(bw, textWidth(r.text, scale));
        bw += 90;
        const bh = rows.length * lh + 44;
        panel(Math.round(W / 2 - bw / 2), Math.round(cy - bh / 2), Math.round(bw), Math.round(bh));
        rows.forEach((r, i) =>
        {
            const y = cy - (rows.length - 1) * lh / 2 + i * lh;
            const w = textWidth(r.text, scale);
            const x0 = W / 2 - w / 2;
            if (r.name)
            {
                text(r.name, x0, y, scale, GOLD, 'left');
                const rest = r.text.slice(r.name.length);
                text(rest, x0 + textWidth(r.name, scale) + scale, y, scale, wordColor, 'left');
            }
            else text(r.text, x0, y, scale, wordColor, 'left');
        });
    }
    // small labels at world positions, queued during render and drawn afterwards in screen space
    const labels = [];
    function label(s, worldPos, scale = 2, color = CREAM) { labels.push({s, worldPos, scale, color}); }
    function flushLabels()
    {
        for (const L of labels)
        {
            const p = worldToScreen(L.worldPos);
            text(L.s, p.x, p.y, L.scale, L.color, 'center');
        }
        labels.length = 0;
    }

    // On its own (not inside the game) a finished page would just sit there and look stuck. Call this while the
    // end screen is up: after a moment it offers another go. Inside the game it does nothing: the game closes the page.
    let againAt = 0, againArmed = false;
    function playAgain(y, scale = 3)
    {
        if (window.parent !== window) return;
        const now = performance.now();
        if (!againAt) againAt = now + 1500;
        if (now < againAt) return;
        if (!againArmed)
        {
            againArmed = true;
            const go = () => location.reload();
            addEventListener('pointerdown', go);
            addEventListener('keydown', e => { if (e.code === 'Space' || e.code === 'Enter') go(); });
        }
        text('Click or press Space to play again', mainCanvasSize.x / 2, y, scale, PALE);
    }

    return {CREAM, GOLD, PALE, PINK, text, textWidth, wrap, panel, say, label, flushLabels, playAgain, ready: () => fontReady};
})();
