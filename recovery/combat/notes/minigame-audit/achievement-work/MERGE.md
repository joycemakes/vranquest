# Achievement integration

Apply achievements.patch after finisher module. It references VrkFinishers.IsDown and supplies VrkConduct.RecordFinisher(player,victim,family). Family0unarmed1blade2gunbutt3staff. No browser or compile test of this module yet.

Changes: new static handler plus persistent cvar, baseMAPINFO registration, include, brochure FEATS fourth tab, two cheat phrases set sessiontaint, actual TKbodycollision hook, webpersist restore list and manual Kcard. Mirror webscript to site_publish after merge. Existing print storage accepts vrk_achievements automatically.

Rewards blocked for cheatphrases, actual god/noclip and listed debugfixture controls. Block remains sticky for session. Tactics netevent fixture must explicitly set vrk_awards_blocked=1. Cosmetic frozen flags do not block legitimate K finishes.

Mercy watches eligible floor-knockdowns. It awards only after foe recovers alive without furtherhealthloss and at least35tics watched. Actorinventorymark prevents farming the same spared foe acrosssaves.

Persistent state stores12awardbits, 3gauges, weapon/finisher/map/spellmasks and totalfinish/sparecounts. Scores begin0/0/50 and clamp0..100. Each validK adds3Brutality/2Sadism and subtracts2Mercy. Eachsparedfoe adds3Mercy; chapterrestraint adds5.

Badge source4columns3rows; run slice_badges.py and inspect tiles before copying badges/*.png to mod/graphics. Optionalicons ACHE01..ACHE12, textualpages work withouticons. Manual Kart path web/engine/prompts/finish.png.

Required runtime checks: productioncompile, fixturedoesnotwriteawards, ordinarycombatrealhits trigger1and3spellbits, actualknockdownKscore once, repeatedKcorpse noaward, sparedfoerecoveryonce, all12FEATSpages at800x600, popup queueaboveHUD, save/reload/webboot persistence. No unearnedfixtureunlock test endpoint wasadded.
