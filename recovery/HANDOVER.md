# VRANQUEST recovery handover, 3 December 2026

## Live baseline and preserved repair

Live main is eb91e4365338fa856dc00d859e8f09ed9c1876cc. This is Claude's lobby death door repair on top of our published b09d6ee release. Main was fetched before this work. Its core archive was extracted and the exact three Restore door-opening lines were merged into mod/zscript/p6_handler.zs. Immutable vranak_releasebase archives and claude-baseline.json preserve this release. build-chase.py asserts those lines survive and checks all unlisted archive members remain byte-identical. Nothing from this new batch is published on main yet.

## New batch

Returning to MAP07 after the chamber triggers the security pursuit, including the user's correction that photographs were stuck to the wall as well as kept in a wallet. The chamber remains part of the campaign. A three-lane hall escape leads to the office boxing match. Existing saves beyond the lobby retain their later stages. Ten generated transparent sprites and corridor art are included, with raw originals and reproducible builders. The runner has jumps, slides, gaps, coffee boosts, guard pressure, checkpoints, retries and touch controls. Three catches enable assistance without automatically completing the course.

Justin's kicks now launch a high fixed-direction leap. Landing exposes a short double-damage melee counterattack window, shown under the existing fight meter. His health, three half-health guards, single-use ally phone and comic carry-to-window ending remain intact.

Skiing has training, proving and escape routes of 1800, 2400 and 2800 metres. Jake explains mental constitution training. Completing each distinct course grants a permanent Focus recovery rank, up to 3 Focus every two seconds. New travel and motivation cards clarify Jake and the later destinations. Twelve recorded lines use the existing approved ElevenLabs cast, with hashes, durations and offline transcript checks in voice-verification.json. Six additional Vran lines support Parliament combat, with exact offline transcript matches in parliament/voice-verification.json. No sound was played during QA.

The latest user scope adds six ignitable committee crates to MAP08. E or player shots arm a warning, then six seconds of lethal fire against ordinary hostile foes. Bosses and allies are protected and burned enemies cannot resurrect. Front bench crowds are smaller, their bosses have 25 percent less health and wizard phase health is reduced by a third. Resurrection waves cap at six. Correction charges refill to three per Parliament encounter and all weapon UI reads the same real charge count. Phase three starts with three charges for its three wards. A one-time old-save migration preserves progress while applying the easier remaining fights and three charges. This newest migration is awaiting combined runtime validation.

The user replaced the final quote with the supplied Alexander Blok passage from Night, Street, Lamp, Drugstore (1912). Both endings show it for approximately four seconds, hold black for 88 tics (2.51 seconds) and return to the title. VREND continues over the quote and blackout, then the existing VRTITLE track starts. A held skip cannot bypass the timed ending. The page controls hide during the quote/blackout and return on exit. CURRENT_ENDING_CREDITS.txt contains the full updated text.

MAP02 has two new friendly cousin appearances, each with nine poses, alongside the original mustard shirt. Existing household NPCs migrate their appearance without respawning. Every TV now rolls its own random film and Next avoids immediate repeats. Mandatory news and the decorative Parliament wall CRT remain intact.

The arcade bridge accepts a heartbeat from the live ski/chase frame. This keeps pause and retry screens from advancing the story through a fixed watchdog timeout. Saved running arcade scenes reopen the matching overlay on load.

## Verification

Production candidate vranak_chase compiled and ran MAP07 without script or VM errors. Archive integrity and immutable baseline checks pass. The runner passed 10,000 seeded layouts, 300 grounded solver runs and frame-rate checks. An actual keyboard run finished in 68 seconds with zero hits. Keyboard jumping, sliding, lane changes, P pause, three checkpoint retries, assistance without instant completion and compact touch controls passed. All ten new art files loaded. See runtime-report.json and RUNNER-MERGE.md.

All three ski routes passed real input in 66, 87 and 106 seconds, with zero contacts on clean runs and all checkpoints crossed. A separate actual-input escape retry took 132 seconds, with three catches returning to checkpoint 560 before a fair finish. Engine scene hooks, controlled bridge handback, ranks 1/2/3, duplicate prevention, timeout rejection, isolated Focus recovery and rank-three save/load plus MAP03 to MAP04 travel passed. See ski-three/engine-verification.json. Full course runs and controlled engine handbacks are explicitly distinguished there.

Integrated dialogue to chase to boxing passed with actual inputs. The revised high leap reached 126 units. Actual bound punch input produced a 14-damage clean counter. Normal lethal damage triggered the game's knock-out and checkpoint recovery, then actual W input crossed the reopened lobby door to y646. The Blok quote and clean black screen were visually inspected. A strict test expected 140 elapsed tics but observed 139 because the initial network event precedes the same tick's update, which is within the user's approximately-four-second request. Remaining: final title return timing, cousin/TV runtime, new fire/staff/migration checks, the revised after-chamber entry hook, publication and public hashes. Test-only chaseqa, ski_qa and cousin TV addons must never be published.

The previous physical guard escort check has now passed: actual movement followed the guard through the door and four waypoints, waited correctly and reached the car to MAP07. See conversation-work/escort-runtime-verification.json. Genuine ordinary-play K achievement reload, utility travel/expiry numerical confirmation and rain/shake runtime settings remain secondary pending checks from the prior release. No continuous human campaign playthrough has been claimed.

## Recovery and publication

Build with python -I to avoid the local inspect.py shadowing the standard library. The explicit mod source list and build-chase.py reconstruct this candidate from the immutable live archives. Package voice files from the verified mod/sounds/lines copies. Keep credentials, private voice account files and browser profiles outside Git. Only one owned hidden muted Preview.exe may run at a time.

Before publishing fetch main again, preserve any newer remote changes, install only tested release archives and explicitly stage the changed web files and art. Publish on main and verify Pages plus public hashes. Root owns shared engine integration, candidate packaging and publication.
