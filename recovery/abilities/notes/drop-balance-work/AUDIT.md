# Enemy supply reduction, 3 December 2026

Apply `enemy-supply.patch` to the latest shared source. The patch adds `vrk_enemy_supply.zs`, its include and seven existing source changes. Use the patch rather than copying this scratch folder, which also retains an earlier unused implementation for recovery.

## Rule

Each eligible drop that passes its existing chance receives exactly one additional roll. Skills 0, 1 and 2 retain 50 per cent, skill 3 retains 35 per cent and skill 4 retains 20 per cent. Existing skill tables remain intact. A dedicated random stream avoids consuming combat's existing random sequence for the new roll.

| Skill | Retained from old drops | Shared burrito chance before | Shared burrito chance after | Shared ammo chance before | Shared ammo chance after |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0 | 50% | 30% | 15% | 50% | 25% |
| 1 | 50% | 26% | 13% | 45% | 22.5% |
| 2 | 50% | 22% | 11% | 45% | 22.5% |
| 3 | 35% | 12% | 4.2% | 35% | 12.25% |
| 4 | 20% | 8% | 1.6% | 30% | 6% |

The separate one-in-three knockout burritos become one-in-six on skills 0-2, 11.667 per cent on skill 3 and 6.667 per cent on skill 4. Previously guaranteed boss burritos and Landlord nails become 50, 35 or 20 per cent respectively.

## Death and knockout paths covered

- `VrkDPHandler.DropOne`: shared enemy death drops. The helper recognises the five standard ammunition classes and three burrito sizes. The independent 55 per cent Focus-shard roll is unchanged.
- `VrkHandler` cinema knockout burritos and `VrkP5Handler.OnKnockedOut` Toronto knockout burritos retain their original one-in-three roll, then apply the shared gate.
- `T6Tower.BossTick` giant burrito reward and `VrkP4Handler.OnLordDead` nails apply one shared gate. Neither branch gates story progress.
- Native `DropItem` ammunition: `VrkD21Cop` bullets 64, `VrkPQSecurity` bullets 160, `VrkT6Security` shells 110, `VrkFoePistol` bullets 128 and `VrkFoeSMG` bullets 160. Inherited users of these classes receive the same change.
- Native gun declarations remain unchanged: `VrkPQSecurity` pistol 255, `VrkFoePistol` pistol 96 and `VrkFoeSMG` SMG 64. Their first useful weapon still drops at the existing chance. When a native enemy gun is converted to ammunition because Vran already owns one or another lies nearby, that conversion receives the shared supply gate.

## Native semantics

The bundled GZDoom `zscript/actors/inventory_util.zs` was inspected. `A_DropItem` performs its original inclusive byte chance roll, creates and tosses the item, applies `ModifyDropAmount` and sets dropped/tossed flags before calling `SpecialDropAction`. Returning true from that virtual method destroys the pickup.

The five actual ammunition classes override that method to suppress failed drops. This leaves native quantity handling, half-ammo behaviour, skill modifiers and velocity untouched for survivors. There are no replacement actors or new ammunition classes. The weapon base only marks native-drop provenance; the existing duplicate conversion reads that flag before destroying the weapon. Scripted or placed weapons do not receive it. The original quantity reductions in `VrkDPHandler.WorldThingSpawned` remain unchanged.

## Other supplies

Placed pickups, arena supply boxes and required boss weapons retain their current behaviour. Focus shards and the new rare podcast items are unchanged. The audit also found burritos created by the manifestation spell, cinema cupboards, the Toronto tip reward, breakable bins/props and Parliament benches. Those are not people dropping loot and retain their current behaviour.

## Verification

`python -I build/takeover_20261203/drop-balance-work/check.py` passes. It exhaustively enumerates all original-percent/retention-roll combinations and native 256-byte/retention-roll combinations, including the engine's inclusive native chance comparison. It checks the five ammo hooks, native weapon provenance, one shared scripted gate and untouched Focus/map/rare-item paths. Changed source braces balance.

Root still needs both abort checks and engine compilation. No new browser run or audio playback was performed for this probability-only change.
