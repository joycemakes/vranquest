// VRANQUEST arcade (dev10): draw a page's on-screen text (drawTextScreen) in the game's own pixel speech lettering
// (font/vpx.png, from mod/fonts/vpx) instead of a system font, cream where the page asked for white.
// Load after the engine, font/vpx.js and templates/vrkArcade.js. Text drawn in the world (drawText) is left alone.
'use strict';
(function ()
{
    const original = drawTextScreen;
    function css(c)
    {
        if (!c) return VRK.CREAM;
        if (c.r > .97 && c.g > .97 && c.b > .97) return VRK.CREAM;
        const h = v => ('0' + Math.round(clamp(v) * 255).toString(16)).slice(-2);
        return '#' + h(c.r) + h(c.g) + h(c.b);
    }
    drawTextScreen = function (text, pos, size = 1, color, lineWidth, lineColor, textAlign = 'center', font, fontStyle, maxWidth, context = mainContext)
    {
        if (!window.VPX_FONT || context !== mainContext) return original.apply(this, arguments);
        const scale = Math.max(2, Math.round(size / 13));
        const lines = String(text).split('\n');
        const lh = 16 * scale * 1.15;
        context.save();
        if (color && color.a < 1) context.globalAlpha = color.a;
        lines.forEach((s, i) => VRK.text(s, pos.x, pos.y + (i - (lines.length - 1) / 2) * lh, scale, css(color), textAlign, context));
        context.restore();
    };
})();
