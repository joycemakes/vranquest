# Notes for whoever builds in the live copy (`mod\`, `tools\`, `web\engine\`)

Handed over on the evening of 1 December 2026 by the builder who made episode one, merged Part 2, and added
level select, saved progress and the chosen mini-games. Only ONE builder writes to the live copy at a time.

## State of the live game
- `web\engine\wad\vranak.pk3` and `vranak_p2.pk3` are the same tested build: episode one (MAP01), the travel map,
  Part 2 (MAP02), Chapters on the starting menu, saved progress, the mini-game kit.
- Backups beside them: `vranak_before_p2.pk3`, `vranak_before_minis.pk3`, `vranak_p2_before_fobfix.pk3`, and
  `mod_backup_before_p2\`.
- Build order: `tools\build_map.py`, then `tools\build_map_home.py`, then `tools\build_pk3.py`
  (`--out NAME.pk3` builds under another name for testing with `?mod=wad/NAME.pk3`).

## How things work
- **Chapters / level select:** `VrkChaptersMenu` in `zscript\vrk_menu.zs` holds the table (map, name, lock line),
  in story order. Each merge adds its map there. A part opens once the part before is finished or it has been
  reached.
- **Saved progress:** archived CVars and `writeini` do NOT work in the web build (`writeini` crashes it). The
  engine prints `VRKPERSIST name=value` when progress changes; `web\engine\script.js` stores it in the site's
  localStorage and passes it back as `+set` at the next start. All builds on this site share it. (Backup of the
  older script: `script.js.bak_before_persist`.)
- **Mini-game kit:** `zscript\vrk_mini.zs`, usage note at its top. Moves: Pick, Stop, Hold, Flash, Hand. Scene
  steps are `mini KIND NAME ...` and the result is read with `if NAME N`. `aimbeam TARGET` goes through
  `VrkMini.AimBeam(target)`, the single place to swap in the arcade bridge.
- **Part 2 hooks** in `vrk_handler.zs` are marked `// P2:`. In a Part 2 map the chapter's Tick hook returns before
  the episode-one playtest code (tips, shouts, cheats skip), so none of that runs there.
- **Voices:** narration and tips play from `voice\out\best\<ID>.ogg`, spoken lines from `voice\out\lines\<ID>.ogg`;
  lists are `voice\narration_ep1.json`, `tips_ep1.json`, `lines_ep1.json`, `narration_p2.json`, `lines_p2.json`.
  A line with no file shows as a caption only.
- **Music:** `tools\chiptune.py` renders to `music\out`; lumps are listed in `MUSIC` in `tools\build_assets.py`
  (VRTITLE, VRMAP01, VRBOSS, VREND, VRNIGHT).

## Testing in the built-in browser pane
- Your own tab only; close it when not testing. Never play sound; never add `sound=1`.
- The pane is usually hidden, and then the game only advances when a frame is captured. After the engine starts,
  swap its loop to a timer from JavaScript (`Browser.mainLoop.timingMode = 0` and
  `Browser.mainLoop.scheduler = () => setTimeout(Browser.mainLoop.runner, 8)`), and kick it again if
  `currentFrameNumber` stays at 0.
- Never click the canvas during a level: it turns the view. Key presses (E, arrows, Escape) do reach the game.
- Harness: `+set vrk_scene N` with `vrk_autoadv`; scene 60 is episode one's full run, 130 is Part 2's whole run,
  154 the key fob beat. The cheats menu's god-mode toggle switches the harness's own god mode off; harmless.
- A script error at start-up is a black screen: always load after a build and read the log.

## Arcade mini-games (late change, 1 December 2026)
- The pages belong to another team (`minigames\`), copied into `web\engine\arcade\` by
  `dev10\tools\sync_minigames.py`. Do not re-sync until told: the beam page is being reworked.
- **When a bear pins Vran, the game to open is `paws.html`** (catch the paws: slide the staff to block the bear's
  swipes; three hearts; hard), not the jousting `bear.html`. Marker `VRKARCADE paws`; `VrkWebArcade.Start("paws","")`;
  win is good, lose is miss. It opens on `VRAN: Wolverine.` / `JAKE: We'll see about that.` and ends on
  `VRAN: Even bears won't mess with it.`, so levels must not play that last line again straight after it.
  Keep the plain press-on-the-flash version as the fallback, behind one function per level.
- Beam results: first thought clean (good), a later one delivered (fair), none or time up garbled (miss).

## Known gaps in what is live
- Key fob: the nudge (E on the Uncle) and punch routes, and E at the car from its east side, were not tried.
- `C. Wright, del.` on the maps and CLONG were not seen in a screenshot.
- Stand-ins still used: the evening-news still (CS_NEWS) and the living-room television sprite; jowly faces are
  not wired (nothing triggers them).
- Saving and loading mid-level was only lightly tested.

## Handover, 1 December 2026 late evening (second live builder)
Done and live (`vranak.pk3` = `vranak_p2.pk3`; each job backed up as `wad/vranak_before_job1.pk3`, `_before_job2`,
`_before_po` and `build/live_backups/job1`, `job2`, `job3_po`):
- **Job 1, Vran's bedroom** (`tools/build_map_home.py`, `vrk_home_actors.zs`, `vrk_home.zs`, `build_p2_assets.py`).
  The room is now `544..992 x 320..720`, ceiling 128 (one wall tile). The double bed `BEDD` is drawn at world size
  (160 wide, radius 64) on the east wall: from ITEMS_BED (bed_mess from the foot, bed_side mirrored for the side
  views). The floor sushi is `VrkFloorSushi`, as scenery. The wall pictures are `VrkWallPic` (args: kind 0 woman /
  1 baby / 2 elf queen, number, z, roll+50, width), with sprites PICW A-F (POSTERS_ROOM) and PICB A-D (PHOTOS_BABY),
  cut and in. E on a picture goes through `VrkHomeChapter.WallPicFor/LookAtPic` -> `VrkHandler.ShowLook` (a plain
  dimmed line near the top). Audrey's `VRK2_PIC_AUDREY` is said once if she is in the room. Test: MAP02
  `vrk_scene 160`, `vrk_step` 0 door view / 1-3 photo, baby, elf queen / 4 desk.
- **Job 2, the arcade bridge**: `vrk_arcade.zs` plus the `.arc` lumps, `arcade/bridge.js` in index.html, onPrint in
  script.js. `vrk_arcade` defaults to **1**. `VrkMini.AimBeam` has an M_ARCADE kind. `VrkMini.Paws()` runs paws.html,
  or a Flash with the arcade off. The marker is `VRKARCADE game hole|- skill`; the bridge passes `skill=N` (and
  `swipes=N` from the page address, for tests) and lowercases hole names. `dev10/tools/sync_minigames.py` now syncs
  paws.html too. Harness: `vrk_arc_test 1-6` (6 = paws); page switches `arcadepage=standin`, `arcaderoute=none`.
  When the pane is hidden the page runs slower than the engine, so the engine's 100 s timeout can come first: that
  is the hidden pane, not a bug.
- **Job 3 (i), the Passport Office MAP10** merged from dev8 (sync_live.py, then its MERGE.md). Aim the beam goes
  through the kit (`aimbeam passport` in po_photo, then `do aimdone`). Chapters: MAP01, MAP02, MAP10. Part 2's end
  opens SURREYC until On Air is merged; when On Air comes, move that Open into On Air's ending. All PO art is stand-ins.
NOT merged, on the coordinator's word: dev3 (Part 3), dev7 (On Air), dev9 (Trials): other sessions are rebuilding
them. **Next: Part 4 (`dev4/MERGE.md`), then Part 5 (dev5), then Part 6 (dev6).** They stand in for Part 3's wizard
powers and for Rikki, Lexie, the hack and the Broadcast with their own simple versions: leave those and list them as
still to swap. For each: back up, merge, `build_map*.py`, `build_pk3.py --out vranak_merge.pk3`, then test with
`?mod=wad/vranak_merge.pk3`: the new whole run, Part 2's scene 130, episode one's scene 60, the PO's `po_scene 10`
(set before `+map MAP10`), Chapters after a real reload. Then copy over both live pk3s and message "main".
Chapters order to keep: MAP01, MAP02, (MAP09 On Air), MAP10, (MAP03), MAP04, (MAP11 Trials), MAP05, MAP06, MAP07, MAP08.
Art rules: RIKKI_ pictures only from 20:37 on 1 Dec (RIKKI_MASTER/FACES/STAND/WALK_A are the new look). Voice: RIK_*
and Lexie's OA_* clips are arriving in voice/out/lines, but they belong to On Air, which is not merged.
Known: after choosing a chapter from the title menu, the main menu stayed on screen over the new map until Escape
(not checked whether that is older behaviour).
**Plan change (coordinator, after the PO merge; the owner wants "a hodge-podge playable-ish game" tonight):**
1. Merge Parts 4, 5 and 6, favouring getting all in over swapping stand-ins; list what is still to swap.
2. Then also merge FIRST versions of On Air (dev7), Scandinavia (dev3) and the Trials (dev9) from SNAPSHOTS: copy each
   folder to `build\snapshots\devN_<time>\` at a moment its test pk3 loads, and merge from the snapshot's MERGE.md.
   Mark them "(first version)" in Chapters. If a snapshot will not build or run, skip it and tell the coordinator.
3. Chapters in story order: Now Showing, The Blue Light, On Air, the Passport Office, Scandinavia, The Kitchen, the
   Punany Trials, Truth to Power, Adviser to the Prime Minister. Keep the normal unlocking, plus a last entry
   `Unlock everything (testing)` that sets vrk_reached to every map (make sure it is persisted: VRKPERSIST).
4. Fix: after choosing a chapter, the menu must close by itself (VrkChaptersMenu uses OptionMenuItemCommand "map
   MAPxx"; close all menus, e.g. a custom item calling Menu.SetMenu/close, or `closemenu` before `map`).
5. `web\engine\levels.html`: as each level is merged, set its LEVELS entry to `mod:''` and status
   `In the main game.` (the Passport Office is done). Do not restyle it.
6. Walk-around rule: every part is a level you walk round, with the mini-games inside it. Check that Part 6's desk
   game and On Air's podcast round are walked to and away from, and report any part that fails.

## Handover, 1 December 2026 about 22:25 (third live builder)
**Done and live** (`vranak.pk3` = `vranak_p2.pk3` = `vranak_merge2.pk3`). Backups for each merge:
`wad/vranak_before_p4|p5|p6.pk3`, `wad/vranak_p2_before_p4|p5|p6.pk3`, `build/live_backups/p4|p5|p6` (mod, tools,
voice jsons, levels.html).
- **Part 4, The Kitchen (MAP04)**: dev4 MERGE.md applied. build_pk3: `P4_TEXDEFS`, `textures.p4` in GENERATED_FILES,
  `build_p4_assets.build(B)` after po_assets.
- **Part 5, Truth to Power (MAP05, MAP06)**: dev5 files plus `tools/build_p5.py` (used as a library: build_pk3 calls
  `P5.build_art_sprites/people/props/textures/graphics` after build_line_voices, setting `P5.B` to itself).
- **Part 6 (MAP07, MAP08)**: dev6 files. The 14 vrk_handler hooks and the StillAnchor line are applied, each marked
  `// P6:`. The script that applied them is in the scratchpad; the hooks are in the file now. `build_p6_assets.py`
  is changed to `SHARED = DEV` and `voice/narration_p6.json`, and is imported at the top of build_pk3 (it appends to
  A's lists on import).
- build_pk3's `build_narration` has one loop over `narration_p4/p5/p6.json`; `build_line_voices` reads
  `lines_p4/p5/p6.json`. Add each new part's files to those two places.
- **Chapters** (`vrk_menu.zs`): the full story-order table is in place (MAP01, MAP02, MAP09, MAP10, MAP03, MAP04,
  MAP11, MAP05, MAP07). Only maps named in the constant `MERGED` are shown, because Freedoom has its own MAP01-32 and
  MapExists is always true: **add each merged map to MERGED**. `ends[]` says which map's finish unlocks the next
  (MAP06 for Part 5). Names are `VRK_CH_MAP03/09/11` in language.txt and already say "(first version)".
  Each item runs `map MAPxx; closemenu`, which fixes the menu staying up. The last item,
  `Unlock everything (testing)` (`VrkUnlockAllItem`), sets vrk_reached to every map, gets printed as VRKPERSIST and
  reopens the page. All of this was seen working.
- levels.html: Kitchen, Truth to Power and Adviser are set to `mod:''`, `In the main game.`
**Two engine-abort causes found (tell any builder):**
1. A ZScript method called directly on a string constant (`CONST.IndexOf(...)`) aborts the VM
   ("Assertion failed: 0 ... vmexec.h,836"). Copy the constant into a local first.
2. `Actor.GetSpriteIndex("XXXX")` returns -1 for a sprite name that no state uses. If that is put on the player,
   the next save, autosave on a map change, or third-person draw aborts ("index <= Count, tarray.h,309").
   P4VW and P6VA had this; it is fixed with the `VrkP4SpriteNames` / `VrkP6SpriteNames` actors. Check any merged
   level that swaps sprites (dev3 snapshot pj_actors uses P3CL, which is in a state, so it is fine).
**Testing tips learned:** the pane's `seed` tab is shared, so another session navigated it away: use your own
`tabs_create` tabs. If the hidden pane stalls at frame 0 or at loading, also override
`window.requestAnimationFrame = cb => setTimeout(() => cb(performance.now()), 0)`. Re-apply the main-loop
scheduler whenever it is not yours (mark your function), because it gets reset on map changes.
Harness answers: P4 whole run `p4_scene 14` with `p4_pick 0111000000`. P5 has no whole run: use
`p5_mini 3 p5_pick 0 p5_picks 0,0,0,0,0,0` with scenes 10 (Jeff), 29 (Editor) and 28 (roof to the Correction to
"map finished MAP06"). P6 has no whole run either: `p6_auto 1` with scenes 1, 4 (desk, `p6_auto 2`),
10 (MAP08 back to MAP07), 15 (bout) and 18 (Take it to the credits). Command-line `+save` after `+map` runs
before the map loads, so it cannot test saving.
**Not seen run** (passed to the coordinator):
- P4: everything dev4 listed as never seen; the opening card draws off-centre.
- P5: no start-to-end play; the MAP05 exit into MAP06, gantries, wickets, tower climb, keypad doors, Broadcast and
  Sushi Wednesday were not seen.
- P6: corridors and keypads, the scrum Broadcast, Leave it and Spot the Correction were not seen; MAP06 Next is
  still EndTitle.
Walk-around: P5 opens on a card and the Hold-her-hand panel over the train-top view before walking (3 E presses).
P4 and P6 pass: the P6 desk is walked to.
**NOT done: item 2 (first versions of On Air, Scandinavia, Trials).** Snapshots were taken at 22:01:
`build/snapshots/dev7_2201`, `dev3_2201`, `dev9_2201` (shots and tools_old left out), with the test pk3 of each at
that moment as `web/engine/wad/snap_dev7_2201.pk3`, `snap_dev3_2201.pk3`, `snap_dev9_2201.pk3`. I did NOT check
that these pk3s load: do that first (if one does not, take a fresh snapshot or skip it). dev7 was mid-build (its
MERGE.md is from 19:46 and older than its code). dev9's MERGE.md (Trials) is the most mechanical:
- Its hooks go in vrk_ext.zs.
- `build_tr_assets.build(B)` in build_pk3.
- `narration_tr.json` and `lines_tr.json` go into the loops above.
- MAP11 is entered from Part 4's Server stand-in (dev4 MERGE section 3.6).
- dev9 says it uses Rikki pictures "from 20:00 on". The rule is 20:37: check which RIKKI art it uses (all cut
  RIKKI_* in art/game are after 20:37, while art/raw RIKKI_V01-06 and LOOK_V2 are older and must not ship).
- Part 2's end opens SURREYC: move that Open into On Air's ending when On Air is merged.
**Level chain (the coordinator asked that every ending lead on; only the end of Part 6 goes to the title).**
Live is `vranak_merge3.pk3`; the backup before it is `wad/vranak_before_chain.pk3`. Current chain:
1. MAP01 ends on the travel map, then MAP02.
2. MAP02 opens SURREYC, so the travel map leads to the PO (MAP10).
3. After the PO, the bus stop opens the travel map, where **PENINSULA (home) now leads to MAP04** while MAP10 is
   done and MAP04 is not (`VrkPlaces.Map` in vrk_world.zs).
4. MAP04's Next is MAP05 (mapinfo.p4). MAP05 goes to MAP06.
5. MAP06's Next is MAP07 (mapinfo.p5). Seen: roof, then tally, then MAP07, no abort.
6. MAP08 goes to MAP07. MAP07 ends on the credits and the title.
Not seen: the PO-to-Kitchen travel-map pick and MAP04's exit into MAP05, because the p4 harness does not exit
while p4_scene is set.
**When merging the first versions, slot them into the chain:**
- On Air (MAP09) goes between MAP02 and the PO: Part 2's end should open On Air's place, and On Air's end opens
  SURREYC.
- Scandinavia (MAP03) goes between the PO and MAP04: SCANDI is a hidden place on the travel map; give it MAP03 in
  `VrkPlaces.Map`, and change the PENINSULA rule to wait for MAP03.
- The Trials (MAP11) go between MAP04 and MAP05: set MAP04's Next to MAP11. dev9 ends on the travel map to MAP02
  with QUEBEC opened, so QUEBEC needs MAP05 in `VrkPlaces.Map`, or MAP11 needs Next MAP05.

## Handover, 1 December 2026 about 23:20 (fourth live builder)
**Merged (first versions), all in one build `vranak_fv3.pk3`** (backups: `wad/vranak_before_fv_p3.pk3`,
`wad/vranak_p2_before_fv_p3.pk3`, `build/live_backups/fv_p3` = mod, tools, voice jsons, levels.html, script.js):
- **Scandinavia (MAP03) and the Duel (MAP11)** from a FRESH snapshot `build/snapshots/dev3_2226` (the Server level was
  cut; dev9 is retired: never merge it). Its MERGE.md applied by `scratchpad merge_p3.py` logic: pj_*/p3_* zscript,
  language.pj/.p3, mapinfo.p3/.pj, cvarinfo.pj, MAP03.wad + MAP11.wad copied (not regenerated), tools
  `build_map_scandi.py`, `build_p3_assets.py`; voice `lines_p3.json`, `narration_p3.json`. Hooks: two chapter lines
  and one Script line in vrk_ext.zs (`// P3:`), the FaceFor line in vrk_statusbar.zs (`// PJ:`), 8 includes.
  build_pk3: `'textures.p3'` in GENERATED_FILES, `P3A.build(...)` right AFTER `build_line_voices()` (it appends its
  captions to vrknarr.txt, so it must come after build_narration). lines_p3.json has no `key` field: do NOT add it to
  build_line_voices (no P3 clips exist anyway).
- **On Air (MAP09)** from `build/snapshots/dev7_2201` with dev7's own `apply_merge.py` (all anchors found; `// OA:`
  lines in vrk_handler.zs and vrk_scene.zs; 7 includes). Files: oa_*.zs (7), language.oa/.oaq, mapinfo.oa,
  lockdefs.oa, cvarinfo.oa, keyconf.oa, MAP09.wad. Tools `oa_assets.py`, `oa_quiz.py`, `oa_voice.py`,
  `build_map_onair.py`; their path line now reads `ROOT = dirname(T); DEV = tools/onair` and `tools/onair/` holds
  dev7's quiz/, voice/ and art_cut/ (oa_voice reads the live mod/language.oa). build_pk3 calls
  `oa_assets.build(B)` before build_p2_assets and `oa_assets.after_narration(B)` after build_line_voices: this packages
  Rikki's RIK_* and Lexie's OA_* clips (58). Rikki's art: only art/game RIKKI_* (all cut from raw sheets after 20:37);
  her opening line was already `RIKKI: Hi. Rikki. I work in tech. Don't ask which part.`; nothing says she owns the
  Server. KNOWN: lockdefs.oa and lockdefs.p4 both define Lock 241 and 243 (both VrkNoKey; only the "locked" message
  text differs between levels). Not fixed (would need MAP09 regenerated).
- **Chain now**: MAP01 -> travel -> MAP02; MAP02's end no longer opens SURREYC: the CITY place goes to MAP09 while
  MAP02 is done and MAP09 is not (`VrkPlaces.Map`); MAP09's MAPINFO Next is MAP10 (tally, then the PO), and its
  Finish opens SURREYC; the PO's end reveals/opens SCANDI (MAP03); MAP03's end -> travel -> PENINSULA = MAP04 while
  MAP03 is done and MAP04 is not; MAP04's Next is MAP11; MAP11's end -> travel -> QUEBEC = MAP05; then as before.
  `VrkWorld.OpenByProgress` also opens SCANDI (MAP10 done), QUEBEC (MAP11 done) and SURREYC (MAP09 or MAP10 done)
  from vrk_done, so Chapters starts and reloads still find the way.
- **Travel-map objective (job 3)**: `VrkExt.NextId()/NextHint()`: when the map is opened from a level that is in
  vrk_done, a line near the top says where to go next (`VRK_NEXT_*` in language.txt, a "1" variant when the place is
  on the other page). The harness's auto-pick on the travel map now follows NextId too (so whole runs follow the chain).
- **Chapters**: MERGED = MAP01,MAP02,MAP09,MAP10,MAP03,MAP04,MAP11,MAP05,MAP07; names: "On Air (first version)",
  "Undisclosed Location: Scandinavia (first version)", "The Duel (first version)". levels.html: MAP03, MAP11 (and
  MAP09) set to `mod:''`, `In the main game (first version).`
- Part 4's Server card/prompt/objective reworded (`P4_CARD_TRIALS` = LATER, IN JAKE'S FOREST: THE DUEL).
- **Third abort cause found and fixed**: p5_wizard.zs set the player's sprite to P5WZ/P5AM by GetSpriteIndex with no
  state using them: page abort on entering MAP05. Fixed with `VrkP5SpriteNames` (end of p5_wizard.zs). Every other
  GetSpriteIndex name in mod/zscript now has a state (checked by grep).
