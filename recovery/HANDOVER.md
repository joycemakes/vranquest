# VRANQUEST recovery handover, 3 December 2026

## Live baseline and preserved repair

Live main is eb91e4365338fa856dc00d859e8f09ed9c1876cc. This is Claude's lobby death door repair on top of our published b09d6ee release. Main was fetched before this work. Its core archive was extracted and the exact three Restore door-opening lines were merged into mod/zscript/p6_handler.zs. Immutable vranak_releasebase archives and claude-baseline.json preserve this release. build-chase.py asserts those lines survive and checks all unlisted archive members remain byte-identical. Nothing from this new batch is published on main yet.

## New batch

The new MAP07 entry triggers a fictional security accusation, including the user's correction that photographs were stuck to the wall as well as kept in a wallet. A three-lane hall escape leads to the office boxing match. Existing saves beyond the lobby retain their later stages. Ten generated transparent sprites and corridor art are included, with raw originals and reproducible builders. The runner has jumps, slides, gaps, coffee boosts, guard pressure, checkpoints, retries and touch controls. Three catches enable assistance without automatically completing the course.

Justin's kicks now launch a high fixed-direction leap. Landing exposes a short double-damage melee counterattack window, shown under the existing fight meter. His health, three half-health guards, single-use ally phone and comic carry-to-window ending remain intact.

Skiing has training, proving and escape routes of 1800, 2400 and 2800 metres. Jake explains mental constitution training. Completing each distinct course grants a permanent Focus recovery rank, up to 3 Focus every two seconds. New travel and motivation cards clarify Jake and the later destinations. Twelve recorded lines use the existing approved ElevenLabs cast, with hashes, durations and offline transcript checks in voice-verification.json. No sound was played during QA.

MAP02 has two new friendly cousin appearances, each with nine poses, alongside the original mustard shirt. Existing household NPCs migrate their appearance without respawning. Every TV now rolls its own random film and Next avoids immediate repeats. Mandatory news and the decorative Parliament wall CRT remain intact.

The arcade bridge accepts a heartbeat from the live ski/chase frame. This keeps pause and retry screens from advancing the story through a fixed watchdog timeout. Saved running arcade scenes reopen the matching overlay on load.

## Verification

Production candidate vranak_chase compiled and ran MAP07 without script or VM errors. Archive integrity and immutable baseline checks pass. The runner passed 10,000 seeded layouts, 300 grounded solver runs and frame-rate checks. An actual keyboard run finished in 68 seconds with zero hits. Keyboard jumping, sliding, lane changes, P pause, three checkpoint retries, assistance without instant completion and compact touch controls passed. All ten new art files loaded. See runtime-report.json and RUNNER-MERGE.md.

Ski pure validation passed all three routes with real keyboard physics in 60.2, 80.1 and 97.7 seconds, zero collisions and safe checkpoints. Actual browser input tests remain pending. The final source mirrors are in minigames/ and web/engine/arcade/.

Still to complete: integrated lobby dialogue to chase to boxing, actual death and reopened lobby doors, PM high-kick/counter runtime checks, three ski completions and saved Focus reward, cousin/TV runtime checks, then publication and public-file verification. The optional instrumented chaseqa archive is local QA only and must never be published. Its first compilation exposed a test-harness Find/Get typo, corrected in qa.zs. The production candidate compiled successfully before that harness was introduced.

The previous physical guard escort check has now passed: actual movement followed the guard through the door and four waypoints, waited correctly and reached the car to MAP07. See conversation-work/escort-runtime-verification.json. Genuine ordinary-play K achievement reload, utility travel/expiry numerical confirmation and rain/shake runtime settings remain secondary pending checks from the prior release. No continuous human campaign playthrough has been claimed.

## Recovery and publication

Build with python -I to avoid the local inspect.py shadowing the standard library. The explicit mod source list and build-chase.py reconstruct this candidate from the immutable live archives. Package voice files from the verified mod/sounds/lines copies. Keep credentials, private voice account files and browser profiles outside Git. Only one owned hidden muted Preview.exe may run at a time.

Before publishing fetch main again, preserve any newer remote changes, install only tested release archives and explicitly stage the changed web files and art. Publish on main and verify Pages plus public hashes. Root owns shared engine integration, candidate packaging and publication.
