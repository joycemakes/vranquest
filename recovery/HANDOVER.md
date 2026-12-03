# VRANQUEST recovery handover, 3 December 2026

## Live release

Main b09d6ee60c71ca099115cf1e29efbbfca7eb78c1 is remotely verified and live at https://vranquest.com. Pages run 47092620635 succeeded. All four public archives match routes-manifest.txt and the served web files match this commit. public-routes-release.json records the verification. The previous stable release was 3a7cd2af5faafd201416841542b95a445d0bba41.

Published: expanded enemy tactics, four K finisher families, twelve achievements and FEATS, persistent Mercy/Brutality/Sadism, quiet combat intervals, voiced conversation choices, physical guard escort, six vent entrances, three utility items, telekinesis-triggered wizard flight, impact shake and rain settings. The finale has a larger office, a repaired actual-punch damage path, kicks/jumps, bruised sprites, three half-health guards, a single-use hotbar phone selecting Jake/Rikki/Lexie, physical scruff dragging and a comic surviving window fall. The generated victory screen stays visible for six seconds. Prime Minister health directly uses Punany Jake's boss function: 933/1200/1600/2000/2400 by difficulty. Ally Jake remains 120 HP. P opens the pause menu and the automatic illustrated Arsenal prompt is moved from MAP01 to MAP02 after arrival.

All earlier handover repairs remain included: 95 drawn replacements, full-page/fullscreen controls, VRANGOD/VRANWORLD, Force Lightning, telekinesis, rare powers, pits, idle hands, clear Parliament exit with mounted CRT, reduced loot and sunglasses tint. The old global ally phone mechanic stays removed; the new single-use phone is specific to the final fight. Rikki/Lexie comparison lines remain removed.

## Evidence and remaining checks

The full Normal 1600 HP finale was won using actual keyboard punches with cheats off, no healing and no automatic damage. Player survived with 17 HP. Half-health guards, Lexie's civilian/authority change, actual E carry, collision release/re-grip, held save/load, consumed-phone persistence, window throw, alive 1 HP courtyard landing, victory, credits and title return passed. A separate visual retest confirmed one first-person held body, proper third-person body, clear landing and the full generated victory picture. See minigame-audit/pm-bout-work/FULL-HEALTH-TEST.md, ENDING-TEST.md and FINAL-VISUAL-TEST.md.

Phone cards passed two resolutions, arrow/click highlight, smiling portraits, glow, cancellation and explicit confirmation. Jake's actual contribution was 280/400 allowed damage, Rikki physically hacked the terminal and dealt 180/400. Assistance cannot finish the boss. Twenty guard and three Lexie recordings use the existing approved ElevenLabs voices, with offline transcript checks and no sound played. Account data remains outside recovery.

Actual charge disarm, all four finisher families, Mercy 53 through full browser reload, compact FEATS and reward exclusion probes passed. Actual wizard TK break-free, warned volley and grounded recovery passed, as did ordinary boss hold/drop restoration. All six vent entrances passed actual E/crawl/arrival. Decoy deployment, hostile lure and original target restoration passed. P opened the pause menu in real input and MAP01 showed no automatic Arsenal card.

The fresh-browser public smoke passed typed cheats, 12 saved chapter unlocks, reload, natural MAP02 arrival, visible Arsenal prompt, actual I opening the Arsenal and actual P opening the pause menu. The earlier console-driven prompt visibility issue was confined to that test transition.

The user explicitly prioritised publishing this playable release before the remaining secondary checks. Still pending: physical escort playthrough, genuine normal-play K achievement/reload, utility travel persistence/expiry numerical confirmation and rain/shake settings runtime review. Do not claim these pending checks passed. A continuous human campaign playthrough has not been performed.

Asset audit passed 1,998 state-frame uses, 99 dynamic graphics, 63 standard/hires pairs and 28 registered dynamic prefixes. Abort checker reported zero hits across 201 loops. Raw images are preserved with separate clean siblings. The CC0 tracks are Joth's Fantasy Orchestral Theme and MintoDog's Hope, with primary sources and licences in OPEN_MUSIC_CREDITS.txt and music-verification.json. No film soundtrack was used.

## Build and publication

vranak_routesfinal is the tested candidate, with core SHA 6a8be124ef87de7059ff220220761a70caeba4908c2fdfe8f310349be11ca518. install-routes.py copied it to the default archives and site_publish after validating all four hashes and creating backups. Explicitly staged only four WAD archives, script.js, settings.js, prompts/finish.png and OPEN_MUSIC_CREDITS.txt. The prior source/art checkpoint 43674db43e30201ba23108284635b970284c8800 was remotely verified before local recording. Keep the stable published archives immutable while preparing the next candidate.

Use python -I because build/takeover_20261203/inspect.py shadows the standard library. Build overlays use explicit allowlists. No credentials, voice account files or browser profiles may be committed. Only one owned hidden muted test browser at a time; never use the user's browser. Source backups for the next pass are in followup-bugfix.

## Next authorised bugfix batch

After this release became live, work began on two requested changes. MAP02's repeated mustard-shirt men are nine VrkCousin household NPCs, not hostile enemies. Add two friendly variants using transparent nine-pose sheets, with small movement differences and unchanged story/knock-out rules. minigame_audit owns vrk_home_actors.zs, the new art and its builder. It must supply a tiny SpawnCousins patch for root to integrate into vrk_home.zs.

Randomise films independently for each TV when opened or when Next channel is selected, with no immediate repeat. Preserve all existing programmes, mandatory home news and the non-interactive decorative Parliament CRT. qa_polish owns ktv_tv.zs and supplies any small shared handler/home hooks for root. Root owns shared-file integration, packaging and publication. handover_audit will check the physical escort and genuine K achievement after the public browser smoke releases the slot. Each next batch must be checkpointed, tested and published separately from b09d6ee.
