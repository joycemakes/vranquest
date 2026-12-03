/* Draw the ski course in world metres, with the player's skis pointing downhill. */
'use strict';
const skiArt = (() => {
    const sources = {
        vran: 'art/ski-vran.png', vranLeft: 'art/ski-vran-turn.png',
        vranRight: 'art/ski-vran-right.png', vranJump: 'art/ski-vran-jump.png',
        jake: 'art/ski-jake.png', jakeLeft: 'art/ski-jake-turn.png', jakeRight: 'art/ski-jake-right.png',
        fir: 'art/ski-fir.png', spruce: 'art/ski-spruce.png', cord: 'art/ski-cord.png',
        drift: 'art/ski-drift.png', sign: 'art/ski-sign.png', bus: 'art/ski-bus.png'
    };
    const images = {};
    const ready = Promise.all(Object.entries(sources).map(([name, source]) => {
        const img = new Image();
        images[name] = img;
        return new Promise((resolve, reject) => {
            img.onload = resolve;
            img.onerror = () => reject(new Error('Could not load ' + name));
            img.src = source;
        });
    }));
    const sy = 104, zoom = 4.4;
    const screenX = x => 240 + x * zoom;
    const bend = metres => 10 * Math.sin(metres * .027) + 4 * Math.sin(metres * .062);
    const mix = n => { const v = Math.sin(n * 127.1 + 311.7) * 43758.5453; return v - Math.floor(v); };

    function paint(ctx, state) {
        const {d, x, z, angle, gap, enemyX, obstacles, tracks, finishLine, checkpoints,
            gates, collectedGates, routeId, sectionIndex, section, person, assisted} = state;
        const twilight = routeId === 'proving', meadow = routeId === 'training';
        const colours = twilight ? ['#344660', '#657e9a', '#8ba3bb', '#b8cbdc', '#d2dfeb'] :
            meadow ? ['#6c8c85', '#9eb6b4', '#c5d4ce', '#e3e9df', '#f0f3e7'] :
            ['#7895ac', '#a5bdcb', '#c1d3dc', '#d9e5e9', '#e5edef'];
        const screenY = metres => sy + (metres - d) * 2;
        ctx.setTransform(ctx.canvas.width / 480, 0, 0, ctx.canvas.height / 228, 0, 0);
        ctx.imageSmoothingEnabled = false;
        function fill(x, y, w, h, colour) {
            ctx.fillStyle = colour;
            ctx.fillRect(Math.round(x), Math.round(y), w, h);
        }
        function sprite(name, cx, base, size, sizeIsWidth = false) {
            const img = images[name];
            if (!img.naturalWidth) return;
            const ratio = img.naturalWidth / img.naturalHeight;
            const w = sizeIsWidth ? size : Math.round(size * ratio);
            const h = sizeIsWidth ? Math.round(size / ratio) : size;
            ctx.save();
            ctx.translate(Math.round(cx), Math.round(base));
            ctx.drawImage(img, -Math.round(w / 2), -h, w, h);
            ctx.restore();
        }
        function shadow(cx, base, width) {
            fill(cx - width / 2, base - 1, width, 2, '#8faebe');
            fill(cx - width / 2 + 3, base + 1, width - 5, 1, '#bdd0d9');
        }
        function skier(name, cx, groundY, height, lean, lift) {
            shadow(cx, groundY, 17);
            if (lift > .1) {
                sprite('vranJump', cx, groundY - lift, height * .79);
                return;
            }
            const pose = lean < -.21 ? 'Left' : lean > .21 ? 'Right' : '';
            sprite(name + pose, cx, groundY, height);
        }
        const layers = [];
        const place = (y, draw) => layers.push({y, draw});
        fill(0, 0, 480, 228, colours[0]);
        // Sample both banks in world space so that they scroll with the course.
        const first = Math.floor((d - 54) / 3), last = Math.ceil((d + 67) / 3);
        for (let i = first; i <= last; i++) {
            const at = i * 3, y = screenY(at), bank = bend(at);
            fill(32 + bank, y, 419, 7, colours[1]);
            fill(76 + bank, y, 339, 7, colours[2]);
            fill(101 + bank, y, 283, 7, colours[3]);
            fill(122 + bank, y, 239, 7, colours[4]);
            if (routeId === 'escape' && sectionIndex === 2) {
                fill(164 + Math.sin(at * .04) * 7, y, 148, 4, '#b8dce5');
                if (i % 4 === 0) fill(175 + mix(i) * 95, y + 1, 21, 1, '#e4f6f7');
            }
            if (routeId === 'escape' && sectionIndex >= 3) {
                fill(390 + bank, y, 38, 7, '#566875');
                if (i % 4 < 2) fill(407 + bank, y, 2, 7, '#e0cf9f');
            }
            const px = 119 + mix(i) * 244;
            fill(px, y + 2, 3 + Math.floor(mix(i + 3) * 8), 1, '#c9dbe2');
            if (i % 3 === 0) fill(px + 5, y + 1, 6, 1, '#f7f8ee');
        }
        for (const [tx, td] of tracks) {
            const py = screenY(td);
            if (py < -2 || py > 229) continue;
            fill(screenX(tx) - 3, py, 1, 2, '#9fbfcf');
            fill(screenX(tx) + 3, py, 1, 2, '#9fbfcf');
        }
        // Foreground trees overhang the banks. Their bases determine occlusion.
        for (let i = Math.floor((d - 55) / 11); i <= Math.ceil((d + 110) / 11); i++) {
            const at = i * 11, base = screenY(at), bank = bend(at);
            for (let row = 0; row < 4; row++) {
                // Meadows and checkpoint approaches open out before the next wooded section.
                if ((meadow && sectionIndex < 2 || checkpoints.some(cp => Math.abs(cp - at) < 38)) && row % 2) continue;
                const seed = i * 9 + row, jitter = mix(seed) * 19;
                const cx = [18, 92, 377, 451][row] + bank + jitter;
                const py = base + mix(seed + 2) * 15;
                const height = Math.round(39 + mix(seed + 5) * 24);
                place(py, () => sprite(mix(seed + 7) < .46 ? 'spruce' : 'fir', cx, py, height));
            }
        }
        for (const [at, lane, type] of obstacles) {
            const py = screenY(at), cx = screenX(lane);
            if (py < -3 || py > 280) continue;
            place(py, () => {
                if (type === 'pine') { shadow(cx, py, 21); sprite('spruce', cx, py, 43); }
                else if (type === 'rope') sprite('cord', cx, py + 2, 46, true);
                else sprite('drift', cx, py + 3, 32, true);
            });
        }
        for (let i = 0; i < gates.length; i++) {
            const [at, lane] = gates[i], y = screenY(at), cx = screenX(lane);
            if (y < -8 || y > 260) continue;
            place(y, () => {
                const colour = collectedGates.has(i) ? '#89d8b2' : '#f7d06e';
                for (const side of [-1, 1]) {
                    fill(cx + side * 19, y - 17, 2, 18, '#7b6851');
                    fill(cx + side * 19 - (side > 0 ? 8 : 0), y - 16, 10, 7, colour);
                }
                fill(cx - 16, y, 33, 1, colour);
            });
        }
        for (const at of [...checkpoints, finishLine]) {
            const y = screenY(at);
            if (y < -8 || y > 280) continue;
            place(y, () => {
                sprite('sign', 144, y + 3, 27);
                fill(151, y, 175, 2, '#4d9fcd');
                fill(334, y - 23, 3, 26, '#48677c');
                fill(334, y - 23, 13, 9, '#70bee7');
            });
            if (at === finishLine) {
                fill(151, y - 2, 175, 3, '#77a6b7');
                if (routeId === 'escape') place(y + 1, () => sprite('bus', 338, y + 3, 89, true));
                else place(y + 1, () => {
                    // The coach's lodge and quiet clearing use the same mountain timberwork.
                    fill(333, y - 36, 44, 37, '#7e6555');
                    fill(328, y - 43, 54, 8, '#dce4df');
                    fill(338, y - 48, 34, 6, '#dce4df');
                    fill(341, y - 22, 12, 23, '#3c5056');
                    fill(360, y - 27, 11, 12, twilight ? '#e5bf70' : '#badce2');
                });
                place(y + 2, () => {
                    fill(151, y - 39, 3, 41, '#617b83');
                    fill(323, y - 39, 3, 41, '#617b83');
                    fill(153, y - 39, 172, 14, '#244657');
                    ctx.font = 'bold 9px monospace'; ctx.fillStyle = '#ffe3a2';
                    ctx.fillText(routeId === 'escape' ? 'THE BUS HOME' : 'RUN COMPLETE', 198, y - 29);
                });
            }
        }
        const py = sy - gap * 2, px = screenX(enemyX);
        place(py, () => {
            skier('jake', px, py, 39, (x - enemyX) * .22, 0);
            ctx.font = 'bold 8px monospace';
            const label = assisted ? 'COACH' : person;
            ctx.fillStyle = '#34495a'; ctx.fillRect(px + 17, py - 30, label.length * 5 + 6, 11);
            ctx.fillStyle = '#fff4d9'; ctx.fillText(label, px + 20, py - 22);
        });
        place(sy, () => skier('vran', screenX(x), sy, 46, angle, z * 3));
        layers.sort((a, b) => a.y - b.y);
        for (const layer of layers) layer.draw();
        // Light snow follows the camera. It stops with the course when paused.
        if (!meadow) for (let i = 0; i < 22; i++) {
            const sx = (mix(i * 3) * 480 + d * .24) % 480;
            const sy = (mix(i * 3 + 1) * 228 + d * .65) % 228;
            fill(sx, sy, 1, 2, twilight ? '#c1d9e8' : '#f1f8f8');
        }
        ctx.font = 'bold 8px monospace';
        fill(6, 6, section.length * 5 + 15, 15, '#193544');
        ctx.fillStyle = '#e5ebd7'; ctx.fillText(section, 12, 16);
        fill(438, 6, 35, 15, '#193544');
        ctx.fillStyle = '#e5ebd7'; ctx.fillText((sectionIndex + 1) + ' / 5', 442, 16);
    }
    return {ready, paint};
})();
