# A-D handover audit, 3 December 2026

Read-only audit of shared game files and existing test evidence. No browser was started and no game files were changed.

## Remaining work

1. **Publish and verify the public campaign routes.** Main is still the earlier b11f release according to the root agent's remote check. The integrated release exists locally. The explicit request to use an ordinary public URL in a clean muted browser for Quebec and the ski encounter has no completed public evidence. This is the main remaining A-D delivery step.
2. **Connect disarm to the dev27 flinch.** `mod/zscript/vrk_disarm.zs:129` selects fists and destroys the removed gun, but only the original camera jolt follows. `dev32/MERGE.md` section 3 explicitly asks for the flinch hook. The flinch implementation in `VrkArsenalWeapon.DoEffect` cannot survive destruction of that weapon. An isolated candidate in `audit-disarm/disarm-flinch.patch` reuses `VrkArsenalWeapon.FlinchPose` for ten ticks on the replacement fists through the disarm handler. It resets on weapon change or death. It needs engine compilation and a Notary pickup test, with both start/reset log lines and visual confirmation. Shared mod has not been edited.
3. **Use adequate final runtime windows.** Many integrated smoke logs finish at about 30-40 seconds, including `default-site-run.log`, `default-hires-run.log` and all chapter smoke logs. They are useful startup evidence, but do not meet the user's requested test windows of at least 120 seconds. Existing b12 and individual dev31 tests do meet this duration. Run final targeted release verification for at least 120 seconds, one muted test browser at a time.
4. **Do not describe classic pages as fully exercised through the campaign yet.** `classic-pages.log` proves standalone planes, wizard and paws initialisation. The bridge has explicit target mappings and third-miss handling. The summary describes both beam targets, but the retained classic-page test is page-level evidence. The final release should exercise both campaign call sites and third-miss recovery. No reason to restore the files again.

## Completed work to retain

- **Quebec and ski:** b12 logs prove the 12-move Jeff route, immediate resignation with 6, 10 and 14 guards, 30 baseline enemies and both sprinklers. `queue-guard8-engine.log` covers the corrected eight-guard campaign route. `page-regression.mjs` covers all five totals. `build/b12/logs/ski_hang.log` records the good ski return followed by MAP04 and a 420-second run with no hang. Both ticket routes use 4,000,216 in live source. These do not need reimplementation.
- **Menus and brochure:** the wrap work exists. The root agent owns the subsequent cheat-menu change, so this audit does not modify it.
- **dev32:** integrated. `notary-floor-engine.log` and `browser-verification.md` record two ordinary floor recoveries. Preserve this result while testing the small flinch addition.
- **dev29:** integrated with the live fists repair preserved (`p5_handler.zs:136`), the shotgun allowance and tower assets. No disarm stub is included by live `zscript.zs`. The merge script records its three-way base comparison. Toronto startup passed. Memo guidance and recovery code are in `t6_tower.zs`.
- **dev27:** forward weapon sprites and normal damage flinch are integrated. Optional sharper graphics were rebuilt and verified, with standard graphics remaining the default. Only the explicit disarm hook remains above.
- **dev28:** both phases were finished in the lane, with the correct six-person cast. `dev28/HANDOVER.md` contains phase-two runtime evidence. The integrated hotline log exercises Jeff. Jake's new pressing pose is already incorporated in the `vranak_jake` and later phrase candidate packages, with `jake-board-engine.log` and screenshots. Root is integrating these candidates, so do not repeat the art work.
- **dev34:** shed, seven TV stills, radio on/off frames, plaques and newspaper designs are integrated. The handover documents portable versus walnut choices and the sole green newspaper placement. Red remains available because there is only one newspaper slot. The live notice fixer recognises the new radio and newspaper sprites. No new fallback drawing is needed.
- **dev31:** all six requested cutscene groups were completed and tested in its final lane build. Captions use the dark band in `cs24_motion.zs`. The earlier click-through hang did not recur in later 120-200-second tests. The integrated night-bus run and packed-picture audit passed. The old handover's additional film, betrayal and Quebec shots are outside the six specified dev31 items.
- **dev33:** integrated and registered. Runtime chapter logs report placement totals. Hint arrows and pickups remain outside its notice relocation rules.

## Limits of evidence

There is no completed continuous human campaign playthrough. Several lane tests use harness shortcuts, so startup and scripted-route success should be described precisely. Section E/F work is being audited separately.
