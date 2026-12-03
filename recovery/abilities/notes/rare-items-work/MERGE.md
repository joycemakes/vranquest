# Rare-item integration

Copy these isolated files to the corresponding project paths:

- `mod/zscript/vrk_rare.zs`
- `mod/mapinfo.rare`
- `tools/build_rare_items.py`

Append `#include "zscript/vrk_rare.zs"` to `mod/zscript.zs`.

In `tools/build_pk3.py`, after the campaign drawing installer and before `HR.finish()`, add:

```python
import build_rare_items; build_rare_items.build(sys.modules[__name__])
```

In `tools/build_hires_pk3.py`, after the campaign hires installer and before archiving, add:

```python
import build_rare_items; print('Rare item hires:', build_rare_items.install_hires(MOD, scale))
```

The MAPINFO handler places the pickups at existing snack coordinates. Map generators and existing actor classes need no edits. The normal lump collector already includes `mapinfo.*`. No new CVars, audio or key configuration is needed. Jump uses the player's existing binding.

The three custom power classes are `PowerVrkRareLift`, `PowerVrkRareCoffee` and `PowerVrkRareTea`. The corresponding pickups are `VrkRareShades`, `VrkRareCoffee` and `VrkRareTea`. Console `summon` can create the pickups in an isolated test, followed by ordinary collection. `give` can test effect expiry independently of placement. The proposed code has not yet passed engine compilation.

Run both abort checkers and ask the root builder to compile the candidate. Test the checks in DESIGN.md before publication. Keep the new raw artwork and this source batch in the recovery checkpoint.

Compiler correction: Powerup.Type uses each full custom class name, including its Power prefix: PowerVrkRareLift, PowerVrkRareCoffee and PowerVrkRareTea.
