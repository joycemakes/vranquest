# QA polish audit, 3 December 2026

Apply `qa-polish.patch`, then `qa-polish-second.patch`, then `qa-dialogue.patch`. Files remain isolated here until the live builder integrates them. No browser was started and no audio was played.

## Changes prepared

- The Passport Office ceiling now uses the cut `TEX_PASSCEIL` art through the existing standard/hires texture pipeline. The procedural write that overwrote it is removed.
- The raised planter uses the stone front from the existing drawn planter, replacing the flat grey texture. The full palm sprite stays in place.
- The Son's router uses the existing `ITEMS_SON2/router.png` drawing.
- The press crowd alternates `PO_PRESS_STAND` and `PO_PRESS_STAND_B` by placement index. Both eight-angle sets are built.
- The On Air hacking laptop is smaller and sits above the status bar at the right. Its portrait is smaller. The finale hacking panel also moves to the lower right.
- The finale boss bar moves right of the objective plaque. Its title scales to the available width, including the long Opposition Leader name. The shared MAP03 boss bar already uses the right-hand position in current source.
- Duel hint arrows are suppressed for enemies already visible to the player. An arrow can still help locate a hidden forest straggler.
- Ordinary gameplay narration uses the speech pixel font and shows the current two-line page near the status bar. Cutscene captions retain the full layout. The existing bounded speech-bubble avoidance remains.
- The tally uses the pixel font and displays level time once. A small subclass follows the bundled GZDoom 4.14.2 `RavenStatusScreen.drawStats` implementation, retaining counter state and percentages while removing the unlabelled total time. The original second time was `cnt_total_time`, controlled by `wi_showtotaltime`.
- Scene dialogue displays the complete line immediately. The reported `He s` frame came from `scText.Left(LineChars())`, which intentionally revealed two characters per tic and repeatedly resized the bubble. The patch removes that partial-word display while keeping recorded speech and scene-advance timing unchanged.

## Already connected

- Beam instructions: `language.p3` lines 235, 242 and 252 tell the player to hold Q, select the staff, face Jake and click. The encounter uses the staff beam, so the existing corrected wording is accurate.
- The Stamp piston: `build_pq_assets.py` reads `art/raw/STAMP_PISTON.png`, removes the magenta key and writes the two `PQPS` frames.
- Diary play/save artwork: `build_diary_assets.py` maps the existing diary stamps to `DYPLAY` and `DYSAVE`. Both generated files exist and `vrk_diary.zs` draws them at lines 987 and 988.
- Quebec pensioner: the `PQPN` family uses `WAITER` artwork. The cut walk/attack files exist. The ministry props use `ITEMS_MINISTRY1`, `ITEMS_MINISTRY2` and `ITEMS_MINISTRY3`; ticket and red-tape effects use `FX_TICKETS` and `FX_REDTAPE`.

## Validation and next checks

Both changed Python builders parse successfully. All newly connected source images exist locally. The planter source was visually inspected. The tally methods and inherited fields were checked against the engine's own source extracted read-only from `gzdoom.data`.

The live builder must run both abort checkers, rebuild the standard and optional hires packages and inspect the affected scenes. Priority checks are MAP08 long boss name and hacking panel, MAP09 Rikki during a spoken line, MAP01 narration during combat, MAP11 wolves, the MAP09 tally and MAP10 ceiling/planter/press. No engine or visual result is claimed for these new patches yet.
