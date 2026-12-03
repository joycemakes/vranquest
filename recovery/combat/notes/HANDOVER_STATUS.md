# VRANQUEST: where everything stands (master index)

## Current repair and release work, 3 December

State: main 3a7cd2a is live. All four public archives match the tested ability/repair manifest. Powers, idle animations, illustrated controls, phone removal, reduced drops, sunglasses tint and the clear Parliament exit are published. Enemy variety, K finishers and achievements are integrated in vranak_combat and undergoing tests. Latest verified source checkpoint: 53ef2f7ed334b4b5e305fe73b202e22982bf1e2e.

For current progress, read [the checkpoint handover](https://github.com/joycemakes/vranquest/blob/checkpoints/december-game-repairs/recovery/HANDOVER.md), then check `build/takeover_20261203/github-checkpoint.json` and `LIVE_BUILDER_NOTES.md`. The public website uses `main`. Local release commits are on `release/dec-game-fixes` inside `site_publish`. The earlier workstream entries below describe their previous handovers.

Written 2 December 2026, early afternoon, by the coordinator, so the work can be picked up by fresh agents with no
memory of the conversation. Each workstream has its own detailed handover; this file says what exists and where.
Update the "State" lines whenever a workstream moves.

## How to carry on (Chris's instruction, 2 December)

- Creative and building work (design, dialogue, level building, merging code into the live game): **Opus 5.5**
  agents.
- Operational work (picture runs in ChatGPT, collecting files, status checks, simple counts): **Haiku** agents.
- Pick up whatever has stopped and continue efficiently; get as much done as possible. Chris will say when the
  original model's tokens are back.
- One coordinator hands out the work. Never two writers on the same files. The live mod has exactly one writer at
  a time (the live builder).

## Rules every worker follows

All in `BUILDERS.md` (including the two mini-game sections at the bottom) and the memory note on testing:
- Never play sound. Never use Chris's own Chrome for game tests; test with `node tools\hangtest.mjs` (hidden muted
  Chrome, own `HANG_PORT`, one test browser at a time), with real mouse clicks, short and held, in every run.
- No engine timing or click-at-the-right-moment mini-games. Web mini-games built on the GitHub projects only, and
  those belong to Chris's ChatGPT window (folder `minigames\`); nobody else edits that folder.
- Never stuck: every objective and boss is watched (`zscript\vrk_watch.zs`); anything failed three times passes.
- Back up before editing the live game. `tools\abortcheck.py` before every build. No ZScript loop that can run
  forever.
- Never rename characters. Trudeau is satire and is never shot or killed; he and the Opposition Leader are voiced
  with ordinary library voices (Chris, 2 Dec: "random voices"), not sound-alikes. Every other politician, guard,
  office worker and family member is invented. No children anywhere.
