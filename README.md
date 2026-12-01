# VRANQUEST

A free, non-commercial browser game. This repository is the published website: the game runs in the browser from
`index.html`.

- First upload: 1 December 2026. It is a rough first version: every chapter starts, but the game has not been played
  through from start to finish.
- Chapters are on the starting menu (Options, Chapters).

## What it is built on
- GZDoom, compiled to WebAssembly (`gzdoom.js`, `gzdoom.wasm`, `gzdoom.data`), licensed under the GNU General Public
  License version 3.
- Freedoom (`wad/freedoom2.wad`), under its BSD-style licence: see `wad/FREEDOOM-COPYING.txt` and the two credits
  files beside it.
- LittleJS and LittleJS Arcade by Frank Force (the arcade mini-games in `arcade/`), MIT licence: see the licence
  files in `arcade/`.
- The game itself (`wad/vranak.pk3`) is a GZDoom mod.