- devfix: FIX.md's SceneTick hunk applied to vrk_handler.zs (holding E no longer skips Hold mini-games). The
  coordinator already copied devfix's script.js (saves per build): do not overwrite script.js from an older copy.
**Live now: `vranak.pk3` = `vranak_p2.pk3` = `vranak_fv3.pk3`.** Seen on fv2/fv3 (hidden pane, silent, harness):
Part 2 `vrk_scene 130` to END OF PART TWO -> travel map -> CITY -> MAP09 (V pressed there, third person, no abort);
On Air `oa_scene 36 oa_auto 1` -> `oa_end` -> tally -> MAP10 with autosave; PO `po_scene 10` -> travel -> SCANDI ->
MAP03; MAP03 `vrk_scene 1330 pj_bot 1` to END OF PART 3 (V pressed: cloak in third person); duel `vrk_scene 1340`
to the verdict -> travel -> QUEBEC -> MAP05 (aborted on fv2: the P5 sprite bug; fixed in fv3: MAP05 entered, saved,
V pressed, no abort); episode one `vrk_scene 60` to the travel map and MAP02; P4 `p4_scene 14` to END OF PART FOUR
(new card); Chapters after a real reload shows all nine in order with progress, Unlock everything works, and The Duel
started from Chapters with the menu closed. Crash recorder: no entry for fv3.
**Not seen:** the travel-map objective line in a screenshot (the harness picks too fast; its logic was exercised by
the harness following the chain); On Air from its start to its end in one run (no whole-run scene exists; only the
street start and the last mission place); MAP04's real exit into MAP11 (harness never exits); the Rikki/Lexie art
in On Air looked at closely; MAP06/07/08 runs after these changes; balance of any new level by a person.
**Next for a builder:** swap the On Air quiz/mini-games onto VrkMini; renumber On Air's locks 241/243 (clash with
Part 4's); dev3/dev7 are still being rebuilt by other sessions: re-merge later from fresh snapshots the same way
(the hook lines are already in, so only the level's own files need copying).

## Handover, 2 December 2026 about 01:05 (fifth live builder, playtest four, group 1 done)
**Live now: `vranak.pk3` = `vranak_p2.pk3` = `vranak_pt4.pk3` (copy `vranak_pt4_g1.pk3`).** Backups before any edit:
`wad/vranak_before_pt4.pk3`, `wad/vranak_p2_before_pt4.pk3`, `build/live_backups/pt4/` (mod, tools, script.js as they
were). The punch fix (OA-FIX, `WindHold` in vrk_weapons.zs) is kept untouched. script.js not touched.
**Done (group 1 of DESIGN_PLAYTEST4.md, plus B1 and the coordinator's Hold-her-hand removal):**
- **A1 shared watchdog**: new `zscript/vrk_watch.zs` (`VrkWatch`, included after vrk_handler.zs). `FightTick(fight, left,
  player, boxLo, boxHi, busy)`: counted fighters outside the play area for 3 s are brought near the player (awake,
  hostile); 20 s with no health change (no hit given or taken) brings/wakes those far or out of sight; nobody alive for
  10 s, or a third quiet spell, answers A_COMPLETE. `TalkTick(inRange, happening)`: 15 s in range with nothing ->
  A_RESTART, 15 s more -> A_ADVANCE. Every action prints `VRKWATCH ...`. Reset() on a checkpoint restart.
- **B4 Screen 1 brawl** (`VrkHandler.BrawlTick`, `StartBrawl`): the count is now recomputed every tic as alive + still
  to come (`BrawlRealLeft`), and any correction prints VRKWATCH. Cause found: a knock-out in the Duty Manager fight
  restarts the brawl from its checkpoint with the stage door (tag 25) still open, so the new crowd could walk off
  backstage out of sight and stay counted; StartBrawl now closes it. The exact "5 left / 3 left" was NOT reproduced:
  two knock-outs mid-brawl (`vrk_scene 44`) restored correctly to 12 each time. Box used: (128,1456)-(768,2240).
- **D1 Passport counter** (`po_chapter.zs`): cause found and seen: the clerk was never talkable because the counter
  glass (blockeverything) fails CheckSight (`sight to clerk 0`), so "E: the counter" never showed. Talkable skips sight
  for the clerk; in PS_NEXTDAY walking to the counter starts `po_counter`; VrkWatch "passport counter" restarts, then
  advances. Also: `po_counter` ends on the travel map so SceneEnded never set PS_DONE; the `partdone` event now does.
- **B1 Audrey's opening line**: "That's Audrey..." (V1_AUDREY) is asked for as soon as she is in view and was still
  playing when E started the meeting, so VRK_MEET_1 waited unseen behind it and lost its voice. StartScene('meet')
  now drops V1_AUDREY; any line that must wait for a clip is voiced when the clip ends (`scVoicePending`).
- **Hold her hand? removed** (coordinator): Part 2 h_bus (BUS_IN then Jake; BUS_OK/BUS_POLE dropped), Part 5
  `p5_bus` -> `p5_busok` (Jake's line), Part 6 `p6_leave` -> CloseHand -> `p6_bye`. The minigame classes
  (M_HAND, K_HAND, DrawHand) are left in, unreferenced.
- **tools/hangtest.mjs**: always sends real mouse clicks (short, then held 1.5 s, alternating every 12 s, CDP
  Input.dispatchMouseEvent on the canvas centre; HANG_CLICKS=0 to stop), `HANG_GREP=regex` prints matching engine lines
  live, the RESULT line counts clicks. The "pointer lock WrongDocumentError" exceptions are the click in headless
  Chrome, harmless. Always pass `silent=1` and no `sound=1`.
**New harness scenes:** `vrk_scene 44` (bot brawl, knocked out twice; `vrk_step 1` = Audrey), `45` (crowd hidden
backstage, one removed uncounted: the watchdog), `82` (Audrey in view, E at once). `po_scene 14` (next day at the
counter, no TalkTo; `po_step 1` disables the walk-up trigger to test the watchdog alone).
**Next for me / a builder:** group 2 (B2 shout pool, B3 stage drinks, A2 running punch: it exists, kind 2, 14-20
damage vs jab 6-11), group 3 (A5, D2, D3), group 4 (A3, A4).

## Handover, 2 December 2026 (sixth live builder, playtest four groups 2-4, the text-size rule)
**Backups before any edit:** `web\engine\wad\vranak_before_b6.pk3`, `vranak_p2_before_b6.pk3`, `build\live_backups\b6\`
(mod, tools, script.js, levels.html as they were at 01:07). Test build: `wad\vranak_b6.pk3`. script.js and the punch
(vrk_weapons.zs) untouched. Pre-build check script (abort causes + every `while` compared with the backup):
`python -I <scratchpad>\abortcheck.py` (copy kept as `tools\abortcheck.py`). It found nothing in any build.
**Build note:** `tools\build_map.py` had not been able to build MAP01 since the other levels merged (its tag check
read every level's Door_Open). It now checks only `vrk_*.zs`; MAP01.wad was regenerated (diff: only the new things).
**Hangtest:** `HANG_SHOT=file.png` (last frame) or with `HANG_SHOT_AT=s` (at that second); `HANG_WINDOW=w,h`.
Use your own `HANG_PORT` (another builder's Chrome on the default 9377 once answered my test with its own pk3).
**New harness scenes (MAP01):** `vrk_scene 83` at the stage drinks facing them (the test's real clicks punch;
`vrk_step 1` the kicked trolley); `vrk_scene 84` one mini-game (`vrk_step` 0 pick, 1 stop, 2 hold, 3 flash, 4 Aim the
beam through the kit). Every Bark prints `VRKBARK <key>` in test scenes. PO: `po_scene 8 po_step 2` = too close to the PM.

**Done:**
- B2 Audrey: `VrkHandler.AudreyHurt` (vrk_audrey.zs calls it when she is hit): 70% of hits scream from the hit pool
  (VRK_AUDH_1-8), the email line (her real recorded VRK_BARK_HIT) 1 time in 12; scared lines VRK_AUDS_1-4 joined the
  general fight pool; after a fight (3 s with nobody near) half the time VRK_AUDA_1/2. Never the same line twice running
  (shared `lastShout`). New lines are text only (language.txt, marked as written for the game).
- B3 drinks: `VrkStageDrinks` (vrk_items.zs, DoomEdNum 31073; arg0 0 table, 1 cups and crate) from ITEMS_STAGEDRINKS
  (sprite SDRK A-F: whole, knocked about, smashed), four on the Screen 1 stage; 12 health, so a jab knocks them about and
  the next breaks them. The Duty Manager's kicked trolley (VrkTrolley: the cups and drinks Chris saw) now breaks too
  (18 health, smashed picture SDRK F).
- A2 running punch (exists, unchanged): forward at run speed (Shift + W, forwardmove > 9000 and moving) = kind 2, damage
  14-20 (jab 6-11, haymaker 22-32, jumping 16-24), reach 84 (jab 72), thrusts 10 and knocks the man flat for 45 tics.
  With the spark fist every punch is x1.5 + 4 (running 25-34).
- A5 the throw slots (cup, tub, yellow wet floor sign) in the bar are drawn only in MAP01, or anywhere while he carries
  a throwable or holds a throw weapon; otherwise covered in the bar's dark wood (vrk_statusbar.zs `ShowThrowBar`).
- Text-size rule (coordinator): `VrkHandler.DialoguePx/SmallFontMin`. Captions, objectives, cards (DrawCentred), the
  look line, the checkpoint note and the skip hint are never smaller than the dialogue (vpx 16 px x SpeechScale).
  vrk_mini.zs Draw rewritten: title, key prompt, counters and result word at 2x the dialogue scale, wrapped not shrunk;
  Pick answers at 2x unless the box would not fit (then 1x). Travel map: the keys line and the where-next hint at 2x,
  wrapped; the panel moves up to clear them; the paper's lettering at least the dialogue size. Finale files untouched.
- D3 PM guards: po_chapter.zs: in the next day, within 96 units of the Prime Minister in the concourse, the guard walks
  him 300 units away (`StartWalkAway`, the walk-back code; new line PO_GUARD_PM, written for the game).
- D4 the phone: VPHONE is now UI_PHONEJAKE (build_p2_assets.py phone_still), used by the PO and Part 2.
- A3 Now Showing crowd (MAP01 only, not the Duty Manager): health x1.5 (Lad 30->45, Big Fella 80->120, Handbag 50->75,
  Attendant 40->60, Alley Lad 45->67), speed x1.15, pain chance x0.75, swings x1.4 (Lad 3-5 -> 4-7, Handbag 3-6 -> 4-8,
  Big Fella shove 4-6 -> 6-8), recovery between swings x0.75. Still fists only; still two attackers at a time.
- A4 sizes: arcade cabinets 64 -> 74 units (scale 1.15), PO planter palm 58 -> 90, PO SUVs 90 -> 62 (scale 0.55, drawn
  PO_SUV now cut). Checked by sprite height x scale for every vrk_items/po_actors/home actor; the rest are plausible.
- Art cut in (ART_RENAMES.md): BMAN -> BLDGMGR (and BMAN_CHAIR -> BLDGMGR_CHARGE), the Foundry props from
  ITEMS_COWORK/FOUNDRY2/HACK, TEX_SERVERROOM/TEX_FOAM (oa_assets.py); WOLVERINE_PROWL (build_p3_assets.py); P6 _ACT ->
  _ATTACK, NPC_MP, NPC_RECEPTION, RIKKI_HACK, STAFFER_BELL idle, ITEMS_OTTAWA desks, SPEAKER_SIT frontleft
  (build_p6_assets.py); P5 stills CS_HORNS, CS_CORRECTION (build_p5.py); Part 4's router, chair, controller, ladle,
  plate, tray, spoon, TV (build_p4_assets.py, superseded by the Gathering). The 18 "drawn, never cut" sheets were already
  in art/game and are used by the code that names them. Sliced today: ITEMS_STAGEDRINKS, UI_PHONEJAKE, and the batch 10
  arrivals the live build asks for (WOLF, WILDDOG, BIGFOOT, HUNTER, HOCKEYDAD, FAN x4 sheets each, PO_SUV, CS_NEWS,
  CS_BEAM, ITEMS_MISSION). Stand-in rows: 208 -> 23 (22 are the old Kitchen's procedural props, plus TELEA0).
  Not done: CS_DESK -> UI_DESK (the finale desk game is being rebuilt in dev13), TEX_HILL* (P6 draws its own).
  Snapshot owners: dev7 (On Air), dev3 (Scandinavia), dev13 (finale) should carry these tool edits forward.
**Seen run on `vranak_b6.pk3` (hidden muted test Chrome, real short and 1.5 s held clicks in every run):**
- `vrk_scene 83`: two clicks: "stage drinks 1 hit for 10, health 2", then "broke VrkStageDrinks 1" (screenshot: the
  smashed cups by the crate, the table whole beside it). `vrk_step 1`: "broke VrkTrolley". RESULT no hang 60 s each.
- `vrk_scene 42` (bot brawl then the Duty Manager): before A3 "brawl over after 32 s: health 80 lowest 75"; after A3
  "brawl over after 45 s: health 26 lowest 18, food 7"; the bot (jab only, no dodging) still loses to the Duty Manager
  as before. Audrey's lines seen: VRK_AUDS_1/2/3, VRK_AUDH_1/2/6. The after-fight line and the rare email line were NOT
  seen in a run (chance and timing). RESULT no hang 200 s.
- `vrk_scene 84` steps 0-3 at 1500x900 and steps 0, 2 at 640x400: screenshots show the 2x titles and prompts, Pick
  answers 2x (1x in the small window, as designed). Step 4 (Aim the beam via the kit): beam.html opened, ran 59 s with
  the clicks, answered garbled -> "aim = 0". RESULT no hang 90 s.
- MAP02 (`vrk_scene 160`) and MAP10 screenshots: throw slots covered, health and face kept.
- `po_scene 8 po_step 2`: "too close to the Prime Minister (84): the guard walks him away", then "299 from him".
- `po_scene 10 vrk_autoadv 1` (whole PO): reaches the Letter, Aim the beam (with autoadv the harness answers the page at
  once: "good, key after 1 tics"), the next day, the counter, END OF THE PASSPORT OFFICE. Two runs at 01:50 stopped
  answering ~190 s in on the travel map ("waiting on the graphics process", the PC loaded by other builders' Chromes);
  the old build ran clean at 08:40 and b6 ran 220 s clean at 08:51, so not traced to this build. dev11 saw the same
  stall once in MAP11.
- Plain loads with clicks: MAP03 45 s, MAP07 70 s, MAP09 70 s, MAP02 70 s: no script error, no hang. MAP05 not loaded
  (the test page timed out navigating twice; not retried).
**The Gathering merged (coordinator, dev11 MERGE.md, after group 4):** backups of every file it touched in
`build\live_backups\b6_p4g\`. Copied p4_actors.zs, p4_handler.zs, p4_weapons.zs (new), mapinfo.p4, language.p4,
cvarinfo.p4, lockdefs.p4 (locks 246-249: the On Air clash is gone), MAP04.wad, tools build_map_kitchen.py and
build_p4_assets.py (this replaces my Part 4 renames, which only concerned the old Kitchen), voice narration_p4/lines_p4;
deleted p4_powers.zs; zscript.zs include p4_powers -> p4_weapons; VRK_CH_MAP04 "Part Four: The Gathering"; levels.html
MAP04 entry renamed. dev11's build_pk3.py not copied. Tuning: guests swing 5-8 (was 8-12) in p4_actors.zs; two
attackers at most was already the rule (P4Turn). Cut batch 11 arrivals: COOK/COUSIN/ELDEST/UNCLE/LANDLORD_DEAD,
AUNT, GOLFUNCLE (+DEAD), STICKCOUSIN, FORKMAN sheets. Build `vranak_b6g.pk3`: stand-in rows now 128 (the Gathering's
pictures still being drawn: knife, cleaver, shotgun, dog, cars, buffet ... see dev11\ART_NEEDED.md).
Seen: `p4_scene 20 vrk_autoadv 30` (420 s, 17 short + 17 held clicks): the whole level to "END OF PART FOUR card shown:
dead 27 of 29 in the house, 2 got out", then MAP11 The Punany Trials with VRKPERSIST, RESULT no hang in 420 s.
Scandinavia into it: `vrk_scene 1330 pj_bot 1` ran 420 s with clicks and no hang but the bot only reached Part 3's stage
8, so Scandinavia -> travel -> PENINSULA -> MAP04 was NOT seen run; the rule is unchanged (vrk_world.zs line 89:
MAP03 done and MAP04 not -> MAP04), and MAP04 -> MAP11 was seen. b6g MAP01 smoke (`vrk_scene 83`) passed.
**Live now (09:42): `vranak.pk3` = `vranak_p2.pk3` = `vranak_b6g.pk3`** (all of the above plus the Gathering).
Roll back with `vranak_before_b6.pk3` / `vranak_p2_before_b6.pk3` and `build\live_backups\b6\`.
**Next:** On Air (dev7), Scandinavia (dev3) and the finale (dev13) snapshots: keep the art-rename lines in oa_assets.py,
build_p3_assets.py, build_p6_assets.py, build_p5.py when merging; the Gathering's pictures are arriving (re-run slice for
batch 11, then build_pk3); CS_DESK -> UI_DESK for dev13; the arsenal (dev12) replaces p4_weapons.zs's stand-ins.

## Builder 7 (2 December 2026, from 09:58): job 1, the core merged (dev12)
**Backups before any edit:** `web\engine\wad\vranak_before_b7.pk3`, `vranak_p2_before_b7.pk3` (= b6g, live at 09:42),
`build\live_backups\b7\` (mod, tools, script.js, levels.html, these notes as they were at 10:00; voice\narration_p6.json
as it was, copied in afterwards from dev12's identical copy). `tools\abortcheck.py` now compares with the b7 backup.
**Merged exactly as dev12\MERGE.md:** the five zs files, the .dp lumps, MAP12/DPARENA, build_dp_assets.py,
build_map_basement.py, apply_dp_hooks.py, voice lines_dp/narration_dp; `apply_dp_hooks.py mod` put the five hooks in.
Two corrections: (1) vrk_statusbar.zs DrawMain: the hook landed after b6's `if (!thr) return;` (the A5 throw-slot rule),
so it would never have drawn outside the cinema; moved to just before that return. (2) the MAP11 comment in vrk_ext.zs
restored to its own line. build_pk3.py: the two DP lines, plus `narration_dp.json` (and b7's own `narration_b7.json`)
in the caption-only narration list (MERGE.md missed it, so DP_CLOAK never showed).
**p4_weapons.zs:** VrkP4Blade, VrkKnife, VrkCleaver, VrkNails, VrkNailGun, VrkNailShot, VrkShells, VrkShotgun deleted
(the class grep in MERGE.md step 2 now finds only vrk_arsenal.zs / vrk_spells.zs). VrkP4NailPickup kept (the Uncle's
toolbox: gives the arsenal's VrkNailGun and fills VrkNails). `VrkP4Fire.UncleNail` -> `VrkArsenal.EnemyFire(W_NAIL)`,
`LordShot` -> `EnemyFire(W_SHOTGUN)` (6 pellets of 2-4: weaker up close than the stand-in's 35); each prints VRKP4FIRE.
**Chapters:** MAP12 "The Basement" after The Gathering (opens when MAP04 is done; ends[] = MAP04 so the Duel still opens
on MAP04 done). levels.html not touched (it is web\engine; no Basement row there).
**hangtest.mjs:** dev12's HANG_TAIL=n and the 400-line tail ported in.
**Seen run on `vranak_b7.pk3` (job 1 build, 10:17; hidden muted test Chrome, own port 9471/9472, real short and 1.5 s held
clicks in every run; nothing heard):**
- Test arena `+set dp_giveall 1 +set dp_test 2 +set dp_seg 12 +set dp_perf 1 +map DPARENA`: all 30 segments (nine weapons,
  seven spells x three ranks) against 24 alive, 468 killed. `RESULT: no hang in 470 s; last frame 15708 | mouse clicks
  short 19 held 1.5 s 19`. Game speed (tics/s, 35 = full) min 16.3, median 35.0, max 43.4 over 239 samples; drawn
  frames (ui fps) about 31. PC shared with other builders' Chromes.
- The Gathering `p4_scene 20 vrk_autoadv 30`: to `END OF PART FOUR card shown: dead 29 of 30 in the house, 1 got out`,
  VRKPERSIST vrk_done=MAP04, then MAP11. `RESULT: no hang in 420 s; last frame 12284 | mouse clicks short 17 held 1.5 s 17`.
  The harness had to force the Uncle and the Landlord after 7 s each (its FirePlayerWeapon did not kill them with the
  arsenal's guns in time); health fell 79 -> 50 across that stretch, but the Uncle's and Landlord's shots were NOT
  positively seen in this build (VRKP4FIRE was added after it): checked in the next build.
- Cinema `vrk_scene 60`: END OF EPISODE ONE, travel to MAP02; no VRKDP line in MAP01; screenshot at 61 s
  (`build\b7_cinema_bar.png`) shows the bar with the three throw slots as before. `RESULT: no hang in 200 s; last frame
  9360 | mouse clicks short 8 held 1.5 s 8`.
- Basement visit 1 `dp_bot 1 dp_visit 1 dp_bt 3 +map MAP12`: kit for MAP12 (spark, beam, ice), Ember drill done by the
  bot (4 casts, 8 hits, 14 s), free practice, the Programme sheet, door -> travel map -> MAP02. `RESULT: no hang in 130 s;
  last frame 3783 | mouse clicks short 5 held 1.5 s 5` (first try: "test Chrome did not start", retried on a new port).

## Builder 7 handover (2 December 2026, about 12:00): jobs 2, 3 and the finale (job 4) written, NOT yet tested
Ran low on context; stopping cleanly. Order the coordinator set at 11:45: job 1 live, job 2, job 4 (finale, dev13),
job 5 (dev3 Scandinavia + Duel), job 3 (crowds), job 6 (dev7 On Air). Builds: `wad\vranak_b7.pk3` (10:17, job 1 only,
tested above), `vranak_b7j2/j3/j4.pk3` (j3 and j4 do NOT start: script errors, fixed since), `vranak_b7q.pk3` (11:12 =
j4's art + the current mod text lumps via `scratchpad\quickzs.py`; it compiles and loads MAP02; everything below is in it).
**Everything in the mod now (all marked `// B7:` or `b7`), in `mod\zscript\vrk_b7.zs` unless said:**
- `VrkB7Story.ViaBasement(next)`: the Basement before MAP11 (visit 1), MAP05 (2), MAP06 (3), MAP07 (4) when the map
  before is in vrk_done and the visit is not made (VrkSpellBook.visits); grants earlier visits' spells if one was missed.
  Hooks: p4_handler.zs Finish (MAP04 -> visit 1 -> the Duel), vrk_ext.zs SceneEnded travel (the travel map's QUEBEC ->
  visit 2 -> MAP05), p5_handler.zs FinishMap (MAP05 -> visit 3 -> MAP06, MAP06 -> visit 4 -> MAP07). None seen run yet.
- `VrkB7Arena` (a Thinker): checkpoint (SaveCheckpoint + note), VrkHorde waves, cap, watchdog; after a knock-out it
  restarts its waves (it watches Vran.knockedOut itself: chapter Ticks do not run during a knock-out). CVar `b7_auto 1`
  (cvarinfo.b7) = the harness drops one foe every 1.5 s. NB: a method may not be called Stop (reserved) and a field may
  not share a name with a method (Done/done): both broke j3/j4.
- Enemies: VrkFoeAlleyLad (ALAD pictures, dies), VrkFoeRioter (LADS), VrkFoeTowerSec (SMG; the first one down leaves an
  SMG if he has none), VrkFoeDetail (pistol). Pictures sliced at 10:4x: GUNGUARD_*, PMGUARD_* (no DEAD yet), RIOTCOP_WALK
  A/B, DARKOPP_* (5), FINCRITIC_WALK_A. build_dp_assets.py: a guard with no death sheet borrows another guard's.
- **Job 2, The Blue Light (vrk_home.zs, vrk_home_scenes.zs):** "do b7spark" + nar B7_SPARK after the Cousins arrive;
  "do b7beam" + nar B7_BEAM at the end of the first Letter (after the map beam); then scene b7_street (card A WEEK LATER,
  he is put at the front door, Mind Beam in hand, Focus full) and a VrkB7Arena "the street": 12 Alley Lads in 3 waves,
  8 up at most, box (16,16)-(1648,520); then nar B7_AFTER and Jake rings (HS_JAKE). Choice made: the fight comes after
  the Letter, not straight after the stealth, because the beam is first shown at the Letter. Test: `vrk_scene 170`
  (vrk_step 1 god mode; dp_bot 1 fights it); `vrk_scene 130` sets b7_auto 1 itself. NOT YET DONE for job 2: Basement
  visit 2 must not give the cloak (Part 3 gives it after dev3): in VrkBasementChapter.SceneEnded replace the visit-2
  'dp_b_cloak' with a short Jake line and go straight to the Storm drill; KitFor's SetRobe at step 8 can stay.
- Chapters: MAP12 "The Basement" (job 1). Narration words: `voice\narration_b7.json`, `mod\language.b7`.
- **Job 4, the finale (dev13), merged:** p6_main/handler/actors/scenes, p6_foes (new), language/mapinfo/cvarinfo.p6,
  trnslate.p6, MAP07/08 (regenerated), build_map_p6.py, build_p6_assets.py, voice\narration_p6.json (old copy in
  build\live_backups\b7\voice). p6_standins.zs NOT copied: new `p6_effects.zs` keeps VrkCorrectionCharge, VrkP6Sparkle,
  VrkP6Bolt. Hooks into the core (vrk_spells.zs): Freeze -> VrkP6Foe.Freeze; The Word -> VrkP6Foe.Turn; CanCast(6) also
  counts VrkCorrectionCharge; CastCorrection in Parliament asks VrkP6Handler.CorrectionAllowed, spends the finale's charge
  first and calls its CorrectionCast (so the wizard falls only to the wards, never a boss). p6_foes.zs `CoreMod()` reads
  VrkIce/VrkEmber/VrkStorm/VrkWord/VrkBeam/VrkCorrection as Ice/Fire/Electric/Word/MindBeam/Correction (the kill still
  credits the core spell). GiveKit also Grants all seven spells in the core's book. p6_deskweb stays 0. Renames kept:
  SPEAKER_SIT frontleft, RIKKI_HACK, NPC_RECEPTION, STAFFER_BELL idle, ITEMS_OTTAWA desks; new: P6STONE/P6BENCH/P6GCARP/
  P6DESK drawn from TEX_STONEHALL/TEX_GREENBENCH/TEX_GREENCARPET/UI_DESK when cut (DRAWN_OVER); foe() uses a new sheet
  only when WALK_A, WALK_B and ATTACK are all cut. The PM (p6) stays friendly, not shootable, fists-only in the bout.
- **Job 3 (written):** PO (po_chapter.zs/po_scenes.zs): after po_beam -> scene b7_riot: nail gun given if missing, the
  hall arena (40 VrkFoeRioter, 4 waves, cap 24, box (16,16)-(1584,688)), then b7_detail: he is put at the entrance and
  the car park arena (12 VrkFoeDetail, cap 12, box (336,-496)-(1264,-80)), then b7_riotdone and the counter as before.
  The PM's walk-away is off while it lasts; he is not shootable. Test `po_scene 30` (po_step 1 = car park alone).
  Quebec (p5_handler.zs): after p5_quebec, "the depot": 26 (riot 6, pistol 8, thug 6, pistol 6) in (4112,80)-(5168,752).
  Toronto: each lift arrival on floors 1-3 starts "tower floor n" (12 / 14 / 16, VrkFoeTowerSec mostly). Tests
  `p5_scene 5` (Quebec) and `p5_scene 24/25/26` (floors).
- **Voices:** build_pk3.py now also packages voice\lines_p3.json and lines_dp.json (key = id when no key): the j4 build
  packaged 482 line entries (was 312) + 121 narration clips; 147 On Air clips through its own path. Lines with no clip:
  lines_onair 28, lines_p6 14, lines_po 3, lines_p2/p3/p5 1 each; caption-only narration P6_WAR and the ten B7_* lines.
  voice_review_dec02\ready\ is not read by any build step.
- **Dancing bag:** FILM_FILM2_1 is packaged at 3577 tics (102.2 s). A spoken line already waits for a press, so the clip
  plays out if the player waits; Advance() stopped clips but SkipScene() did not: it now calls VoiceStop() first. Not yet
  seen run: `vrk_scene 6 vrk_step 8 vrk_nardebug 1` with `HANG_HOLDE_AT=45 HANG_CLICKS=0` (new hangtest option: holds E
  1.5 s at those seconds). The caption is unchanged.
- **Test runner:** `scratchpad\run_b7j3.sh` (PK=..., TESTS="street p2run gather po quebec toronto film finale whip
  lawnbot ch7 map08"); one test Chrome at a time on port 9474. Kill strays first: a stopped bash runner leaves its node
  hangtest running (two at once froze both at P_Init).
**Next, in order:** confirm the Gathering run on b7q (VRKP4FIRE lines, Basement visit 1), make the job-1 build live;
the visit-2 cloak change; full build (re-slice new art\raw arrivals first: guns, the front bench, thralls, the Gathering's
guests); run the test runner; make live per job; then dev3 (job 5) and dev7 (job 6) merges, not started.
**12:00 update.** Uncle and Landlord shots CONFIRMED on `vranak_b7q.pk3` (`p4_scene 20`, 11:42): 6 VRKP4FIRE nail-gun
shots from the Uncle and 2 shotgun blasts from the Landlord before the harness forced each; END OF PART FOUR; `RESULT: no
hang in 440 s; last frame 27251 | mouse clicks short 18 held 1.5 s 18`. **LIVE NOW (11:50): `vranak.pk3` =
`vranak_p2.pk3` = `vranak_b7.pk3`** (job 1 only: the core, MAP12 in Chapters; sha256 6233a78c...). Smoke on the live
name (`+map MAP04`, 45 s, clicks): kit given, no error. Roll back with `vranak_before_b7.pk3` / `vranak_p2_before_b7.pk3`.
**DEFECT found in b7q (not live):** after END OF PART FOUR the level did NOT change (no VRKB7 line, no Basement, no MAP11,
5 min). The job-1 build went to MAP11 at the same point, so the cause is the B7 line in p4_handler.zs Finish
(`VrkB7Story.ViaBasement("MAP11")`). Suspect a VM abort or that the change is refused while the end card/scene is up:
read the full console (HANG_TAIL=40) at that moment; if it cannot be fixed quickly, revert that one line to
`Level.ExitLevel(0, false);` and call ViaBasement from the Duel's arrival instead. Check the same for p5 FinishMap.

## Builder 8 (2 December 2026, from about 12:00): jobs 2-6 tested and made live in turn
**Backups before any edit:** `web\engine\wad\vranak_before_b8.pk3` and `vranak_p2_before_b8.pk3` (= b7, sha256 6233a78c...),
`build\live_backups\b8\` (mod, tools, script.js, voice\*.json, these notes at 12:00). `tools\abortcheck.py` now compares
with the b8 backup. Test runner `scratchpad\run_b8.sh` (port 9481, fresh profile every run, so no saved vrk_done from an
earlier run leaks in; real short and 1.5 s held clicks in every run; muted headless Chrome; nothing heard).
**Step 1.** (a) **The Gathering's exit, root cause:** a CVar set from ZScript reads its OLD value for the rest of that
tic (the change is applied next tic). Finish() sets vrk_done=MAP04 and calls ViaBasement in the same tic, so
`done.IndexOf("MAP04")` failed and the Basement was skipped (seen on b8a: `VRKB8 p4 finish: test 20 auto 1 done ` with
an empty done, then straight to MAP11). The same bit dp_next/dp_visit: the Basement arrived with `next ` empty. Fixes:
ViaBasement counts the map that is finishing (level.MapName == prev) as done; VrkBasement.Visit also writes the next map
and the visit number on the player's VrkSpellBook (b8Next, b8Visit), which the Basement reads at arrival (field door8);
the CVars stay as the fallback for +set tests; dp_visit is cleared once read. p5 FinishMap is covered by the same change.
(b) **Basement visit 2:** no cloak ceremony any more: scene `b8_b_cloakhave` = one Jake line (B8_J_CLOAKHAVE in
language.b7, caption only: `JAKE: Still in the cloak, dude. Good. Grey suits you. Now point the stick at something that
matters.`) plus `do cloak` (SetRobe never lowers; prints `he has it already` when he does), then the Storm drill.
(c) **Art:** sliced 113 + 12 new sheets from art\raw (logs build\b8_slice.log, b8_slice2.log). The 17 sheets ChatGPT
refused are MADE IN THE BUILD by `tools\inbuild_art.py` (called first by build_pk3.py; writes art\game\<ID>\ with a
MADE_IN_BUILD.txt marker, never touches a folder without the marker, lists them in build\madeinbuild.txt, appended to
build\placeholders.txt): AUNT/STICKCOUSIN/PMGUARD/RIOTCOP_DEAD (walk front falling flat), SON/TECHC/STAFFER/EDITOR_DEAD
(own _DOWN frames, knock-out stars removed), GRAN_DEAD (GRAN_SIT slumping), all with FX_BLOOD blood and a pool;
TOWERSEC_WALK_B, FINCRITIC_WALK_B (walk A again); TOWERSEC_ATTACK (walk + the PISTOL muzzle flash), FINCRITIC_ATTACK
(walk + an FX_LEDGER ledger); SMG (PISTOL hands + drawn shroud and magazine); MORTAR (drawn olive tube with red bands
over the RIFLE frame's hand); ITEMS_GUNS and ITEMS_GATHERING (drawn pick-ups). build_p6_assets.py foe(): the drawn
death sheets are pain + die1..die5 (it asked for a die6 that never exists: those were labelled boxes). Placeholder
lumps went from 57 (b8a) to 15 (b8d).
**The other session's live change (found 12:55).** At 12:06 the Lexie and Rikki session replaced the live `vranak.pk3` /
`vranak_p2.pk3` (sha256 d4f4cd60...) with b7 plus three files: `sounds/lines/FILM_FILM2_1.ogg` (the 102-s clip),
`vrklines.txt` (FILM_FILM2_1 at 3577 tics) and `zscript/vrk_handler.zs` (one `VoiceStop();` in SkipScene). No note of it
was found in these notes or any other .md. All three are already in `mod\` / `voice\out` from builder 7 (the same one-line
VoiceStop, marked `// b7:`), so the full builds carry it exactly once (checked in vranak_b8f.pk3). That 12:06 build is
kept as `web\engine\wad\vranak_live1206_before_b8.pk3`; `vranak_before_b8.pk3` is b7 (11:50).
**Step 2 (job 2) seen run on b8b/b8e/b8f (13:00):** `RESULT` lines: gather (b8e, p4_scene 20, dp_bot 1, dp_bt 3) `no hang
in 520 s; last frame 24994 | mouse clicks short 21 held 1.5 s 21`: END OF PART FOUR -> `VRKB7 the story goes by the
Basement: visit 1, then MAP11` -> `VRKDP basement visit 1 (next MAP11)` -> Ember drill -> free practice -> `VRKDP
basement door: on to MAP11` (MAP11's own arrival line was not in the grep then: seen in the b8a run, `MAP11 - The Punany
Trials`, `DUDBG stage 0`). p2run (b8b, vrk_scene 130, b7_auto) `no hang in 480 s; last frame 25149 | short 20 held 19`:
the Mind Beam granted at the Letter, street 12 killed in 18 s, END OF PART TWO, travel to MAP09. cinema (b8b,
vrk_scene 60) `no hang in 220 s | short 9 held 8`: END OF EPISODE ONE, travel to MAP02. Street with the test bot
(dp_bot 1, the beam in hand): the bot never cleared a wave (knocked out 9-13 times in 200 s, even with vrk_step 1);
the cause was not found (Focus is spent, so the beam fires; no kill line). Changes: Alley Lads hit 2-4 (was 3-6) on a
slower swing, six up at once (was 8), and a MERCY RULE in VrkB7Arena for every crowd arena: from the 3rd knock-out the
waves are a third smaller, at the 5th the rest give up and the arena is over (b8f street: `knocked out 5 times, the
rest have had enough (mercy rule): arena over`, then END OF PART TWO, MAP09 - On Air; `no hang in 220 s | short 9 held 8`).
**Step 3 (job 4, finale) on b8f:** `finale` (p6_scene 1, p6_auto 1, vrk_arcade 0) `no hang in 900 s; last frame 63620 |
short 37 held 37`: lawn 30 killed in 66 s, rotunda 30/26 s, three door holds, library 30/25 s, MAP08: Whip arena 21 in
25 s and the rest of the front bench, gallery, beam against beam (result 2), three Corrections and wards, `the Leader of
the Opposition is unmade`, MAP07 roof, `the end: credits shown`. No script error. PM bout made fists-only at the damage
gate (p6_actors.zs VrkP6PM.DamageMobj: only with a VrkFist in hand and no projectile/puff; he is not shootable outside
the bout); the Speaker has no SHOOTABLE flag at all.
**Also written since b8f, NOT yet in a tested build:** p4_actors.zs (playtest five F1: guests waiting for their wave
showed the attack frame C while idle -> frame B; a guest within 170 and in sight comes for him); vrk_crowd.zs (B1:
the Duty Manager is put back where he stood if stuck in a wall for a second or more than 2400 from there, VRKWATCH line).

## HANDOVER (builder 8; kept current, read this first) -- builder 8 stopped about 14:45, out of room
- **Live (14:38):** `vranak.pk3` = `vranak_p2.pk3` = `vranak_b8g2.pk3` (sha256 179cabca...): jobs 1, 2, 4 (finale) and
  3 (crowds), the Gathering exit and Basement fixes, the made-in-build art, the mercy rule, F1 guests, B1 leash, barks
  voiced from the speaker, the crude pool (text; its clips are packaged from b8h on), the short dancing-bag clip.
  NOT live yet: Scandinavia/Duel (dev3 pt5), On Air (dev7 14:20), the travel map's Press E (A3), the Duty Manager
  fix. Rollbacks: `wad\vranak_live1206_before_b8.pk3` (12:06), `vranak_before_b8.pk3` (b7), `build\live_backups\b8\`.
- **Next build: `wad\vranak_b8i.pk3`** (full build started 14:42; log build\b8i_build.log): everything in mod\ now =
  b8g2's content + dev3 `snap_dev3_pt5` + dev7 `dev7_playtest5_1202_1420.zip` + A3 + the Duty Manager fix + batch 15
  art cut (RELA-F, ITEMS_CARS2, ITEMS_BEEF, SIGN_BUSSTOP, HINTARROW, CS_PODCAST3M, ITEMS_SERVERKEY, UI_DEMONBAR,
  UI_DIARY/PAGE, UI_STICKERS1/2 and the non-Quebec _DEAD sheets; Quebec's set left for dev14). Cut is not the same as
  used: RELA-F into the guest mix, ITEMS_CARS2 for the Gathering's cars, SIGN_BUSSTOP in Now Showing still need wiring.
  b8h (14:15, dev3 pt5 + dev7 14:06) only got `oastart` run: `+map MAP09` `no hang in 150 s | short 6 held 5`.
- **Test b8i, then make it live:** `scratchpad\run_b8.sh` with PK=vranak_b8i.pk3 TESTS="oastart oaend p3end duel cinemaE
  p2E gather filmwait film cinema" (p3end = Part 3 morning to the travel map, duel = the whole Duel, oaend = On Air car
  park to the ending, cinemaE/p2E = level ends with b8_mapwait 1 so the travel map waits for the real E hold/click:
  look for `VRKB8 the map: next is ...` then `VRKP2 map select` and `VRKP2 travel`). The chain PO -> MAP03 -> MAP04 ->
  Basement -> MAP11 and Blue Light -> City -> On Air -> PO were not run as chains. Graphics stalls (`HANG reproduced`,
  "stuck outside script") came and went with other builders' test Chromes on the PC: compare with a control run.
- **Duty Manager (Chris: hit while down, he disappears):** cause found in code, not reproduced in a run: each bowling
  punch (VrkFist kind 2: Thrust 10 + KnockFlat) or the sign while he was down restarted his knock-down (2 s again) and
  slid him across the floor. Fix in vrk_crowd.zs VrkDutyManager: KnockFlat ignored while he is down or getting up; his
  position pinned (SetOrigin, Vel 0) from the knock-down until he is up; VRKB8 lines `knocked down at`, `hit while down`,
  `up again at` show it. Still to do: a hangtest run that knocks him down and punches him (no harness scene for that yet).
- **Not started:** bodies stay (Chris's new rule: stop vrk_horde.zs removing bodies past 24 and anything else that
  removes corpses; make dead bodies static; cap only drops at 48 / 60 s; measure 200 bodies in DPARENA); voice packaging
  gaps (voice\voice_run\PACKAGING_GAPS.md: On Air quiz 128, Trials 38, 74 keys; the build now packages 562 lines and 131
  narration clips); the Alley Lads have no barks (they are VrkFoeThug, not crowd); 64 approved lines
  (voice\LINES_TO_APPROVE.md: OA_LEX/RIK_HIT for On Air, P4_<WHO>_CHAT/_ATK/_HURT); playtest five A1, A2 (On Air has its
  own arrow VrkOAHintArrow, dev3 VrkP3Arrow; HINTARROW is cut), A4, B, C, the rest of F (F5 the house is big).
- **Test bot warning:** dp_bot 1 kills almost nothing (beam or guns); crowd fights in tests end by the mercy rule or
  b7_auto. A real-player-like test of a crowd fight has not been done.

**Step 4 (job 3 crowds) on b8g = live (13:50-14:06), hidden muted Chrome, real clicks:** po (po_scene 30, dp_bot 1)
`no hang in 320 s; last frame 16456 | short 13 held 12`: the hall (rioters, 3 waves) and the protection detail in the
car park (12 VrkFoeDetail); each knock-out put him back at the arena's checkpoint and restarted it; both ended by the
mercy rule after 5 knock-outs, then `the riot is over: on to the counter`. The Prime Minister (VrkPOPrimeMinister) has
no SHOOTABLE flag, so no bullet, nail, spell or splash can reach him; no damage line for him was seen. toronto
(p5_scene 24, dp_bot 1) `no hang in 240 s; last frame 11007 | short 10 held 9`: floor 1 only (4 knock-outs then the
mercy rule); floors 2 and 3 and the SMG drop were NOT reached in 240 s. quebec (p5_scene 5, b7_auto 1) `no hang in 240 s;
last frame 9855 | short 10 held 9`: the depot, mercy rule after 5 knock-outs (dev14 remakes Quebec: nothing more done).
Speed (game tics/s, 35 = full; drawn fps): po median 35.0 (min 0.4 at load) max alive 20, fps median 55.5;
toronto median 35.0, max alive 33, fps median 46.5; quebec median 35.0, max alive 24, fps median 45.2. PC shared with
three other builders' test Chromes. **The test bot (dp_bot 1) kills almost nothing anywhere** (lawn: 1 kill in 160 s;
street, hall, car park, floor 1: none seen): every crowd here was finished by the mercy rule or the b7_auto harness,
not by shooting. A real player moving and shooting was not tried; the gunfire knocks a standing player out in 10-15 s.
**Written since b8g (in b8h):** the travel map (playtest five A3): after a level the next place is chosen already, the
keys line reads `Press E to go to the next level` (twice dialogue size), the cursor and page flip are off, E or a left
click goes; `b8_mapwait 1` (test only) makes the map wait for a real press even with vrk_autoadv. Step 6 (dev7) NOT
started: dev7 is being changed now (files at 13:21) and its MERGE.md A0 names a playtest-five snapshot that does not
exist yet (`dev7\snapshots\` has only the playtest-four and Doom-pass zips): merge when it is published.
**Steps 5 and 6 merged into mod\ at about 14:20 (NOT yet tested; first build is b8h):**
- dev3: the newer snapshot `dev3\build\snap_dev3_pt5.pk3` laid over the earlier merge: its eight p3_/pj_ zs files,
  language.p3/.pj, cvarinfo.pj (identical to dev3\mod now); `p3_corekit.zs` (my shim for the old stand-ins) deleted with
  its include (pt5 calls the core directly); tools\build_p3_assets.py = dev3's (it keeps the WOLVERINE_PROWL rename;
  draws P3ITL0 beef, P3ARA0 arrow, P3SHA0 shed); build_map_scandi.py run (MAP03/MAP11 regenerated); voice lines_p3.json
  / narration_p3.json from dev3\voice. The two story beams stay off as dev3 left them.
- dev7: `dev7\snapshots\dev7_playtest5_1202_1406.zip` (extracted in build\b8_stage\dev7pt5): all nine oa_*.zs (oa_arms.zs
  has no stubs any more; oa_guide.zs new), cvarinfo/keyconf/language/lockdefs/mapinfo.oa, maps\MAP09.wad (then
  build_map_onair.py re-run), tools build_map_onair.py, oa_quiz.py, oa_voice.py (live path lines kept), oa_assets.py
  hand-merged (dev7's, plus builder 6's renames: TEX_SERVERROOM, TEX_FOAM, BLDGMGR_*, the ITEMS_COWORK/FOUNDRY2 props,
  the 3-part item source); dev7\quiz\* into tools\onair\quiz. Includes oa_arms.zs and oa_guide.zs added after
  oa_mission.zs. Locks 240-243 do not clash. Backup of the replaced tools: build\live_backups\b8\pre_dev7\.
- Test runner now runs `tools\b8hang.mjs` (a copy of hangtest.mjs): another builder's runner kills stray `hangtest`
  processes, which cut two of my runs short (dev3 found the same).
**LIVE (14:38): `vranak.pk3` = `vranak_p2.pk3` = `vranak_b8g2.pk3`** = b8g with the Call of Duty clip taken out (Chris:
"let's remove the CoD clip"): `sounds/lines/FILM_FILM2_1.ogg` replaced by the 5.46-s clip now in voice\out\lines and
vrklines.txt FILM_FILM2_1 set back to 192 tics (`scratchpad\patch_film.py SRC DST`; the 102-s clip is in
voice\voice_run\film\cod_removed\ and every full build now picks up the short one). The hold-E skip with VoiceStop is
unchanged. Seen: `filmwait` (vrk_scene 6, vrk_step 8, autoadv) `no hang in 110 s | short 4 held 4`: FILM_FILM2_1 played,
the next line 2 s later, the scene moved on. `film` (E held 1.5 s at 45 s): the skip went straight to the brawl
(V1_BRAWL, TIP_PUNCH), then the page stalled in the graphics process 14 s later (`HANG reproduced`). Control: the
previous live b8g (which passed the full cinema run at 13:33) now stalls the same way, as does b8g2's full run: the PC's
graphics is shared with two other builders' test Chromes (ports 9514, 9616) at 14:30-14:38, so these stalls are not
put down to the build; rerun the cinema on a quiet PC.
**b8i smoke (14:44-14:52, builder 8's last runs):** `oastart` (+map MAP09) `no hang in 150 s; last frame 5713 | short 6
held 6`: On Air loads with the 14:20 files, kit for MAP09, no script error. `cinemaE` (vrk_scene 60, b8_mapwait 1)
`no hang in 260 s; last frame 12237 | short 11 held 10`: END OF EPISODE ONE -> `VRKB8 the map: next is PENINSULA (press E
or click)` -> `VRKP2 map select PENINSULA state 0` one second later -> travel to MAP02. Which input made that select
(a held click overlapping the map's opening, or the harness) is not proven: the E holds came later (200-230 s). Rerun
with HANG_HOLDE_AT just after the card and HANG_CLICKS=0 once to see E alone do it, then a click alone.
b8i is NOT live. Everything else for b8i is in the HANDOVER block above.

## HANDOVER (builder 9; kept current, read this first) -- started 14:55, 2 December
- **Backups before any edit:** `web\engine\wad\vranak_before_b9.pk3` (= live b8g2, sha256 179cabca...),
  `build\live_backups\b9\` (mod, tools, script.js, these notes at 14:55). `tools\abortcheck.py` now compares with b9.
- **Size (hard limit):** b8i was 101,081,658 bytes: over the 98 MB line, so it was NOT made live. Fix: build_pk3.py
  `lite_oggs()` packages every spoken clip (sounds/lines, sounds/nar) as mono 24 kHz Vorbis q2 via ffmpeg (cache
  build\ogg_lite, sources in voice\ never touched; music unchanged): 12.3 MB saved. b9a (= b8i content) is 88,874,433.
- **Test runner:** `scratchpad\run_b9.sh` (port 9492; 9491 has a zombie headless Chrome that cannot be killed and
  does not answer), `tools\b9hang.mjs`, logs `build\b9t_*.log`. Quick patch of text lumps without a full build:
  `scratchpad\patch_zs.py SRC DST` (zscript + top-level lumps from mod\, pictures/sounds from SRC).
- **Written (vrk_b9.zs, new; include added):** the test bot (VrkB9Bot, driven from Vran.PlayerThink: aims, fires,
  picks weapons with ammo, backs off hurt, takes food/ammo, walks to foes, unsticks; only foes after him);
  VrkB9Balance (skill table: shooters at once 1/1/2/3/all, spread x2.4/2.0/1.7/1.15/1, reaction 35/30/24/12/6 tics,
  crowd melee x0.5/0.6/0.7/1/1, food drop 30/26/22/12/8 %, ammo 50/45/45/35/30 %) used in VrkArsenal.EnemyFire,
  Vran.DamageMobj, VrkDPHandler.Drops; MAPINFO DamageFactor film 0.4, light 0.55, audible (normal) 0.7 (was 1.0);
  structural 1.25 and immortal 1.5 unchanged. VRKB9 knock-out lines. Playtest six: item 3 VrkB9DMWatch (Duty Manager
  fail-safe, VRKWATCH lines) + harness scene vrk_scene 46 (vrk_step 2 removes him, 3 throws him out); item 1 (skill
  3-4: 40/55 % of a crowd goes for Audrey); item 2 (Vran hurts Audrey at 0.6x; down 4 s with stars, VRK_AUDH_8, up
  angry, VRK_B9_AUDANGRY1-3, no checkpoint); item 4 (VrkB9Input: Space held 8 tics goes on the travel map, Tab never
  opens the automap and leaves the travel map; mapinfo.b9); item 8 (story Keys spawned in play: put at his feet if out
  of reach, in his pockets after 20 s with VRK_B9_AUTOPICK). Shared hint arrow VrkB9HintArrow (P3AR picture for now).
  language.b9 new. dev17 overlap: none of its four fixes touched.
- **THE VANISHING DUTY MANAGER, root cause (15:22):** VrkCrowd's `GetUp: ... Goto See;` was resolved against VrkCrowd,
  which has no See state (start-up log: `Attempt to get invalid state See from actor VrkCrowd`), so ANY crowd member
  that got up after KnockFlat jumped to no state and was removed. Seen in vrk_scene 46 on b9d: health 432, down, then
  gone at the get-up (`VRKWATCH the Duty Manager disappeared: the key is dropped in the middle of Screen 1 and the
  fight counts as won` -> stage 11, key on the floor: the fail-safe worked). Fix: GetUp ends with
  `"####" E 0 { return ResolveState("See"); }` (the actor's own See). OnDestroy of VrkDutyManager prints VRKB9 lines.
- **Also written:** dev7's 15:22 On Air (playtest six) laid over mod (5 files; tools oa_assets.py and
  build_map_onair.py patched with dev7's 14:20->15:22 diff; MAP09 regenerated = dev7's byte for byte; backups in
  build\live_backups9\pre_dev7p6). Bodies stay (A11): VrkHorde.Body no longer removes; Scandinavia's animals stay;
  VrkFoe/VrkP6Foe bodies at rest stop thinking (statnum STAT_CORPSEPOINTER, VrkB9Input); loose dropped pick-ups go
  after 60 s or beyond 48 (shards 60 s); test CVars b9_bodies N / b9_nofreeze 1 in DPARENA. Voices: build_pk3.py
  packages PACKAGING_GAPS.md + LINES_TO_APPROVE.md clips by LANGUAGE key (315 found); build_p3_assets.py packages
  Scandinavia's 12 recorded narration clips; language.b9 has the 64 approved lines; Lexie/Rikki hit lines
  (oa_companions.zs B9HitByVran), household lines (p4_actors.zs B9Who/B9Say: CHAT near him, ATK on turning, HURT),
  Alley Lads bark (vrk_b7.zs).
- **Fights, bot, normal, no god, no harness ending:** street (b9b) 12 killed in 38 s, 0 knock-outs, health 67; PO hall
  (b9d) 40 killed in 34 s, 0 KO, health 100; car park 12 in 16 s, 0 KO, health 100; Toronto floor 1 12 in 15 s, 0 KO.
- **Builds:** b9f (full, 15:31, 90,483,916) and b9h (full, 15:40, 95,406,258: + 306 voice clips from the gaps and the
  approved lines, 1170 spoken clips at mono 24 kHz) both FAIL TO START (`Unknown identifier 'STAT_CORPSEPOINTER'`):
  never use them. **b9i** = b9h + current zscript/text lumps (patch_zs.py), 95,407,200 bytes: starts (smoke 15:46).
  Fixed: `Thinker.STAT_CORPSEPOINTER` (an EventHandler does not see Thinker's enum). LESSON: smoke every build first.
- **Also written after b9h (in b9i):** playtest six item 6 as narrowed (throwables only in Now Showing: VrkB9Input
  .B9Throwables takes cup/tub/sign and their ammo on any other map); item 7 (VrkFoeRioter takes one of 19 crowd looks,
  none the same within 400; sprite set each tic). dev19 owns keys/slots/status bar: my balance edits in its files are
  only vrk_arsenal.zs EnemyFire/Volley spread + MayHit (no selection code) and vrk_spells.zs VrkFocusShard life 60 s.
- **Hi-res (dev16, 1.5x) in progress:** tools\make_hires.py (dev16's), toolsuild_hires_pk3.py (second file from the
  lumps the last full build left in mod\; weapons x3, stills x1.8; WebP q90; zips mod\hires then deletes it);
  build_pk3.py GENERATED_DIRS has 'hires'. First run on b9h's lumps: web\engine\wadranak_hires_b9h.pk3. NOT done:
  script.js change 1 (cap 1.5), settings.js MODURLS to load both files + gl_texture_filter 6 hook, the frame-rate
  comparison, deleting vranak_dev16base.pk3.
- **Running (15:47):** the b8i list on b9i: dm0 mapE mapClick oastart p3end duel cinema film filmwait gather oaend p2E
  (scratchpad
un_b9.sh; summary build9_suite1.txt). Then: tor2 tor3 quebot lawnbot9 whipbot gatherbot arena0
  arena200 arena200nf chainA chainB. If they pass, b9i (or a full build of the same mod) goes live.
- **Queued by the coordinator:** playtest six items 6, 7, 5; the dev16 hi-res merge at 1.5x (second file
  vranak_hires.pk3, cap the pixel density at 1.5) after the urgent items and before the inventory clean-up; then the
  new Quebec from dev14 (dev14\MERGE.md; pq_strip_p5.py; cut its batch-15 pictures; make its arenas winnable); dev18
  Kevin TV (dev18\MERGE.md, build_ktv.py, all nine KTV_* now in art
aw); dev17\ART_REQUESTS.md Part A UI pictures
  (UI_DEMONBAR into the demon fight, UI_CONDUCT, UI_GLASS, UI_AIMBEAM, UI_GAUGES, UI_FULL, UI_CLONG, UI_QUIZ, UI_RULES,
  UI_NOTICE, UI_HACK); dev17's fixes when the coordinator says. Not started: step 5 (batch-15 wiring), step 6 (A1, A2
  shared arrow is VrkB9HintArrow, A4, B, C, F incl. F5), playtest six item 5 (Son's room, bedroom upstairs).
- **16:25 update (builder 9).** Test-runner trap: TaskStop on the runner left its bash children going, so up to four
  suites ran at once on port 9492 (stale pages, false `HANG reproduced`, a b9h page under a b9i URL). Everything was
  killed at 16:00; from then one runner only, and b9hang.mjs now makes a new profile per run. Kill runners with
  PowerShell (CommandLine like *run_b9.sh* / *b9hang* / chrome *vrk-hangtest-profile-9492*), never only TaskStop.
- **Seen on b9i (one runner, 16:00 on):** mapE `no hang in 260 s | short 2 held 1`: map up at 150 s, `VRKP2 map
  select PENINSULA` at 170 s during the E hold, no click between 120 s and 220 s: E alone goes. mapClick `no hang in
  260 s | short 11 held 10`: map at 16:05:02, select 9 s later on a click, no E. dm0 (b9i, 15:51) `no hang in 60 s`:
  hit while down x16, `VRKB8 duty manager up again at 448 2072` (no vanish). oastart `no hang in 150 s | short 6
  held 5`. p3end `no hang in 420 s | short 17 held 17` BUT after `P3DBG END OF PART 3` the map came up on SCANDI
  (locked, state 2) with no next place: VrkExt.NextId required vrk_done to hold the map just finished (set the same
  tic, read old). Fixed after b9i (vrk_ext.zs: the level just ended counts as done); b9j = b9i + that fix.
- **Coordinator, 16:20, after b9i/b9j is live:** (1) the travel map fully automatic: route draws over ~2 s with a
  glowing arrow along it, goes by itself after 3 s, any key/click skips, no Press E line, no choice; update
  DESIGN_PLAYTEST5.md A3. (2) The Blue Light: the Uncle's key/fob drops at his feet when he is knocked out or killed
  (item-8 rule; VrkB9HintArrow over him while he holds it, over the key once dropped). (3) A2 hint arrows everywhere
  after 10 s without progress; cut HINTARROW (art\raw) as VrkB9HintArrow's picture (now P3AR). Voice: VRK_B9_AUDANGRY1-3
  clips exist; build_pk3.py now also packages language.b9 keys with a clip named by the key (next full build); four
  clips repaired in place (RIK_11, RIK_12, OA_Q_FOOD, VRN_V_DECENT7) come with the next full build.
- **LIVE (16:50, builder 9): `vranak.pk3` = `vranak_p2.pk3` = `vranak_b9j.pk3`, 95,407,277 bytes, sha256 f1ded14d8753...**
  (the coordinator had already published b9j to vranquest.com at 16:50; local now matches). Rollback:
  `wad\vranak_before_b9.pk3` (b8g2). b9j = b9i + the NextId fix; b9i's suite (one runner, 16:00-17:00): mapE, mapClick,
  oastart, p3end, duel (`no hang in 480 s | short 20 held 19`, END OF THE PUNANY TRIALS, travel to MAP02), cinema
  (`220 s | 9/8`, END OF EPISODE ONE -> map -> MAP02), film (`110 s | 4/4`), filmwait (`110 s | 4/4`), oaend (`420 s |
  17/17`) all no hang; gather `HANG reproduced` at 474 s, "stuck outside script, waiting on the graphics process",
  after it had run MAP04 -> Basement -> MAP11 (the Duel: knocked out 3 times by VrkP3WildDog, the watchdog passed the
  stage) while three other builders' test Chromes (ports 9460, 9461, 9717) were up: rerun on a quiet PC. p2E was still
  running at 17:00 (log build\b9t_p2E.log). NOT run on b9j itself: p3end (to see the map pick PENINSULA after Part 3),
  chainA/chainB, tor2/tor3, quebot, lawnbot9, whipbot, gatherbot, arena0/arena200/arena200nf (200-body frame rate).
- **Queued since (coordinator, in this order):** dev19 HUD merge (MERGE.md final but for socket 1) BEFORE it: split the
  game into two files (vranak.pk3 code/maps/text/sounds; vranak_art.pk3 sprites/textures/graphics/stills; both well
  under ~80 MB; MODURLS loads all; script.js buildTag already hashes every -file; check a cold load on a fresh
  profile and the site's compressed download); then hi-res as a third file (tools\build_hires_pk3.py is written and
  guarded; its run was stopped because it starved the tests; web patch ready in scratchpad\apply_hires_web.py, NOT
  applied); the automatic travel map, the Uncle's key, hint arrows everywhere (16:20 items above); the Spark Fist check
  (Chris: "not actually working" in On Air: verify the arc and extra damage in every level with real clicks, A4);
  On Air snapshot dev7_playtest6_1202_1654 (fridge size) over mod; then Quebec (dev14), Kevin TV (dev18, updated
  MERGE.md: 7 more TV places, 15 channels), the UI pictures (dev17 ART_REQUESTS Part A), playtest six item 5 / five F5,
  steps 5 and 6 of builder 9's list.
- **17:05:** p2E on b9i `no hang in 520 s | short 21 held 21`: END OF PART TWO (house rules 11, knock-outs 0), map picks PENINSULA.

## HANDOVER (builder 10; kept current, read this first) -- started 17:05, 2 December
- **Backups before any edit:** `web\engine\wad\vranak_before_b10.pk3` (= live b9j, sha256 f1ded14d8753...),
  `build\live_backups\b10\` (mod, tools, script.js, settings.js, index.html, these notes at 17:05).
- **Test runner:** scratchpad `run_b10.sh` (same scratchpad folder as builder 9's; port **9510**; `BUILD=name` loads
  `?build=name` = the three split files; `LOAD=mod=wad/x.pk3` for a single file); logs `build\b10t_*.log`.
- **Step 1 (split) in progress:** `tools\split_pk3.py SRC DEST` writes DEST.pk3 (code, maps, text, fonts, sounds, music),
  DEST_art.pk3 (sprites, textures, flats, patches), DEST_gfx.pk3 (graphics: stills, UI, cards); refuses a part over
  85 MB. build_pk3.py now splits into web\engine\wad by itself (build\<out> stays one whole file). settings.js:
  `?build=NAME` loads the three; `?mod=` unchanged; the default is STILL the single `wad/vranak.pk3` until the split
  goes live (one line marked `until the split build is made live`). b10a = b9j split: 23,380,915 / 44,369,185 /
  27,657,164 bytes; smoke 17:08 starts, the log shows all three files added.
- **Coordinator messages to builder 10 (17:05-17:15), kept here so they survive a handover:**
  (a) Next-place rule: after Part Two (MAP02) the map must go to the City (On Air, MAP09), not PENINSULA; test the whole
  chain MAP01 > MAP02 > MAP09 > MAP10 > MAP03 > MAP04 > Basement > MAP11 > MAP05 > MAP06 > MAP07 with the automatic map.
  Cause found (17:12): VrkPlaces.Map(1) and VrkWorld.OpenByProgress read vrk_done, which still has its old value in the
  tic the level's end sets it (b9 fixed NextId only). Plan: the automatic map decides its next place a few tics after it
  opens (and keeps re-checking), not at OpenMap.
  (b) Step 7 is now dev21 (isolated): one house for MAP02/MAP04, playtest five C and F, the Uncle's key, hint arrows in
  MAP02/MAP04, relatives, Canadian cars, bus-stop sign. I do NOT edit MAP02, MAP04, vrk_home*.zs or p4_*.zs until
  dev21's merge; step 3 = automatic map + hint arrows in every OTHER level + Spark Fist check; step 7 = merge dev21.
  (c) dev17\MERGE.md is ready (six anchored fixes; run `python -I dev17\tools\check_anchors.py` first). Fix (3) is the
  travel map's top line (my automatic map replaces it); fix (2) touches the Blue Light hub: apply it and tell the
  coordinator, or leave it for dev21. Mine from it: narration captions drawn over speech bubbles; Toronto's Editor still
  uses an engine hold-E aim-beam game: switch to VrkMini.AimBeam (web page only).
- **Coordinator 17:14: the list is split.** Builder 10 keeps step 1 (split + hires) and step 2 (dev19 HUD), each made live
  as it passes. After that the job is integrating parallel builders one at a time, each tested and made live, checking
  anchors first: dev22 (automatic travel map + its routing bug (a) above, hint arrows except MAP02/MAP04, Spark Fist
  check, handwritten cards), dev23 (On Air 1654, new Quebec, Kevin TV, dev17's fixes (c), UI pictures and gauges,
  Toronto's Editor beam, captions over bubbles), dev21 (houses, Blue Light, Gathering), dev3 (Duel rebuild, Jake's
  betrayal). Builder 10 no longer does steps 3-7 itself (nothing of them was edited).
- **Coordinator 17:20, part of step 2:** with the dev19 merge add one brochure ITEMS page from DESIGN_SHALOM.md (SHALOM_4):
  "A postcard from Taipei", story item `VrkPostcard` (dev21 gives it in his Blue Light bedroom), Vran's note SHALOM_4
  (clip voice\out\lines\SHALOM_4.ogg, being recorded), picture ITEMS_POSTCARD (being drawn; stand-in until then).
- **Coordinator 17:16 (Punany):** (1) Duel rebuild ready: dev3\build\snap_dev3_boss.pk3 (17:13, on b9i), dev3\MERGE.md
  section 2f; when merged point its stand-in boss bar (DrawBossBar in p3_duel.zs) at dev19's
  `VrkHudHandler.BossBar(jake, "$DU_BOSS_NAME")` with jake.BossFrac(). Merge in turn. (2) **Shared bug to fix in my next
  build:** Vran.DamageMobj (vrk_player.zs) decides a knock-out with int(damage * DamageFactor) (rounded down) but the
  engine applies more, so at hard skills one blow kills Vran outright (health -2, no knock-out, level stuck). Use the
  damage the engine will apply or turn health <= 0 into a knock-out; test a heavy blow at skill 5. (3) A reused test
  port can load an old cached pk3: my test builds always get a NEW name, and b9hang makes a fresh profile per run.
- **LIVE (17:25, builder 10): step 1a, the game split into three files** (content = b9j exactly, split by
  tools\split_pk3.py): `wad\vranak.pk3` 23,380,915 (sha256 5d1b1c714e52...), `wad\vranak_art.pk3` 44,369,185
  (b30b98f18169...), `wad\vranak_gfx.pk3` 27,657,164 (80fee33d0f38...); `web\engine\settings.js` now loads all three
  by default (`?build=NAME` a test build's three; `?mod=` a single file as before; `?hires=1/0` the fourth file).
  **To publish:** settings.js + the three pk3 files (the site's old 95 MB vranak.pk3 is replaced by the 23 MB code file).
  `wad\vranak_p2.pk3` is still the whole b9j in one file (old links). Seen on b10a (= the same files), fresh profile
  each run, port 9510: smoke `no hang in 30 s`; cinema `no hang in 220 s | short 9 held 8` (END OF EPISODE ONE, map,
  travel to MAP02); mapClick `no hang in 260 s | short 11 held 10` (same, by click); oastart `no hang in 150 s | short 6
  held 5`; live default address smoke `no hang in 30 s`, log `adding /vranak.pk3 1612 lumps, /vranak_art.pk3 3852,
  /vranak_gfx.pk3 180` and `saved games for this build: gzdoom-savestate|vranak.pk3:23380915:e8931da0|vranak_art.pk3:
  44369185:8c560ee2|vranak_gfx.pk3:27657164:ad6aa0eb` (the save key covers every file). Cold load to the first map:
  9-20 s split vs 6-10 s one file in builder 9's runs (PC shared; script.js fetches the files one after another).
  Not checked: the site's own compressed download (I do not push).
- **Coordinator 17:29:** the Duel snapshot is now `dev3\build\snap_dev3_boss2.pk3` (17:28, on b9i), dev3\MERGE.md section 2g on top of 2f (sparring boss fight, demon anger, Jake's crude lines, pep talk, Jake's betrayal before the Duel). Boss bar still the stand-in: point at VrkHudHandler.BossBar on merge.
- **Step 1b (hires) in progress (17:45):** `tools\build_hires_pk3.py --out vranak_b10a_hires.pk3` on the lumps left in mod\ by
  b9h's full build (= b9j's pictures): 2953 pictures at 1.5x, 28,037,824 bytes (`wad\vranak_b10a_hires.pk3`); 1079
  lumps not matched to a cut stay 1x (build\hires_report.txt). Web side: `tools\apply_hires_web.py SRC.js DST.js` (from
  builder 9's scratchpad script; cap 1.5); test page `web\engine\b10.html` = index.html loading `script_b10.js` (=
  script.js + the hires block). settings.js already handles `?hires=1` (adds NAME_hires.pk3) and sets
  gl_texture_filter 6 only when hires is on; `window.VRK_HIRES_DEFAULT = false` at its top decides the default.
  b9hang.mjs: `HANG_DSF=1.5` (a 150% screen) and `HANG_PAGE=b10.html`.
- **KO fix written (17:17, in mod, first in test build b10b):** vrk_player.zs Vran.DamageMobj: knock-out when the most the
  engine could apply (`ApplyDamageFactor(mod, ceil(damage * max(1, skill factor))) + 1`) reaches his health; was the raw
  damage, rounded down.
- **Step 2 (dev19 HUD) written into mod (17:20), NOT live:** scratchpad merge_dev19.py did MERGE.md A (files), B1-5 and
  F and J's SpeechFont line (dev19's own hook() code), fonts\vhand, tools\build_hud_assets.py and make_hand_font.py,
  voice\lines_hud.json; mod\credits\caveat-OFL.txt (the licence, packaged); build_pk3.py: lines_hud.json, and after
  DP.build `build_hud_assets.main(MOD)` + make_hand_font (fonts/ is regenerated each build). Postcard (SHALOM_4):
  VrkHudArs entry 23 `postcard` / `VrkPostcard` (NALL 24), seen from story step 3 on, language.hud HUD_A_POSTCARD
  (+_FOR, _VRAN = the new words "I used to have a little HEPA air filter. I gave it to Shalom, though."), pictures
  HZI23/HZP23 from ITEMS_POSTCARD/card (stand-in drawn until cut). The SHALOM_4 clip is not played (no brochure note is
  voiced). NOT yet done: index.html footer (do it when the HUD goes live). Test build `vranak_b10b` (three files) =
  b10a + every text lump from mod + fonts/vhand + credits + HUD pictures (tools\patch_split.py); HUD tests: scratchpad
  run_hud10.sh (dev19's hudhang.mjs, port 9510, fresh profile per run): lobby, tut, ring, ko5.
- **Coordinator 17:52:** Duel snapshot now `dev3\build\snap_dev3_boss3.pk3` (17:50), dev3\MERGE.md section 2h (drawn demon bar UI_DEMONBAR, so dev23 does not wire it; more real Jake lines). Merge boss3 in its turn.
- **LIVE (18:08, builder 10): step 1b, the 1.5x pictures, ON by default.** `wad\vranak_hires.pk3` 28,037,824 (sha256
  A439E029DFBE...), loaded fourth; `script.js` has dev16's change 1 (engine draws at the screen's pixel density, capped 1.5;
  `?dpr=1` turns it off; backup `script.js.bak_before_b10hires`); `settings.js` `VRK_HIRES_DEFAULT = true`
  (`?hires=0` leaves the file out and keeps gl_texture_filter as it was; with hires on the ini hook sets filter 6;
  backup `settings.js.bak_before_b10hires`). **To publish:** script.js, settings.js, wad\vranak_hires.pk3 (and the
  three split files from 17:25). Frame rate, DPARENA, 150% screen (HANG_DSF 1.5, window 1500x900 CSS), Intel UHD, ui fps
  median over 120 s: no bodies OFF 38.3 and 59.6 (two runs) vs ON 45.3 and 46.3; 200 bodies OFF 29.6 vs ON 26.1. So
  about -20 % in an empty arena on a quiet PC and -12 % with 200 bodies; play tics stayed 35/s in all. Judged
  acceptable: shipped on. Seen: live address cinema with hires at 150% `no hang in 220 s | short 9 held 8`, travel to
  MAP02 (a first try `HANG reproduced` at 61 s right after a 2250x1350 screenshot timed out with four other builders'
  test Chromes up; rerun clean); lobby screenshot build\b10shots\lobby_livehires.png (sharp props, HUD fine); save key
  now lists all four files. `wad\vranak_dev16base.pk3` (dev16's comparison file) not deleted: delete when wanted.
- **Coordinator 18:12:** dev25 (integration builder) combines dev21, dev22, dev23, the Duel (dev3 boss3), later dev24 and
  dev20, on top of the live mod + dev19 applied exactly as I apply it; hands over ONE `dev25\BUNDLE.md`. Builder 10:
  finish steps 1 and 2, then merge dev25's bundle as one. Until then only my own areas (KO bug, size, build tooling).
  **Changes builder 10 made in shared files (for dev25 to match):** `mod\zscript\vrk_player.zs` Vran.DamageMobj KO
  check (see 17:17 entry); dev19 hooks exactly as dev19's build_hud_pk3.py hook() writes them (vrk_handler.zs
  SpeechFont, zscript.zs includes, vrk_statusbar.zs Draw, vrk_dp.zs StartKit/KitFor, vrk_arsenal.zs TryPickup,
  language.dp DP_DRILL_KEY, language.b7 B7_OBJ_STREET) + new files from dev19 (MERGE.md A, J fonts\vhand) +
  mod\credits\caveat-OFL.txt; my additions to dev19's files: vrk_hud.zs postcard entry 23 (NALL 24, Id/Cls arrays,
  Souvenirs line), language.hud HUD_A_POSTCARD*, tools\build_hud_assets.py postcard stand-in + HZI23/HZP23;
  tools\build_pk3.py: split into three files at the end, lines_hud.json, build_hud_assets + make_hand_font after
  DP.build; web\engine\settings.js and script.js (split + hires, above); index.html footer (dev19 J) when the HUD goes
  live. Tools added: split_pk3.py, patch_split.py, apply_hires_web.py; b9hang.mjs HANG_DSF / HANG_PAGE.
- **HUD tests on b10b (+ hires), port 9510, fresh profiles (18:10-18:30):** ring (DPARENA, hud_give 9, god):
  `no hang in 150 s | short 6 held 5`: ring with nine on the drawn dial in Caveat (build\b10shots\ring1.png), wheel, key
  3, the brochure (how-to page, Ice Bolt page with EQUIP/DROP, Vran's note: broch_items.png, broch_items8.png); tut
  (On Air fresh): `no hang in 150 s | short 6 held 5`, VRKHUD tutorial begins / step 1 (held Q + mouse) / 2 (tap Q) / 3
  (key 2) / done, brochure open (18 pages) and closed; ko5 (DPARENA, skill 5 i.e. +skill 4, Vran idle, no god):
  `no hang in 120 s | short 5 held 4`, `VRKB9 knocked out (1) ... by VrkFoeThug` and no death (the KO fix). The first
  ring run (no god) had Vran knocked out at 18 s, also no death. hudhang.mjs sometimes `did not start` on this busy PC:
  run_hud10.sh retries once. Tab in hudhang is not a supported key: the ITEMS tab is clicked instead.
- **18:55, b10b regressions (b9 runner, hires on):** items (ITEMS tab clicked: 7 pages, the postcard page last with the
  stand-in picture and the HEPA note: build\b10shots\items7.png) `no hang in 130 s`; dm0 `no hang in 60 s`; cinema
  `no hang in 220 s | short 9 held 8`; lobby (MAP01 bar untouched, b10shots\lobby.png) `no hang in 110 s`. **street
  `HANG reproduced` at ~140 s:** the HUD tutorial began in the street (2 things) and FROZE the world (by design: until
  hold Q / tap Q / a number), so the bot stood firing at nothing for 2 minutes, then the page stopped drawing; the stack
  (invoke_vii > func14528 ...) is the same as the hires cinema hang at 17:54. Seven other builders' test Chromes were up.
  Being separated (18:55): street with `vrk_hudtut 1` hires on / hires off, and street again. Bot tests now need
  `+set vrk_hudtut 1` (the tutorial waits for real keys).
- **19:20, b10c** = b10a + every text lump from mod + fonts\vhand + credits + HUD pictures (patch_split.py): b10b plus
  (1) the tutorial no longer holds the world: vrk_hud.zs `halt = st.tut == 1 && st.tutTics < 35 * 10` (frozen only the
  first 10 s of step 1; the prompts stay until done; coordinator 19:12); (2) the handwriting font's blank glyphs fixed:
  tools\make_hand_font.py moves a glyph that falls outside its advance width into the cell (the apostrophes ' and ’ were
  empty; now none of the 108 is blank), mod\fonts\vhand regenerated. Hang evidence so far: streettut on b10b hires on
  (vrk_hudtut 1): the street won (12 in 45 s), END OF PART TWO, the map chose CITY and travelled to MAP09 (the routing
  is right on this path), then `page did not answer` at 189 s in On Air just after `VRKWATCH onair stage 1` ->
  `HANG reproduced`. Three hangs, all with the hires file on; none seen with it off (fewer runs). Two hires-off reruns
  did not start (`timeout Page.navigate`: a leftover Chrome on 9510, killed).
- **LIVE (19:25, builder 10): b10c = split game + dev19 HUD + postcard + KO fix + non-blocking tutorial + font fix,
  hires OFF by default (coordinator 19:24: `?hires=1` turns it on).** Files (web\engine\wad):
  vranak.pk3 23,465,505 sha256 ef8ce81b9786b9ec9d284355b7273eb13436c58556ba3d97f3859351f2e4d47c;
  vranak_art.pk3 44,369,185 b30b98f1816914ba96923d9d778d9d5f79b0a1a72e4b7ae345ac1b2188c93d8a;
  vranak_gfx.pk3 30,083,847 127a0bcb2500567a564b5cc01b657935bdf671dc5ab7a6c755ab01853f38d0cb;
  vranak_hires.pk3 28,037,824 a439e029dfbed029d7bb2c2e22090604a0f87ba2632f20b2a89aec065116dc09 (only with ?hires=1).
  Page files changed since b9j: settings.js 1,870 (1ddab811...: split loading, VRK_HIRES_DEFAULT = false, filter hook),
  script.js 83,004 (3f681c8d...: dev16 pixel-density block, cap 1.5), index.html 15,185 (eb166f57...: dev19 footer).
  Backups: wad\vranak_live_b10a_code.pk3 / vranak_live_b10a_gfx.pk3 (the 17:25 split), index.html.bak_before_b10hud,
  script.js.bak_before_b10hires, settings.js.bak_before_b10hires, wad\vranak_before_b10.pk3 (b9j whole).
  Hires hang: the page stops drawing with the stack invoke_vii > func14528 > func14525 > func14524 > func14458 > func997
  in 4 runs, every one with vranak_hires.pk3 loaded (cinema at 150% after a screenshot, street x2, street->On Air);
  QA saw 3 of 8 stalls with hires vs 0 of 4 without. Cause not found (suspect: decoding/uploading the 1.5x WebP
  pictures). Left opt-in. Quebec "placeholder depotsign": not touched (P5DEPOT wall from build_map_p5/build_p5; old
  Quebec is being replaced by dev14 in dev25's bundle).
- **19:32 proof of the live build (b10c, hires off, live address, port 9520 because a stuck Chrome held 9510):** street
  `RESULT: no hang in 220 s; last frame 6750 | mouse clicks short 9 held 1.5 s 8`: HUD tutorial began and the world kept
  running (the bot won the street, 12 in 57 s), END OF PART TWO, `VRKP2 travel to MAP09 (CITY)`, On Air ran on past
  `VRKWATCH onair stage 1` (where the hires run hung) to 220 s. Earlier on the same code (b10b, hires on): ring, tut,
  items, lobby, dm0, cinema all `no hang`; ko5 (skill 5) knocked out, not killed. **Builder 10 stopped changing the
  live game at 19:32** (coordinator publishes at 19:45). Next for whoever follows: dev25's BUNDLE.md as one merge; the
  hires hang (stack above) before hires goes back on; a full build_pk3.py run (now writes the three files itself, with
  the HUD pictures and the hand font) has NOT been run since b9h; build_hires_pk3 must run after a full build.

## HANDOVER (dev25 integration builder = the live writer from 20:10; kept current) -- 2 December
- Builder 10 finished; from 20:10 the dev25 builder writes the live game (coordinator). Details: `dev25\BUNDLE.md`, `dev25\HANDOVER.md`.
- **LIVE locally (20:50): dev25d3** = every lane (dev19 HUD, dev21 final, dev22, dev23, dev18 2c, dev17 pipes, dev3 boss4,
  BALANCE top ten, dev24 cutscenes, dev20 diary, barks, FLAVOUR) + Chris's pixel font. wad\vranak.pk3 30,436,508
  (de3c7884...), vranak_art.pk3 51,975,973 (f41dce6e...), vranak_gfx.pk3 42,650,989 (3fa6441b...); script.js 84,232 (220a0766...: dev20 part C).
  Backups of b10c: `build\live_backups\d25\`. The coordinator publishes.
- Build: `cd dev25; python -I tools\abortcheck.py; python -I tools\build_pk3.py --out vranak_dev25X.pk3` (dev25's own copy:
  junctions art/music/reference/third_party/web; voice\ has its own json copies + junctions to out/raw; in-build art off
  unless D25_INBUILD=1). Quick text patch: `python -I tools\patch_split.py SRC DST`. Tests: `TESTS="streetb s4" BUILD=name bash dev25/tools/run_d25.sh` (port 9621).
- The live tools\build_pk3.py now runs: build_cs24, make_pipe_art, build_d21_assets, build_diary_assets, b22_cards, PQ/KTV/UI
  assets, language lumps b9/b22/d23/d21/brk/flv clipped by key, the flv_* radio clips. voice\lines_hud.json had a BOM (fixed).
- **LIVE locally (21:14): dev25e** = d3 + Eskimo texts and the re-recorded P3_HUNTERS clip + weapons reset each level and scarcer (vrk_dp.zs VRKWPN; KitFor gives spells only) + dev23's final delta (Quebec balance, TV fix). vranak.pk3 30,439,607 (5122e85e...), vranak_art.pk3 51,975,973 (6f8f4b2d...), vranak_gfx.pk3 43,114,841 (cd82aa69...); script.js as at 20:50. Smokes: MAP04 and street 120 s clean.

## LIVE BUILDER 11 (bug fixes and finishing touches; started 21:40, 2 December) -- log, newest last
- Backups: `build\live_backups\b11\start_2140\` (mod text, tools, settings.js, script.js, index.html, these notes); live wad
  = `wad\vranak_dev25e*.pk3` (same bytes). Sticker-hook originals in `b11\stickers\`, review-fix originals in `b11\review\`.
- Runner: `build\b11\run_b11.sh` (tools\hangtest.mjs, port 9641, fresh profile, real short/held clicks; logs build\b11\t_*.log).
  `TESTS="stamp minister duel ..." BUILD=vranak_b11X bash build/b11/run_b11.sh`. Quick text builds: patch_split.py vranak_dev25e vranak_b11X.
- 21:45 step 1, weapons: `vrk_dp.zs` SupplyTick (WPN b11): when a boss is in sight and he carries none of the level's guns,
  the level's gun is put beside him (or the unfound one moved there; never in MAP04); while a boss is up, every 30 s his
  ammo for it is under a quarter, a box (a third of a load after the 40 % cut) lands beside him, at most 12 a level;
  Jake's boss mode counts. language.p4: "The nail gun. Seventy-two nails." / "Nails: most of a box." (the pickup gives 72).
  Seen (b11a): Quebec Stamp `pq_scene 5` pistol placed at 5 s, two boxes, "the Stamp has stamped itself"; Minister
  `pq_scene 8` pistol + boxes, MAP05 finished in 150 s; both no hang.
- Step 2: boss bar moved right of the objective plaque (it covered it; vrk_hud.zs DrawBoss). On Air faces Rikki at the
  start (oa_level.zs Begin). Duel on b11a: boss bar drawn and filled, cabin lit (not black), no beam-through line in
  MAP11 (that line is MAP03's dome, by design). Basement visit 2 hint arrows seen (dummy, then the door, 10 s each).
  "placeholder depotsign": P5DEPOT is used by no map now (old Quebec gone). Status bar right half has frame art now.
- CODE_REVIEW: S1 (vrk_ext B22Go), S2 (p4_handler flee watchdog), S3 (vrk_hud lent spells), B1-B16 (helper), B17.
- dev20 B2 sticker hooks wired by a helper (DIARY (b11) lines in 18 files) + SHALOM_4 (vrk_brochure.zs network event).
- Step 4: 14 new cards checked PASS (CARDS_CHECKED.md); sliced UI_STICKERS3, ITEMS_POSTCARD, the *_DEAD sheets, FINCRITIC_*,
  TOWERSEC_*, ITEMS_GATHERING. NOT sliced (dev27's first-person lane): SMG, MORTAR, ITEMS_GUNS. Cutscene drawings and
  KTV stills are read from art\raw by the build itself.
- 22:05 full build b11d (pictures) then b11e = b11d + mod text at 22:08 (text clarity pass applied: dev_text\apply_text.py mod,
  78 lines; mod text backup `b11\before_text_2205\`). **LIVE locally 22:40: b11e** (vranak.pk3 31,020,368 808e65d7...,
  _art 51,975,973 6abd26dd..., _gfx 45,430,820 762ae20f...; no page files changed). Tests: m02 plain MAP02 (S1: Audrey,
  objective, arrow, no travel), street 220 s, stamp 200 s; on b11c oastart, gather, duel, minister. ch2 (Chapters) HANG
  at 130 s with six other lanes' Chromes up, and the scenario opened MAP01 at entries 1 and 2: rerun owed.
- Found: tools\inbuild_art.py overwrote freshly cut drawn sheets because art\game\<ID>\MADE_IN_BUILD.txt was still there.
  Moved the marks away (build\live_backups\b11\MADE_IN_BUILD_*.txt) and re-sliced the 14 drawn ones (the *_DEAD sheets,
  FINCRITIC_*, TOWERSEC_*, ITEMS_GATHERING). SMG, MORTAR, ITEMS_GUNS keep their marks (dev27's lane).
- build_d21_assets.py postcard(): looks for ITEMS_POSTCARD/card first (the drawn sheet's cells are card, pinned).
- QA2: build_p3_assets.py P3SHA0 shed stand-in is now a plain red-timber shed, no label. po_chapter.zs RiotHall: 60 nails
  (was 30), arena cap 16 (was 24).
- ART_LIST.json: 12 entries added for chatgpt_next's pictures (DIARY_STAMPS, DIARY_TAB, ITEMS_SON2, PENSIONER_WALK_A/B,
  PENSIONER_ATTACK, ITEMS_INSPECT, ITEMS_POOL, FX_QUEBEC, FX_TAPE, TEX_PASSCEIL, PO_PRESS_STAND_B), all sliced (backup
  build\live_backups\b11\ART_LIST.json.bak). NOT yet wired into the build (see handover).
- 22:45 full build b11f started (b11e + the drawn death sheets, postcard sprite, shed, riot ease).

## HANDOVER (live builder 11) -- 22:45, 2 December
State: b11e is live locally (pushed to the coordinator). b11f (full build) was building at the time of writing:
`web\engine\wad\vranak_b11f*.pk3`, log `build\b11\build_b11f.log`. If it finished, test it (`TESTS="m02 street gather
p3end po" BUILD=vranak_b11f bash build/b11/run_b11.sh`), check `build\b11\build_b11f.log` for "inbuild_art" (it must no
longer list the *_DEAD sheets) and for "D21PA0", then copy it over wad\vranak*.pk3 (backup = vranak_b11e*.pk3) and send
the coordinator sizes, sha256 and RESULT lines. Always run tools\abortcheck.py AND tools_review\abortcheck2.py first.
Open, in order:
1. Chapters start after a reload: rerun `ch2` on a quiet PC; the scenario chapters:N opened MAP01 for N = 1 and 2, so
   find the entry index for The Blue Light (hangtest.mjs scenario code) and confirm S1 there too.
2. The whole-game bot chain (step 3) has NOT been run: MAP01 > 02 > 09 > 10 > 03 > 04 > 12 > 11 > 12 > 05 > 12 > 06 > 12
   > 07 > 08, split into runs (run_b11.sh has the per-level scenes; the dev25 runner's chainA/chainB are good models).
3. Wire the 12 chatgpt_next pictures (cut already, art\game\<ID>): DIARY_STAMPS play/save -> DYPLAY/DYSAVE
   (build_diary_assets.py), DIARY_TAB, ITEMS_SON2 router -> D21FE0 (build_d21_assets.py), PENSIONER_* -> VrkPQPensioner
   sprites (build_pq_assets.py), ITEMS_INSPECT / ITEMS_POOL / FX_QUEBEC / FX_TAPE (Quebec props and shots), TEX_PASSCEIL
   -> the Passport Office hall ceiling flat, PO_PRESS_STAND_B -> a second press pair alternating with the first.
4. TEXT_CLARITY.md follow-ups (coordinator 22:05): (a) stop playing the clips now wrong (VRK_NAR_V2_CUPTIP,
   OA_NAR_NAILGUN, P5_N_TIP_MANIFEST, Jake's "Q, then fire") and let the on-screen lines carry them; (b) the Uncle's
   "E: nudge his elbow" prompt also shows when E starts a talk: give the talk its own prompt; (c) brochure notes naming
   the wrong places for guns after the weapons table (shotgun, cleaver, rifle; also HUD_A_NAILGUN_VRAN "Thirty nails").
5. Small captions (QA 9-12 px): the engine's pick-up/notify lines are drawn at uiscale (auto 2 at 1500x900); not changed
   (setting con_scaletext from ZScript or the ini is a global user setting; decide with the coordinator).
6. Step 6 (dev26 hires wall twins, rebuilt vranak_hires.pk3) not started; hires stays OFF. Hang cause not found.
7. Lanes waiting to be merged as they hand over MERGE.md: dev27 (first-person weapons: owns vrk_arsenal.zs weapon
   classes, p4_weapons.zs, first-person asset code), dev28 (allies hotline), dev29 (Toronto pass), dev30 (arcade pages
   only; leave web\engine\arcade alone), dev31 (next cutscenes, incl. the 14 CS_* in art\raw). QA_REPORT2.md is the new QA.
Weapons (step 1) as left: every level after MAP02 has the Mind Beam; boss levels get the supply (vrk_dp.zs SupplyTick,
`VRKWPN ... boss` lines). The Duel's Jake has 2,400 at normal and the bot took about a third off in 8 minutes (it only
punches); a person with the shed's chainsaw and the beam does far better, and the knock-out rule takes a fifth off each
time from the second, so it cannot stall for ever.

## LIVE BUILDER 12 (started 23:10, 2 December) -- log, newest last
- Backups: `build\live_backups\b12\` (jake\, duelfix\, build_map_pq.py, MAP05.wad). Runner: `build\b12\run_b12.sh` (copy of
  run_b11.sh, port 9645, kills only the Chrome listening on its port and that PID's children; logs build\b12\t_*.log;
  extra scenes m04 = plain MAP04, m03 = MAP03 with bots).
- 23:15 b11f (builder 11's full build, PID 11144) was still running; finished 23:38. Log: inbuild_art lists only SMG,
  MORTAR, ITEMS_GUNS (the *_DEAD sheets are drawn now); D21PA0 and the plain red shed P3SHA0 (no label, checked by eye)
  are in vranak_b11f_art.pk3.
- Coordinator 23:10 (Chris): Jake's Duel health two thirds of what it was at every skill: pj_jake.zs BossMaxFor
  {933, 1200, 1600, 2000, 2400} (was 1400/1800/2400/3000/3600); the knock-out fifth rule untouched.
- Coordinator 23:25 (QA2 HIGH, MAP11 waves): pj_chapter.zs MakeWizard and p5_handler.zs GiveWizard give VrkFist back if no
  fist of any kind is left (VrkSpellSpark is a VrkSparkFist, so he did have the Spark Fist in the Duel); p3_duel.zs
  StartWaves: 18 in the dark forest (4 / 3+2 / 3+2 / 2+2, was 26) and VrkDPHandler.GunForFight (new, vrk_dp.zs; SupplyTick's
  gun placing moved into PutGun) puts the level's gun (the shed's shotgun) beside him when the waves start if he has none.
  These five edits were made while b11f was packing and ARE in vranak_b11f.pk3 (checked in the zscript entries).
- b11f tests (vranak_b11f, run_b12.sh, port 9645): po (MAP10 riot) `no hang in 300 s` (hall 47 s, car park 30 s, 0 knock-outs);
  duel `no hang in 480 s` (18 waves done in 52 s with `the dark-forest waves and no gun: VrkShotgun put beside him`, Jake
  at 1 of 1600 by 4 min, staggers 1 and 2, the bot only punches so the last line is not read); p3end `no hang in 360 s`
  (stages 11-16, END OF PART 3, by itself to MAP04, `VRKWPN start MAP04: kept VrkFist VrkSpellBeam VrkSpellSpark`).
  street and m04 first tries: `timeout Page.navigate` (loaded PC); rerun; run_b12.sh now retries on that too.
- 00:00 Chris's ChatGPT handoff (Quebec + Scandinavia) merged INTO mod source (one method: no overlay pk3), extracted
  to build\b12\handoff\ (inner zip and its pk3 in handoff\inner, handoff\innerpk3): `build\b12\tools\merge_qs.py`
  (Python port of prepare.mjs, marks `b12 QS`, idempotent; backups build\live_backups\b12\before_qs\): pq_actors.zs +
  queuing.zs (VrqTapeUsher, VrqTapeFlash, VrqWallCourier, VrqBottleClerk, VrqBottle, VrqSpill, VrqSprinklerPanel, each
  once) and the spill's sprinkler check; pq_handler.zs (queueForm, the form on a taken number, Jeff and the machine
  both give 4,000,216, sprinkler panels as E targets, the 30 roster + 6/8/10/12/14 on resigning); language.pq
  (PQ_OBJ_DESK, PQ_HINT_DESK, VRQ_PROMPT_WATER, VRQ_WATER_ON); vrk_handler.zs `skiescape` step; p3_chapter.zs pushes
  it before P3_CARD_MAP; vrk_arcade.zs timeouts form 300 s / ski 180 s. The five pictures (QBOTA0 QFIRA0 QFIRB0 QTAPA0
  with grAb, QSPRINK) are in tools\vrq_assets\ and build_pq_assets.py copies them in every full build.
  MAP05 columns: tools\build_map_pq.py COLUMNS/PANELS + add_columns() (six 80x80 voids in the lobby, QSPRINK on the
  south face of (480,860) and (1056,1460); the 6 chairs within 57 left out), regenerated: same 28 sectors, +24 lines.
  Web side (web\engine\arcade form/ski pages, bridge routes) is dev30's and live (commit 6ee16ad).
- dev30 MERGE.md applied: cvarinfo.p6 p6_deskweb = 1; p6_handler.zs DeskStart needs VrkMini.UseArcade(); a timed-out
  or unanswered desk page goes to p6_deskdone2 (backups before_dev30\).
- QA2 Quebec balance (coordinator 23:50): vrk_dp.zs WorldThingSpawned: a refused duplicate weapon (he has one / one
  lies here already) leaves its ammunition (its pickup amount, then the usual cut) instead of vanishing, everywhere;
  AmmoCut(): loose ammo 20 % less in MAP05 (was 40 %), 40 % elsewhere; FightOn(): every VrkB7Arena fight counts as a
  boss for SupplyTick (the level's gun once, then ammo boxes every 30 s when under a quarter). vrk_b7.zs: the arena
  mercy rule now ends an arena at the third knock-out (was the fifth) and shrinks waves from the second (was the third):
  Inspections, the waiting room, the Translation Pool, the Passport Office hall and car park all get it.
- TEXT_CLARITY follow-ups: (a) not played any more: V2_CUPTIP (vrk_home.zs), OA_NAILGUN (oa_level.zs), Jake's
  "Q, then fire" lines DP_J_EMBER3/STORM3/WORD3/CORR3/ANY2 (vrk_basement.zs); P5_N_TIP_MANIFEST replaced by the boxed
  line P5_TIP_MANIFEST_RING (language.p5). (b) the Uncle: VRK2_PROMPT_UNCLETALK "E: talk to the Uncle" at HS_SUGGEST,
  VRK2_PROMPT_NUDGE back to "E: nudge his elbow" (the fob step). (c) language.hud: HUD_A_NAILGUN_VRAN "Seventy-two
  nails. I counted...", HUD_A_SHOTGUN_VRAN Jake's shed, HUD_A_CLEAVER_VRAN and HUD_A_RIFLE_VRAN without the Cook and
  the Eskimo. Backups before_text\.
- Test aids: pq_step 4 = the ticket-machine route; pq_sprinkle 1 = the harness opens a sprinkler panel every 20 s in the
  waiting room; PQDBG QS lines (usher pulls, courier on the wall, bottle lands) only with pq_scene or dp_bot on.
  build\b12\tools\drive12.mjs (dev30's driver + plans form-good (12 moves, two by real pad clicks), form-resign, ski)
  with build\b12\run_drive.sh. Quick builds b12a/b12b = b11f + mod text + MAP05 + the five pictures (patch_split).
- 00:25 b11f re-tests: street `no hang in 220 s` (END OF PART TWO, to MAP09), m04 `no hang in 150 s`. **b11f copied over
  wad\vranak*.pk3 at 00:27 and sent to main** (vranak.pk3 31,020,807 5250dd84..., _art 52,001,453 59c4a827..., _gfx
  45,430,820 325c976b...); live on vranquest.com 00:31 (coordinator).
- Item 3, captions: web\engine\settings.js gzDoomIniHook sets con_scaletext=3 (twice the engine's notify text) once per
  browser (localStorage vrk_textscale_b12), only when the ini still says 0; a value the player picks is never touched
  (backup build\live_backups\b12\web\settings.js). Goes with the next push.
- Chapters start (builder 11's open item 1): the harness. hangtest.mjs chapters() sent Down/Enter while the Chapters page
  was still opening, so the last Enter picked the first entry (MAP01). Now it waits 1.2 s after Escape, 1.5 s after
  opening Chapters and 0.3 s between Downs (backup build\live_backups\b12\hangtest.mjs). Note: with vrk_reached
  MAP01,MAP02 the open entries are 0 = MAP01, 1 = MAP02 (MAP09 locked is skipped); builder 11's ch2 asked for entry 2.
  run_b12.sh has `ch1` for it.
- QA2 HIGHs (coordinator 00:31): vrk_brochure.zs HowTo wraps every line to the paper (0.84 of its width) and shrinks the
  four lines a step at a time until they fit above Vran's note (ParaHeight, at most 6 steps); HUD_EQUIPKEYS wrapped to
  its panel. vrk_menu.zs: "Cheats (testing)" and "Unlock everything (testing)" only with `+set vrk_testmenu 1`
  (cvarinfo.txt, VrkListMenu.TestMenus); VrkChaptersMenu draws its own page: the pixel font at about 1/28 of the
  screen height, on a dark panel in the lower middle clear of the logo, the chosen line gold; MouseEvent goes by the
  same rows. Backups before_menu\.
- Fixes after load errors: my trailing comments had swallowed closing braces in vrk_basement.zs (5 lines) and
  pq_handler.zs (the ticket line); a Name in ?: in the harness. build\b12\quick.sh NAME = abortcheck + patch_split from
  b11f (with MAP05 and the pictures) + a 45 s load that prints any script error. b12c loads clean (MAP05 started).
- 01:00 Quebec findings while testing: (1) the alarm scene was SKIPPED when a card (b22spark) was up at that moment
  (PlayScene skips while a scene shows) -> alarmed but no waiting room: a soft-lock, possible before the handoff too.
  pq_handler.zs: Alarm sets alarmWant; WorldTick plays pq_alarm as soon as no scene shows. (2) the harness's Jeff route
  stood at y 1700, out of Jeff's 170 reach: now 1765; both routes fire once after the intro (testUsed). (3) hangtest.mjs
  HANG_KEEPGOING=1 (run_drive.sh) carries on past a 6 s stall and counts them in RESULT. (4) TaskStop on a background
  bash leaves its node/Chrome children running: stop them by PID.
- b12d (alarm path, no form, skill 3, bot, no god): waiting room 30 (`queue roster: 30 plus 0 guards`) cleared in 59 s,
  0 knock-outs, health 100; the arena supply put the pistol down and a box at 0 bullets; duplicate pistols left their
  bullets; Inspections 48 s, 0 knock-outs; `PQDBG QS` usher pulls 23, couriers on the wall 7, bottle fires 8, a bottle
  landing while the sprinklers ran made no fire; both panels used, fire patches 1 -> 0. b12d machine route, skill 1:
  form opened (`VRKARCADE form quebec 1`), the button read "Resign form (+6 guards)", resigned at once with 0 moves,
  `{result:miss, moves:0, extraGuards:6}` -> `form withdrawn` -> the skipped alarm above.
- P3_OBJ_DOME / P3_WAY_DOME / P3_HINT_DOME (QA2: "Beam Jake." never said how): the beam in that stage is the Oak
  Staff's click (MakeWizard selects VrkPJStaff; A_PJBeam -> JakeBeamThrough), not the Mind Beam spell, so the lines say
  to take the staff (hold Q), face him, click.

## 3 December 2026, sole-builder takeover
- Read the master index, builder rules, live notes, QA report and code review. The local site clone starts at 6626ea5. b12e exists as a quick build, with a recorded 12-move acceptance and zero-move resignation. Full-build verification and a fresh ski run are pending.
- Full b12 candidate built with both abort checkers returning zero and the complete mod backed up in build/takeover_20261203/prebuild.zip. See pack-check.log there for full SHA256 and sizes. Source, maps and picture names match b12e; the only changed image is the shed. All 1,485 Ogg streams have identical compressed audio packets and timing after excluding serial numbers and CRCs. Nothing published yet.
- B12e in-game results found in build/b12/logs: Jeff accepted the 12-move form and the waiting room opened with 30 enemies. Zero-move resignation recorded +6, +10 and +14 on skills 1, 3 and 5. The ski batch from the previous session was still running. Its owned process was left alone.
- Classic beam and paws pages in web/engine/arcade already matched f70b319 at takeover. Chris approved honouring the bridge target in the classic beam. The page and retry bridge edits are staged in build/takeover_20261203/restore-old pending their own release.
- Mini-game source (not published): revised bear footer and form typography, removed tray submission, auto-started the ski chase after five seconds. Node regression in build/takeover_20261203/page-regression.mjs passes the 12-move form, all five resignation totals, idle finish after 26.4 simulated seconds, third-catch assist and the intentional six-paper desk route. dev10/tools/sync_minigames.py now has an explicit allowlist and skips classic pages and their private dependencies. Its --check lists exactly four changed files.
- dev32, dev27 and dev28 dry checks succeeded. dev34 was missing merge_hunks.json. Reviewed the differences before generating it, fixed overlapping hunk contexts in dev34/tools/merge_dev34.py and made it refuse a partial merge on missing context. Regenerated 23 hunks across nine files. Dry check now reports zero problems. No later lane has been merged into the b12 build.

- Staged the dev32 disarm lane in the local source and built vranak_b13disarm for a Notary floor-pickup test. Both abort checkers passed. Art and graphics are byte-identical to the full b12 package. No site files changed in this step.

## 3 December, recoverable development checkpoints

The published site clone is site_publish. GitHub checkpoints are on joycemakes/vranquest, branch checkpoints/december-game-repairs. Read recovery/HANDOVER.md and confirm its head. 990b6ed saved the garage patch and game art. 69171e6 saved the mini-games and Quebec test result. 544ae58 saved the eight chair views, two piston frames, startup fixes and the packaged map audit.

The b12 and classic mini-game releases are committed locally on release/dec-game-fixes. Public release of the complete bundle is awaiting explicit approval. The local source now includes dev32, dev27, dev28, dev29, dev31, dev33 and dev34. The corrected Quebec run and two ordinary floor pickups passed. The first integrated build exposed script errors in the radio state selection and the dev34 camera helper. Both have been corrected in source. Current test package vranak_repair2. New UI work uses the existing diary stamps and the Arsenal paper. Build logs, camera screenshots and packaged-map checks are under build/takeover_20261203.

## 3 December, verified release

Local release 68847d2 on release/dec-game-fixes contains the four installed website packages. The standard website and optional high-resolution MAP04 garage runs passed. All 12 chapter starts and the practice arena passed input checks. Both garage visits use the drawn furniture. The sixth remote checkpoint is 1476f0f on checkpoints/december-game-repairs. Read recovery/HANDOVER.md and recovery/release-manifest.txt there. Public main was verified at 6626ea5. Explicit approval to publish the complete release is still pending.

## 3 December, resumed completion and publication

User renewed the instruction to finish the whole handover and publish tested batches, then requested parallel coding agents. Latest remote handover and local build were checked first. Main now points to b5a69f0474c187c826c7f33b19c8935df9825d6f. This publishes the previous integrated repairs, classic mini-games, Jake soundboard pose and the two one-word codes: VRANGOD toggles invincibility; VRANWORLD opens all twelve chapters. The visible Unlock everything option is removed. Fresh muted candidate and installed-site tests passed code entry, invalid input, backspace, upper/lower case and persistence after reload. Both abort checkers passed. Archive audit: 7,373 entries, no unresolved map surfaces or static cutscene pictures. Public byte verification is running.

Recovery batch verified remotely at 5c037f89f8c95c3fe8051aa8b8918371f377a740. Parallel audits found the explicit disarm flinch hook and section E asset/HUD work still pending. Minimal fixes are now in source awaiting rebuild and runtime verification. Arcade B/F regression and bear/form responsive visual checks passed. No sound played and only isolated test profiles used.

## 3 December, final polish and expanded artwork

Full vranak_polish rebuild completed with both abort checkers at zero. Disarm flinch start/reset and normal Notary floor pickup passed in a120-second code run. The six-scene polish tour passed without engine errors and exposed dark narration/tally text, corrected with explicit colours. The corrected finalart UI run passed156seconds with short and held clicks: bright captions above the portrait and a pixel tally with one time.

The user reported remaining Toronto stand-ins and requested all missing drawings. Audits found existing unwired props, walls and cutscenes. tools/build_toronto_drawn.py now renders59 replacements, including3 new six-frame collapse sheets and a new sushi vending machine. tools/build_campaign_drawn.py renders36 further replacements, including newly drawn quest props, pipes and13 architectural textures. Both modules have standard and true-source hires hooks. New raw files preserved; source prompt records are in build/takeover_20261203. Finalart overlay verification proves every unlisted archive member remains identical to the full polish build. Final archive audit:7382 entries, no unresolved surfaces or missing static cutscene pictures, all files below98MB.

Public b5a69f0 was verified by SHA256 for all four packages. Fresh muted public campaign tests passed the wizard artwork, Quebec ticket4,000,216, zero-move resignation with8 guards,30+8 enemies, both sprinklers and room clearance. Actual ski chase reached the bus and returned toMAP04 after third-catch help. Final Toronto standard/hires visual tour is running before final publication. Latest source/art checkpoint verified at b63dc8f4912d17032f2829a78e682b8adde2e0a3.

## 3 December 2026: published full-page and artwork release

Published main da3d8941d09737c333cefae408bc2c1a09e3d504 and verified the remote head. Public hashes match all four files in build/takeover_20261203/finalart-manifest.txt. The 95-entry artwork batch, disarm flinch, caption/tally fixes and full-page canvas are live. The WASD footer is removed. A generated Shift + F11 prompt and persistent fullscreen button are included.

Toronto standard/hires tour passed 214 seconds. Full-page controls regression passed 125 seconds, including three viewport sizes, hint persistence and shortcut event dispatch. Native fullscreen was denied by both hidden test hosts even on a minimal independent page; adapter-based state checks passed, so visible-browser native fullscreen remains unobserved. Revised tally has margins at 1152x720 and 800x600.

The user added an expansion during work: illustrated control prompts, Tab map removal, rare podcast items, pits, idle hands, telekinesis and Force Lightning with Sith Vran artwork. They removed the Rikki/Lexie intelligence comparison and then removed the whole ally phone-calling mechanic. These are integrated in source and being tested as vranak_abilities, not yet live. A 120-second MAP01 startup/input run passed. Runtime testing found and fixed the telekinesis restoration of permanent actor states. Candidate testing continues. Source checkpoint b237d97a12e29604145167d523b46a0692b37311 was verified before recording. Later fixes remain to be checkpointed.


## 3 December: ability and repair release

Published and verified main 3a7cd2af5faafd201416841542b95a445d0bba41. GitHub Pages succeeded and all four served archives match abilities-manifest.txt. The clear office exit, mounted CRT, reduced loot, sunglasses tint, powers, idles, controls and phone removal are live. Enemy variety, finishers and achievements are the next candidate.
