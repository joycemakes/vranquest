# Secret rewards

Ready for integration. All files remain isolated. No production source, web file or archive was changed. No browser or paid image/voice generation was used.

Copy the six `mod/` files into matching production paths, include `zscript/vrk_secret_rewards.zs` near the end of `mod/zscript.zs` and include `mapinfo.secret_rewards` in the build's MAPINFO aggregation. The four PNG sprites have transparent corners and bottom-centre grAb origins. Rebuild them with `python -I build/takeover_20261203/secret-rewards-work/tools/build_secret_icons.py`.

The event handler is `VrkSecretRewards`. Root owns the web `VRKPRISM 0/1` listener. `1` is emitted every 35 UI tics while spectacles are equipped in active gameplay; `0` is emitted when disabled or outside active gameplay. Saved inventory carries the equip flag. The renderer must expire a stale active heartbeat and preserve the central aim area, top text and bottom HUD.

| Class | Activation | Effect | Recharge |
| --- | --- | --- | --- |
| VrkPrismSpectacles | Inventory Enter toggles | Mirrored peripheral view through root's web renderer | None |
| VrkMoonstepBoots | Inventory Enter from dry floor | One bounded jump, gentle descent and falling-damage protection during the flight | 12s |
| VrkPocketThunderclap | Inventory Enter arms/disarms | Next eligible melee strike pushes up to eight ordinary foes, no extra damage | 30s after firing |
| VrkMercyBell | Inventory Enter rings/cancels | Four-second truce for up to twelve ordinary nearby foes, cancelled by attacking | 40s |

Existing `keyconf.utility` supplies `[`, `]` and Enter. Reusable Use callbacks perform their action then return false, retaining the permanent single item. Saves retain cooldowns. Boots do not change gravity flags or player collision. Their maximum rise is 64 units and their landing assistance ends within five seconds. Truce markers do not modify the existing stun, freeze or allegiance fields. Both combat rewards exclude bosses through the existing ordinary-foe predicate.

Story agent marker contract is implemented by the handler. VrkSpot args[0] 1701–1704 spawn the respective reward at the marker floor. Values 1711–1714 spawn an invisible once-per-save proximity clue, selecting text by args[1] 0–3. Existing owned rewards are not spawned again on a fresh chapter visit. Pickup and activation explanations use the existing four-second ShowLook box without voice playback.

Static checks: four icon files built successfully, transparent corners verified and the contact sheet visually inspected. Existing source confirms the used inventory, event, damage and input APIs. Engine compilation and a short smoke check remain for root's integrated build. No broad runtime tour was performed.

Source allowlist: `mod/zscript/vrk_secret_rewards.zs`, `mod/mapinfo.secret_rewards`, four `mod/sprites/*A0.png` files and the deterministic icon builder if retained as tooling. Do not copy this working folder wholesale.
