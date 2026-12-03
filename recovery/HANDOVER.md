# VRANQUEST recovery handover, 3 December 2026

## Published release

Main remains 3a7cd2af5faafd201416841542b95a445d0bba41. Its Pages deployment and all four served archive hashes were verified. It includes the original handover work, 95 drawn replacements, full-page/fullscreen controls, the one-word VRANGOD and VRANWORLD cheats, Force Lightning, telekinesis, rare items, pits, idle hands, the mounted non-blocking CRT, reduced loot and sunglasses tint. It also removes the former global ally phone mechanic and the Rikki/Lexie comparison dialogue.

## Current candidate and actual checks

Current candidate is vranak_routesfinal. The authoritative four archive hashes are in vranak_routesfinal-verification.json. Immutable vranak_combat archives and combat-final-source are the overlay baseline. build-routes.py uses the explicit routes-source-paths.json allowlist. Raw art is preserved, cleaned images are separate siblings and generated standard/hires outputs are audited. install-routes.py has not yet been run.

The Prime Minister now accepts actual fist hits. His health calls VrkPJJake.BossMaxFor directly: 933/1200/1600/2000/2400 by difficulty. A full real-input Normal fight reduced 1600 HP to zero with cheats off, no healing and no automatic damage. Player survived with 17 HP. The actor remains alive at 1 HP for the ending. Taller normal/bruised sprites, kicks and aimed jumps work. Exactly three guards appeared at half health. Lexie's actual cutscene switched him into civilian clothes, removed authority and stood down those guards. All dynamic sprite prefixes are registered after repairing the half-health crash.

The single-use hotbar phone offers only one of Jake, Rikki or Lexie per attempt. Cards were tested at 1152x720 and 800x600, including smiling highlights, glow, arrows, click then confirmation and cancellation retaining the phone. Jake contributed 280 of the 400 damage budget during his 20-second assistance. Rikki physically reached and hacked the console, then dealt 180 damage through arcs. Assistance is capped at 25% of boss health and cannot deliver the final blow. Used-phone absence and call-state persistence passed save/load. The three new Lexie lines and twenty guard lines use the existing approved ElevenLabs cast and have offline transcript checks. Credentials and account data remain outside recovery.

Actual E pickup and physical scruff dragging passed. The body collided with an arch, released when stretched too far and could be picked up again. Held save/load preserved the grip and 1 HP body. Walking to the window, E throw, a real fall, alive courtyard landing, victory, credits and return to title all passed. A short visual retest is now checking the repaired first-person duplicate body, clearer landing at east speed 6 and six-second generated victory image. No full duel replay is needed. Preserved pmheld and pmwindow saves are private test-profile data.

Combat expansion has four approach variants, drawn charge warnings, actual charge disarm and four K finisher animation families. Twelve achievements, FEATS and persistent Brutality/Sadism/Mercy are integrated. Actual Mercy 53 persisted through a full browser reload, compact FEATS and reward exclusion probes passed. A genuine normal-play K badge and reload remain to be checked. Easy/Normal allow one active attacker, harder settings two, with recovery intervals. First genuine Mercy recovery per chapter grants a small health cache.

Voiced conversation challenges, optional three-pair vents, physical guard escort, Backstage Pass, Insulated Gloves and Pocket Decoy are integrated. Geometry checks passed 222 escort samples and 150 vent footprint samples. Runtime tests of all six vent entrances, item effects and the walking escort remain queued. Escort transition requires following the guard physically, reaching the open bay and explicit confirmation; skipped chapters must not be marked completed.

Wizard flight is triggered only by a successful telekinesis grab. Ordinary boss grip/drop passed. Actual magical break-free, volley and landing remain queued. Sky-only rain and impact shake have Off settings and explicit browser persistence. Source checks passed, runtime settings/rain checks remain queued.

Two CC0 music tracks are packaged: Joth's Fantasy Orchestral Theme for the ending and MintoDog's Hope for boss fights. OPEN_MUSIC_CREDITS.txt and music-verification.json retain primary sources, licence and hashes. No film soundtrack was used. No sound was played during tests.

The automatic illustrated I prompt now waits until MAP02 after its arrival scene. MAP01 retains the other prompts and manual Controls review includes the full set. P now opens the pause menu through menu_main; fresh/saved/CRLF/idempotent configuration checks passed and automap bindings remain separate. Both changes await actual-input runtime checks. Asset reference audit and abort checker are rerun for this candidate.

## Next steps and ownership

Only one owned hidden muted test browser at a time. Never use the user's browser. minigame_audit owns the short ending visual retest, then qa_polish owns wizard, vents, items, rain/settings and P/MAP02 prompt checks. handover_audit follows for the physical escort and genuine K badge/reload. Root owns any integration, checkpoint and publication. Use python -I to avoid the build-folder inspect.py shadowing the standard library. Do not overwrite shared source with an older agent snapshot.

When these checks pass, update this handover, push explicit recoverable paths to checkpoints/december-game-repairs and verify its remote SHA. Install the candidate, stage the four release archives plus intended web files, push tested main and verify Pages, public hashes and a fresh-profile public smoke. Never claim current candidate features live before that verification. A continuous human campaign playthrough has not been performed.

After this update is pushed, the user has queued a separate bugfix batch: add visual and attack variety to the repeated mustard-shirt enemies after the level 2 landlord fight. Inspect their source actor and encounter first, then implement and publish that batch separately.
