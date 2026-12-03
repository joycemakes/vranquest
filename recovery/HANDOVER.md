# VRANQUEST recovery handover, 3 December 2026

## Published release

Main is verified at `da3d8941d09737c333cefae408bc2c1a09e3d504`. The four public game archives match `recovery/fullpage/release-manifest.txt` exactly. This release contains the completed original A-F integration, one-word cheats VRANGOD and VRANWORLD, the 95-entry drawn artwork pass, weapon/disarm flinch and final caption/tally repairs. The bottom controls strip is removed, the canvas fills the page and a generated Shift + F11 prompt appears in MAP01. A persistent full-screen button uses the browser Fullscreen API.

The Toronto tour passed 214 seconds with real short/held input in standard and hires modes. Full-page regression passed 125 seconds at 1152x720, 800x900 and 1280x720. First-level hint, dismissal, session persistence and keyboard dispatch passed. Tally screenshots at 1152x720 and 800x600 show all values with margins and one time. Offscreen WebView and headless Chrome deny native fullscreen even on an independent minimal page; state-transition tests used an instrumented adapter. Native visible-browser fullscreen has not been observed. A continuous human campaign playthrough has not been performed.

Prior public campaign checks passed the Quebec ticket machine, resignation, waiting-room clearance, both sprinklers, wizard beam target and complete ski chase to MAP04. All twelve chapters have passed startup checks. The ordinary public URL smoke check for da3d894 remains to be completed.

## Newly requested expansion, not yet published

The user subsequently requested illustrated I/V/other control prompts, removal of Tab automap, rare podcast-inspired powers, spike pits, first-person idle animations, telekinesis replacing The Word, Force Lightning replacing Mind Beam and a Sith Vran portrait. They then requested removal of Sommer and Jeff from callers, removal of Rikki/Lexie intelligence comparisons and finally removal of the entire ally phone-calling mechanic. The last request supersedes merely trimming the caller roster. Preserve normal story companions and Jeff's Quebec story.

Current source is integrated in `mod` and `tools`, with recoverable copies under `recovery/abilities`. Candidate archives are `web/engine/wad/vranak_abilities*.pk3`; never copy them to the default/public paths until runtime tests pass. Production hooks exist for new standard and hires art. The new hand prefix is DPLH; DPLT is the existing lightning particle and must stay unchanged. A sprite-prefix collision was repaired by restoring DPLT from the stable baseline. The unused test CVars are off by default.

Generated source art is retained untouched. Six illustrated control cards are integrated into the web shell, with a review button and session-aware queue. Tab is cleared in fresh and saved INI content. Three scarce items use actual references from local podcast transcripts: aviator sunglasses, coffee and tea. Their levitation, haste and healing powers are fictional gameplay interpretations. Spell IDs remain beam/word for save and progression compatibility while player-facing names change.

Compilation caught and repaired duplicate includes, custom Powerup.Type names and an unavailable ONFLOORZ symbol. Runtime compilation and gameplay checks are in progress. The latest source fixes must be repackaged with `build-abilities.py vranak_abilities --code-only`; artwork rebuilds omit --code-only. Both abort checkers must report zero before release. Phone removal is still being prepared and must be merged before the next release. Do not re-run agent prepare scripts against changed shared source.

## Next steps

Finish engine compilation, run powers-tour.mjs and idle-rare-prompts.mjs in one owned muted browser at a time, inspect screenshots and fix failures. Verify telekinesis holds cause no damage, impacts work, lightning drains health safely, pit deaths preserve boss transitions, idles cancel and restore the view, rare powers expire and all Arsenal pages fit. Merge the phone removal and suppress outdated recorded lines. Then checkpoint the tested source, install candidate archives with backups, push main and verify public hashes and an ordinary-URL fresh-profile smoke test.

Never play sound or touch the user's browser. Never publish credentials, voice account files or browser profiles. Stage explicit paths. Checkpoints use checkpoints/december-game-repairs on joycemakes/vranquest. Verify remote SHAs before recording locally.
