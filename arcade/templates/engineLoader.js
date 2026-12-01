// LittleJS engine loader for the VRANQUEST arcade mini-games.
// Adapted from LittleJS Arcade's templates/engineLoader.js (MIT, Copyright (c) 2026 Frank Force; see
// ../LICENSE-LittleJSArcade.txt). Changes for VRANQUEST: always the release build (no debug switch, no
// localStorage override), and SILENT unless the page address has sound=1.
'use strict';
{
    const VER = '1795716774884';
    // the engine sits in ../dist next to this templates folder, wherever the game page itself is
    const engineUrl = new URL('../dist/littlejs.release.js?' + VER, document.currentScript.src).href;
    document.write('<script src="' + engineUrl + '"><\/script>');

    // Runs right after the engine is defined and before any game code: no sound at all unless ?sound=1.
    // soundEnable=false makes every Sound/SoundGenerator skip building its samples and every play() return,
    // and speak() return; the volume is zeroed and the audio context suspended as well, belt and braces.
    document.write(`<script>
        // (LittleJS Arcade's loader also set canvas aspect limits and the device pixel ratio here; left out, so a
        // page behaves exactly as with the bare engine tag: with a fixed 1920x1080 canvas the pixel ratio drew the
        // picture into only part of the canvas on a 1.5x screen)
        showEngineVersion = false;
        window.VRK_SOUND = new URLSearchParams(location.search).get('sound') === '1';
        if (!window.VRK_SOUND)
        {
            soundEnable = false;
            soundVolume = 0;
            // closed, not just suspended: a closed context can never make a sound again
            try
            {
                if (audioContext)
                {
                    audioContext.close().catch(() => {});
                    // a page that suspends or resumes it later gets a quiet no-op rather than an error
                    audioContext.suspend = audioContext.resume = () => Promise.resolve();
                }
            } catch (e) {}
        }
    <\/script>`);
}
