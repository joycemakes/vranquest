# Parliament fire integration

New production file: `mod/zscript/vrk_parliament_fire.zs`. No existing production files were changed by the runner agent.

Add this include after the other ZScript includes:

```c
#include "zscript/vrk_parliament_fire.zs"
```

In `mod/mapinfo.p6`, change only MAP08's handler list:

```c
EventHandlers = "VrkP6Handler", "VrkParliamentFire"
```

The helper reuses drawn `P6HWD0` crates and animated `DPBN` Ember flames. No artwork or credits have been replaced. It places six non-solid, shootable crates using existing MAP08 floor geometry:

| Station | X | Y | Z | Location |
| --- | ---: | ---: | ---: | --- |
| 1 | 208 | 520 | 48 | West outer bench, near spawn group 201 |
| 2 | 816 | 640 | 48 | East outer bench, near spawn group 201 |
| 3 | 208 | 1000 | 48 | West rear outer bench |
| 4 | 816 | 1000 | 48 | East rear outer bench |
| 5 | 260 | 1520 | 176 | West gallery, near spawn group 202 |
| 6 | 740 | 1520 | 176 | East gallery, near spawn group 202 |

E works within 112 units when aimed towards an unused crate. Any player damage, including Ember projectiles, also arms it. Enemy shots cannot arm it. A 44-tic warning precedes six seconds of fire. Each station is single use and its saved phase is retained across save loads. Props do not block travel. Radius 220, vertical limit 80 and sight checks keep fire local. Ordinary hostile P6 foes die through normal `DamageMobj`, with `noRaise` set before damage, so the existing crowd death/arena accounting still applies. Players, friendly or turned foes, dormant or invulnerable actors and every P6 boss class are excluded.

Suggested `p6_scenes.zs` addition in `p6_qp`, after `nostill` and before the Whip card: `s.Push("P8_FIRE_HINT");`. Add the fire control explanation to `P6_CARD_WHIP` and `P6_CARD_GALLERY` in language: "Dry committee crates burn nearby guards. Look at one and press E, or ignite it with Ember. The warning gives you time to lure the crowd closer. Bosses withstand this fire."

Root owns encounter pacing and the three Correction charges. Compatible short fight structure: small wave, a brief empty interval, then a boss with two support enemies entering from opposite sides. Use the existing staffer, lobbyist and scrum types among thralls to vary approach and projectiles. Keep the four ground fires as optional resources across front bench fights, with two fresh fires reserved for the gallery. On a checkpoint retry, consider resetting the unused/spent scenery alongside the rebuilt arena if player testing shows exhausted fires make retries harder.

## Voice text

These are complete proposed Vran lines. Hook a short bark on the first successful `Ignite`, or on a burn killing two or more enemies. Avoid starting a blocking cutscene during active combat.

```c
P8_FIRE_HINT = "VRAN: That paperwork looks remarkably flammable.";
P8_FIRE_LIGHT = "VRAN: Finally. A practical use for parliamentary procedure.";
P8_FIRE_CLEAR = "VRAN: Motion carried. By fire.";
P8_FIRE_DOOR = "VRAN: You could have just opened the door.";
P8_CORRECTION_THREE = "VRAN: Three corrections. Try to make them count.";
P8_FIRE_COMMITTEE = "VRAN: I came here to make a point. You brought a committee.";
```

## Verification still required by integration owner

Compile the helper with the current combined engine. This agent has not opened a browser or run the engine because another agent owns it.

`fire-fixture.zs` is an optional developer-only addon. It requires `p6_scene > 0`, MAP08 and no open scene. Include it after the helper and run `summon VrkParliamentFireFixture` in a disposable test session. Its log should report all five booleans as 1 and kills=1. It tests hostile shot rejection, warning without immediate damage, single use, lethal ordinary damage with `noRaise`, friendly/turned/invulnerable/dormant/boss/player protection and distance exclusion. The fixture blocks achievements, creates isolated invisible test subjects and removes them immediately. Do not ship it.

Actual play checks: confirm six placements in MAP08, E prompt and warning, Ember ignition, crowd deaths increment the current arena, fire does not affect a front bench boss, gallery fire does not reach the ground floor, save/reload does not refill spent crates and doors/aisles remain walkable. Verify an armed fire pauses during scenes or knockout recovery. These checks are distinct from the direct damage fixture.
