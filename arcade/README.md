# web/engine/arcade: web mini-games over the engine picture

## dev30, 2 December 2026 evening: the reworked pages (read this first; the older notes below are partly superseded)

Synced from `Desktop\Vranak\minigames\` as its HANDOVER.md "Builder merge" and "Beam target and finale desk" say:
`beam.html`, `bear.html`, `paws.html` (only change: `vendor/LittleJSArcade/dist/` -> `dist/`), `arcade.js`,
`arcade.css`, `golf.js` (Mini Golf), `joust.js` (Jouster), `catch.js` (Boomer), `round-assist.js` (third failure
passes), `desk.html`, `desk.css`, `desk.js` (the finale desk), 20 pictures in `art/*.webp`, 11 in `art/desk/`, and
`font/vpx-arcade.ttf`. The pages no longer use `templates/`, `vrqFont.js` or `font/vpx.*` (kept for `games/` and
`standin.html`); they are silent by themselves (`arcade.js` switches LittleJS sound off; the desk has no sound at all).
The `dist/` files are the same LittleJS Arcade build (MIT, Frank Force; `LICENSE-*.txt` here) as the vendor copy.

| Engine marker | Page | Query the bridge sends | Results -> key |
|---|---|---|---|
| `VRKARCADE aim passport N` | beam.html | `hole=surrey&target=prime-minister&skill=N` | clean good, delivered fair, garbled miss |
| `VRKARCADE aim jeff N` | beam.html | `hole=quebec&target=horns` | as above |
| `VRKARCADE aim editor N` | beam.html | `hole=toronto&target=editor` | as above |
| `VRKARCADE aim pm N` (the chamber) | beam.html | `hole=ottawa&target=wizard` | as above |
| `VRKARCADE aim OTTAWA N` (Part 2, the Letter) | beam.html | `hole=ottawa&target=planes` | as above |
| `VRKARCADE aim <other> N` | beam.html | `hole=<other>&target=<other>` (planes, camera, demon, searchlight, jake...) | as above |
| `VRKARCADE paws - N` | paws.html | `skill=N` | win good, lose miss |
| `VRKARCADE bear - N` | bear.html | `skill=N` | win good, lose miss |
| `VRKARCADE desk - N` | desk.html | `skill=N` (unused) | good good, bad miss |

| `VRKARCADE form quebec N` (Quebec ticket 4,000,216; mod by builder 12) | form.html | `hole=quebec&target=horns` (both ignored) | good filed, miss resigned (extra guards) |
| `VRKARCADE ski scandinavia N` (MAP03 after Jake's farewell; builder 12) | ski.html | `hole=scandinavia&target=scandinavia` (ignored) | good, fair (third catch helped) |

dev30, 23:2x: form.html/js/css, ski.html/js, ski-art.js, art/ski-*.png (13) and the updated bear.html, paws.html,
catch.js, joust.js (third consecutive loss passes, "Third try. You pass.") came from the ChatGPT handoff
(`chatgpt_next\VRANQUEST_Claude_Handoff.zip`, inner Quebec_and_Scandinavia.zip). The bridge's overlay watchdog is
305 s for form and 185 s for ski (the mod's waits are 300 s and 180 s).

A page that is missing (HEAD 404 or 5xx) is closed at once and answered: paws/bear good, everything else fair (the
desk never says fair itself, so the finale can tell "no page"). The `auto=` test switch is not supported by the new pages.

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
