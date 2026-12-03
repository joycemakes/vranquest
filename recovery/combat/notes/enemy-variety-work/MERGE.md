# Existing enemy variety

Apply `enemy-variety.patch` against current source. Copy `tools/build_enemy_tactics.py` into tools. Call its `build(sys.modules[__name__])` before `HR.finish()` and its `install_hires(MOD,scale)` after the other hires installers.

Required preserved raw art: `ENEMY_TACTIC_ICONS.png`, four equal horizontal transparent cells in the order flank footprints, jump chevrons, planted timer and thrown parcel arc. `ENEMY_ARCANE_CHARGE.png` has two horizontal cells showing the fantasy charge dim violet and bright orange. The builder writes EVTWA0 through EVTWD0 and EVBMA0/EVBMB0. Both standard and hires render directly from source. Original enemy body drawings remain in use for their wind-up and recovery poses.

## Behaviours

- `VrkT6Intern` and `VrkFoeThug` circle towards a flank for two seconds, using collision-checked short steps. The footprint warning remains visible throughout. They stop flanking on reaching melee range or an obstruction. They never become invisible or teleport.
- `VrkPQTranslator` and `VrkP6Staffer` show a jump warning and hold their attack pose for 28 tics before a short leap. The destination is sampled when the warning begins, allowing the player to sidestep. Normal collision applies. There is no extra landing damage; their existing melee attack resumes after recovery.
- `VrkT6SubEditor` alternates throwing and planting a timed arcane charge. It holds its existing attack pose for 28 tics, then recovers for 21. Its normal red-pen attack remains between special moves. One live parcel per enemy prevents stacking. Shooting a parcel disarms it. Killing or converting its owner also removes it.

Special actions respect telekinesis, freezes, stuns, friendly conversion and story scenes. Bosses are never eligible. Enemy counts, health, progression and drop code are unchanged.

## Difficulty and counterplay

Jump and parcel cooldowns range from 350 to 250 tics across skills 0-4. Flanking cooldowns range from 280 to 200. Warning duration stays 28 tics on every difficulty. Parcel fuse length is 140, 133, 126, 119 or 112 tics after spawning. The blinking accelerates during the final second. Maximum damage is 12, 14, 16, 18 or 20, falling with distance to zero at 96 units. Walls block the blast. Only players can receive its damage, so it cannot target the protected politicians or story companions. No new audio is introduced.

## Deterministic fixture

In a fresh muted DPARENA candidate, face an open area with at least 240 units clear ahead. `netevent vrktactics_test 1` creates a flanker, 2 a jumper, 3 a thrower and 4 a planter. The fixture sets the target and removes the initial cooldown; it reports `VRKTACTIC fixture kind=N`. A blocked placement is rejected with a fixture-blocked log. Run one fixture at a time.

Required sequence for jump: `jump warning` then `jump launch`, with a visible pause before movement. For bomb fixtures: `throw warning` or `plant warning`, followed by `parcel thrown/planted`. Shoot one to observe `parcel disarmed`; leave another at a safe distance to observe `parcel burst`. Inspect the changing bomb light and all four warning symbols. Sidestep after the jump warning and confirm it follows the original point. Put a wall between player and bomb to check blast occlusion. Freeze or grab a winding-up actor and confirm the action is cancelled. Existing ordinary attacks should resume after recovery.

Compile and both abort checks are still required. The root builder owns the exclusive muted browser. No runtime success is claimed yet.