- Voices: no cloning anyone who has not agreed (Vran is Chris; Jake, Lexie and Rikki agreed). Chris lifted the
  content limit on Jake's lines on 2 Dec. The ElevenLabs key is in `voice\voice_run\ELEVENLABS_API_KEY.txt`:
  never copy `voice\` into `site_publish\` or anything uploaded.
- Servers: `python -I tools\serve.py 8137` (the game) and `python -m http.server 8139 --directory minigames`
  (the mini-games). If `localhost:8137` stops answering, restart them as detached processes.
- Keep-awake: `tools\keep-awake.ps1 -Hours N` holds the PC out of standby; without it the PC sleeps ~20 minutes
  after activity stops and every running build dies.

## Design documents (newest decide)

`DESIGN.md`, `DESIGN_PARTS.md`, `DESIGN_ADDITIONS.md` (original), then `DESIGN_PLAYTEST4.md`, `DESIGN_COMBAT.md`
(guns, spells, the Basement, crowds), `DESIGN_PART4_GATHERING.md`, `DESIGN_FINALE.md`, `DESIGN_PLAYTEST5.md` (Chris's
latest playthrough, by level, with owners), `DESIGN_PART5_QUEBEC.md` (Quebec remade). `ART_RENAMES.md` maps
picture names.

## Workstreams

1. **The live game** (`mod\`, `tools\`, `web\engine\wad\vranak.pk3`). Owner: the live builder (Opus).
   Notes: bottom of `LIVE_BUILDER_NOTES.md`.
   State: the weapons-and-magic core is live (11:50). Being tested and made live in order: The Gathering's exit
   fix and Basement visit 2 without the cloak; the school in the story (Spark and Mind Beam in The Blue Light,
   Basement visits); the finale from `dev13`; crowds in the Passport Office and Toronto; Scandinavia and the Duel
   from `dev3`; On Air from `dev7`; the 102-second dancing-bag clip skip. Also owed: 240 recorded voice lines not
   packaged (`voice\voice_run\PACKAGING_GAPS.md`), the Lads' clips not being called, the crude-pool keys, the 17
   refused pictures made in the build from existing art, then DESIGN_PLAYTEST5.md blocks A, B, C, F.

2. **Quebec remade** (MAP05). Owner: an isolated builder (Opus) in `dev14\`. Notes: `dev14\HANDOVER.md`,
   `dev14\MERGE.md`. Design: `DESIGN_PART5_QUEBEC.md`. Test build: `web\engine\wad\vranak_quebec.pk3`.
   When done it is merged by the live builder.

3. **On Air** (MAP09). Owner: the "Lexie and Rikki" session in `dev7\`. Notes: `dev7\HANDOVER.md`, `dev7\MERGE.md`,
   `LEXIE_RIKKI_NOTES.md`. Doing: DESIGN_PLAYTEST5.md block D on top of its finished rebuild. That session has
   also been publishing the website (see 8).

4. **Scandinavia and the Duel** (MAP03, MAP11). Owner: the "Punany" session in `dev3\`. Notes: `dev3\HANDOVER.md`,
   `dev3\MERGE.md`, `PUNANY_NOTES.md`. Doing: DESIGN_PLAYTEST5.md block E on top of snapshot
   `dev3\build\snap_dev3_nomini.pk3`.

5. **Voices**. Owner: the "Voice lines" session, folder `voice\` only. Notes: top of `voice\VOICE_RUN.md`.
   State: every spoken line has a clip (Trudeau and the Opposition Leader now in library voices), plus 64 lines
   Chris approved on 2 Dec (Lexie and Rikki when hit; each household member's own lines). Five household members
   share a voice with another for lack of spare voices. About 8,400 credits left. 240 clips still not packaged
   (`voice\voice_run\PACKAGING_GAPS.md`, the live builder's job).

6. **Pictures**. Operational (Haiku). Status: `tools\jobs\RUN_STATUS.md`; how-to: `tools\RUNBOOK.md`; prompts:
   `tools\make_jobs.py` (BATCH9 to BATCH15). State: 744 of the 761 up to BATCH14 drawn; 17 refused by ChatGPT
   twice (bloody deaths, guns) are to be made in the build, not retried. BATCH15 (73: hint arrow, bus stop,
   relatives, Canadian cars, beef, demon bar, mittens still, diary and stickers, the Quebec set) running in four
   tabs. No death sheets are to be requested any more. The collector (`tools\collect-loop.sh`) files downloads
   into `art\raw`; restart it if it stops (12-hour loop).

7. **Web mini-games**. Owner: Chris's ChatGPT window (folder `minigames\`, brief `CHATGPT_BRIEF.md`, its notes
   `minigames\HANDOVER.md`). Merged into the game by the live builder only when the coordinator says. Waiting on
   it: the beam target twice as large, a desk page for the finale. The beam calls in Scandinavia and the Duel are
   switched off until then.

8. **The website**, vranquest.com, GitHub Pages from the `joycemakes/vranquest` repository; the local copy is
   `site_publish\`. **19:35, 2 Dec: b10c live and verified** (commit c9b4d04: vranak.pk3 + _art + _gfx, _hires
   only with `?hires=1`; dev19 HUD, KO fix). **20:07: dev25b2 live and verified** (commit a150494, renamed to
   vranak/_art/_gfx: dev19-23, dev18 2c, dev17 fix 12, dev3 boss4, BALANCE top ten, finale TrimKit fix; dev24/dev20
   code without their pictures). NOTE: web\engine\wad\vranak*.pk3 locally is still b10c; the site is ahead of local
   until dev25c lands in the live folder. **21:16: dev25e live and verified** (commit fbfb6fb): pixel font (vpx, scale
   base/480), all lanes in, FLAVOUR, barks, Eskimo text (Chris's decision), weapons reset each level. Local live folder
   = site. dev25 is finished; **live builder 11** now owns the live game (bug fixes, LIVE_BUILDER_NOTES.md bottom). Credits/licence/source pages parked in
   `release_8pm\` (Chris: later). It lags the local game. Details in `dev7\HANDOVER.md`. Publish only builds that have passed
   their tests, and only when Chris wants the public site updated.

**Mini-games (Chris, 3 Dec ~01:00): he prefers the OLD beam ("aim the beam") and OLD paws ("the game with the claws")**,
the versions in site commit f70b319. Do not sync minigames\beam.html or paws.html over web\engine\arcade again unless
Chris asks. Bear, desk, form and ski stay the new ones.

## Lanes from 21:45, 2 Dec (Chris: "get the game done as quickly as possible, refined and improved")

| Lane | Folder / file | Doing |
|---|---|---|
| Live builder 11 | mod\, tools\, web\engine (not arcade\) | bug fixes, weapon-reset winnability, CODE_REVIEW.md items, new pictures, stickers, merges every lane below |
| dev27 | dev27\ | first-person guns and blades point forward, old sprites, flinch when hit (staves unchanged) |
| dev28 | dev28\, DESIGN_HOTLINE.md | allies: the VranChat hotline (Jake, Audrey, Wambo; then Summer, Joyce, the Voice, Sloppy, Jeff) |
| dev29 | dev29\ | Toronto crowd-and-boss pass |
| dev30 | dev30\, web\engine\arcade\ | mini-games synced from minigames\, finale desk page |
| dev31 | dev31\ | next stop-motion cutscenes (WHIFF, end of episode one, PM Wright, blue light, night bus) |
| Text | TEXT_CLARITY.md, dev_text\ | every unclear objective and prompt rewritten |
| QA2 | QA_REPORT2.md, qa2_shots\ | full playthrough of live dev25e |
| ChatGPT (Chris) | chatgpt_next\ | CHATGPT_NEXT.md: missing pictures, cutscene shot lists |

## Parallel lanes (2 Dec, evening: Chris "as many parallel ones as possible")

| Lane | Folder | Owner | Doing |
|---|---|---|---|
| Live game | mod\, tools\, web\engine | live builder | split into files, 1.5x hires file, merge dev19 HUD, then integrate the lanes below in turn |
| HUD, ring, brochure | dev19 | done, waiting to merge | |
| Diary, stickers, gauges | dev20 | isolated builder | built on dev19 |
| Houses, Blue Light, Gathering | dev21 | isolated builder | one house, playtest five C and F, the Uncle's key, Shalom postcard |
| Map, arrows, Spark Fist, cards | dev22 | isolated builder | automatic map and routing, hint arrows elsewhere, card pictures, Shalom 3 and 5 |
| Level merges | dev23 | isolated builder | On Air 1654, new Quebec, Kevin TV, dev17 fixes, UI pictures, Shalom 2 |
| Stop-motion cutscenes | dev24 | isolated builder | the Pig Nose-style system and three showcase cutscenes (BATCH20) |
| Duel, betrayal, Jake | dev3 | Punany session | boss fight done; betrayal and Jake's register |
| QA | QA_REPORT.md | tester | plays every level, reports |
| Pictures | tools\jobs | picture runners | cards (BATCH18), Kevin TV 2, postcard; next BATCH20 |
| Mini-games | minigames\ | Chris's ChatGPT window | |

Waiting for a lane after the bundle (Chris approved them, no further approval needed): `FLAVOUR.md` (116 press-E
items in every level, 20 radios with real podcast clips, Vran's reactions; audio being made), `STICKERS.md` (for the
diary), `BALANCE.md` (number changes), `voice\BARKS_TO_APPROVE.md` (132 combat barks, being recorded),
`CREDITS_TEXT.md` and `LICENCES.md` (credits screen and page; the GPL source offer, COPYING and SOURCE.md to add to
the website with the next upload).

Every isolated lane hands over a MERGE.md and HANDOVER.md; only the live builder writes the live game; the
coordinator publishes each live build to vranquest.com.

## From the requests audit (SUGGESTIONS_AUDIT.md, 2 Dec ~16:40)

- Next once the new HUD (dev19) is merged: a fresh isolated builder (`dev20\`) for the diary and sticker book
  (DESIGN_PLAYTEST5.md I, as the brochure's fourth tab) and the old status gauges (spiritual purity, sweat, the craving
  icon: DESIGN.md build order 4), built on the merged HUD.
- Unheld and large: Pig Nose-style stop-motion cutscenes (several drawings per shot, word-lit captions, shakes).
- Asked of Chris: what was wrong with the On Air fridge picture.

## Creative work nobody holds yet (give to an Opus agent)

- Lexie and Rikki lines for being hit (four each, crude, in their voices); each of the ten household members'
  own lines for The Gathering (two or three each); show them to Chris before recording.
- After Quebec, Toronto (MAP06) is the one level not yet given a crowd-and-boss pass beyond the live builder's
  three floors; it may want the same treatment as Quebec.
- The diary and sticker book (DESIGN_PLAYTEST5.md section I) has a design but no builder; give it to the live
  builder after its list, or to an isolated builder in a new `dev15\`.
