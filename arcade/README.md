# web/engine/arcade: web mini-games over the engine picture

Built by dev10 (the arcade bridge), 1 December 2026. The mini-games are the mini-game team's pages from
`Desktop\Vranak\minigames\` (`beam.html`, `bear.html`), copied here by `dev10\tools\sync_minigames.py`.

## Layout (paths relative to a game page in this folder)

| Path | What |
|---|---|
| `beam.html`, `bear.html` | the mini-games (copies; edit the originals in `minigames\` and run the sync script again) |
| `art/` | their pictures (`VMAPCAN.png`, `VPVRAN.png`, `bear_*.png`) |
| `dist/littlejs.release.js`, `dist/box2d.wasm.js`, `dist/box2d.wasm.wasm` | the LittleJS engine and Box2D, as shipped in LittleJS Arcade |
| `templates/engineLoader.js` | **load this instead of the bare engine tag**: it loads `../dist/littlejs.release.js` (relative to itself, so it works from any page) and then switches sound off |
| `templates/textureGenerator.js`, `templates/gameFx.js`, `templates/menus.js` | LittleJS Arcade helpers |
| `font/vpx.png`, `font/vpx.js` | the game's pixel speech lettering, packed from `mod/fonts/vpx` by `dev10\tools\pack_font.py` |
| `vrqFont.js` | the mini-game team's lettering helper (copied from `minigames\`; finds `font/vpx.png` next to itself) |
| `templates/vrkArcade.js` | dev10's own version of the same: `VRK.text(s, x, y, scale, color, align)`, `VRK.panel(...)` (used by `games/`) |
| `templates/vpxText.js` | makes a page's `drawTextScreen` use the pixel lettering; no longer used (the team's pages draw it themselves) |
| `bridge.js` | the engine page's side: opens a game over the canvas and returns the result |
| `standin.html` | a two/three-button stand-in that posts the same message (for testing the bridge) |
| `games/aim.html`, `games/bear.html` | dev10's own unfinished reskins (stopped when the mini-game team took the games over); not used |
| `LICENSE-LittleJSArcade.txt`, `LICENSE-LittleJS.txt` | MIT licences (Frank Force) for the engine and the two original games |

A page's head therefore looks like:

```html
<script src="templates/engineLoader.js"></script>
<script src="templates/gameFx.js"></script>
<script src="font/vpx.js"></script>
<script src="vrqFont.js"></script>
```

On finishing, a page posts its result at once; the overlay keeps it on screen 3.5 seconds more (so the closing line
can be read), then closes and answers the engine.

## Sound

Silent unless the page address has `sound=1`. `templates/engineLoader.js` runs before any game code and, without
`sound=1`, sets `soundEnable = false`, `soundVolume = 0` and closes the engine's AudioContext. It sets
`window.VRK_SOUND` (true only with `sound=1`) for pages that want to check. The bridge passes `sound=1` to the game
only when the engine page itself has it, and creates the iframe with `allow="autoplay 'none'"`.

## Out of the engine: the marker lines

The engine prints (ZScript `VrkWebArcade.Start`, `Console.PrintfEx(PRINT_NONOTIFY, ...)`):

| Line | Meaning |
|---|---|
| `VRKARCADE aim passport` | open Aim the beam; the second word is the Letter: `passport`, `jeff`, `editor`, `pm` |
| `VRKARCADE bear` | open The bear on top |
| `VRKARCADE result <game> <which> <good/fair/miss> (...)` | the engine's own report; the page ignores it |
| `VRKARCADE close` | the engine gave up waiting (timeout): remove any overlay |

The team's form `VRQ_MINIGAME beam quebec` is accepted too. Names are mapped: `aim` -> `beam.html`, `bear` -> `bear.html`;
`passport` -> `surrey`, `jeff` -> `quebec`, `editor` -> `toronto`, `pm` -> `ottawa` (the hole names are accepted as they are).
The page is opened as `arcade/<page>.html?hole=<hole>&game=<game>`.

## Back into the engine: the message the overlay listens for

From the iframe it opened (checked by `event.source`), to `window.parent`:

```js
{type: 'vrq-minigame', game: 'beam', hole: 'quebec', result: 'clean', strokes: 1}
{type: 'vrq-minigame', game: 'bear', result: 'win', hearts: 2, seconds: 14}
```

`result`: `clean` -> good, `delivered` -> fair, `garbled` -> miss; `win` -> good, `lose` -> miss
(`good`/`fair`/`miss` and `{type:'vrk-arcade'}` are accepted as well). Other fields are ignored.
The overlay then closes, focuses the canvas and presses one key the mod binds (`keyconf.arc`): F15 good, F14 fair,
F13 miss (second set: keypad 9, 8, 7). Those set `vrk_arcade_result` (3, 2, 1), which the ZScript side reads.
If nothing comes back the engine ends the wait itself after 100 seconds of game time as "fair".
