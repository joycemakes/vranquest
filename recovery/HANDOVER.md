# VRANQUEST recovery handover, 3 December 2026

## Published and verified

Main is 3a7cd2af5faafd201416841542b95a445d0bba41, verified remotely. GitHub Pages deployment succeeded. All four served archives match abilities-manifest.txt and the served web files match the release commit. This contains the original A-F completion, one-word VRANGOD/VRANWORLD cheats, 95 drawn replacements, full-page layout, fullscreen button and illustrated controls.

Also live: Force Lightning with extended range and health cost stopping at 1, telekinesis with hold/drop/throw collisions, spike pits with safe boss progression, rare levitation/coffee/tea, three idle hand animations, all 17 Arsenal explanations and Sith portrait. Phone ally calling is removed and old summons cleaned up. Rikki/Lexie comparison lines were rewritten and stale recordings suppressed. The Parliament TV is a compact high-left wall-mounted CRT, non-solid and outside the doorway. Actual collision walking from office to lawn passed. Enemy food/ammo drops are halved on skills 0-2, reduced 65% on skill 3 and 80% on skill 4. Placed supplies and first weapons remain available. Sunglasses apply a tested 14% dark world tint which clears exactly on expiry while the HUD remains readable.

Power tests covered actual body-to-body thrown damage, zero hold damage, lightning health drain, physical knockback into spikes, wizard phase preservation and player pit rescue. UI tests covered all 17 Arsenal pages, first-level prompts, idle cancellation/restored view height, tea healing from 60 and levitation to 48 units. Native visible fullscreen was not automated because the hidden test host refuses the API even on a blank page; state tests passed and the user's live screenshot shows fullscreen active. A continuous human campaign playthrough has not been performed. Ordinary public fresh-profile smoke remains to be repeated after the next release.

## Combat expansion candidate, not yet published

Candidate vranak_combat main SHA: 0a8fc65587c6ed3d9e9e1146865ff35da988b22bbc710f97a6f07afd91f8f854. Default/local published archives still contain the tested repair release. New source is integrated in mod/tools with explicit ability-source-paths.json. build-combat.py overlays only the allowlist onto the stable finalart archives and directly renders new raw source artwork at standard and 1.5x sizes. Raw PNGs are preserved.

Existing ordinary enemies now flank, leap after a warning or alternate planted/thrown arcane charges. All four variants ran in the engine, with drawn warnings and charge expiry visually verified. Charges are shootable; the actual aimed disarm test remains queued. Bosses, story companions and placed supplies are protected.

K performs close-range finishers on eligible living floor-knockdowns. Four drawn families cover fists, blade, gun butt and staff. The 141-second regression passed one begin/impact/end per family, ignored repeated K on the corpse and restored movement. No freeze flags are shared. Failed or interrupted actions restore state. K legacy oneliner bindings are selectively migrated; custom bindings remain.

Twelve illustrated achievements and a FEATS page are integrated, with persistent Brutality/Sadism/Mercy, points on the tally and a generated manual K card. Scores use separate durable spare/finish ledgers. Finishing a previously spared foe reverses its Mercy reward. Fixtures and cheats cannot earn rewards. Review fixes cover lethal hit classification, immediate chapter exits and true standing recovery rather than suspended knockdowns. Latest candidate compiles and has reached the ordinary title screen without fixtures; minigame_audit is playing MAP01 normally to verify real awards and persistence. No award success is claimed yet.

Both abort checkers report zero hits. The package reference audit checks 1,973 sprite-frame uses and 36 dynamic graphics with zero missing references. New asset sizes remain below the hosting limit.

## Next steps and ownership

One owned hidden muted browser at a time. Never use the user's browser or play sound. minigame_audit currently owns the ordinary MAP01 achievement/FEATS/tally checks. qa_polish is next for a brief actual-pistol disarm test and vrkach_recovery_probe, expected flat=0 suspended=0 rising=0 standing=1. Handover agent's finisher checks are complete. Rebuild only after the active browser has loaded or closed, as coordinated.

After fixes and tests pass, update this handover, checkpoint explicit source/art paths to checkpoints/december-game-repairs and verify the remote SHA before local recording. Run install-combat.py only on the final verified candidate, explicitly stage the four archives and changed web paths, push tested main, verify public hashes and run an ordinary public URL smoke test. Keep credentials, voice account files and browser profiles outside all commits.

## Newly authorised routes and conversations pass

User requested voiced conversation challenges through ElevenLabs, actual walking guard escorts, additional guard help, vents, Mercy consequences, quiet intervals and more gameplay-changing items. New work is isolated in conversation-work, vent-routes-work and utility-items-work. Raw vent/decoy/glove/pass artwork is ready. Twenty effective guard lines across three established ElevenLabs voices are generated and checked against transcripts without playing sound. Existing voice account credentials remain private. Current combat candidate b0cd27e810860977c5a791021f6fc1ba1426430169ebeb628203d383420e18bf includes the newly fixed MAP01 I menu; Q teaching is deferred to the existing post-cinema tutorial. Actual charge disarm and true-Mercy recovery probe passed. Ordinary Mercy53 persisted after full browser reload and compact FEATS pages/I/V passed; a legitimate K badge is still being checked. The current combat source snapshot is build/takeover_20261203/combat-final-source. Publish this tested batch before the routes pass when ready.
