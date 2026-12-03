# Rare podcast items

Three optional pickups appear once per selected chapter. They activate on contact and show a pixel-font countdown. No inventory-selection binding is added. They do not grant weapons, ammunition, invulnerability or damage against other actors.

## Source evidence

These are actual objects mentioned in the local transcripts. The magical powers are new game interpretations.

| Object | Local source | Short quotation | Game interpretation |
| --- | --- | --- | --- |
| Aviator shades | `reference/transcripts/first pass/April 21st VranChat II.txt`, line 71, 38:22 | "she's wearing a pilot sunglasses" | Lift above the floor for 18 seconds. Hold the existing Jump control to rise and release it to settle. |
| Sunglasses, corroborating mention | `reference/transcripts/Vranak + Punany (2020-08-06, YouTube captions).txt`, lines 561-562, 29:04-29:08 | "the sunglasses dude you'll be lifting / iron" | The transcript discusses lifting iron, not actual levitation. |
| French-press coffee | `reference/transcripts/Lexie podcast with Vran.txt`, line 639, 51:06 | "my new French press technique for making coffee" | Thirty per cent faster movement for 20 seconds. |
| Reviving tea | `reference/transcripts/April 21st VranChat II.txt`, line 46, 29:14 | "This tea is actually reviving me pretty well." | One health per second for 20 seconds, capped at 100. |

## Placement and progression

The handler places coffee at MAP02 (70,1370), tea at MAP03 (-400,300) and shades at MAP06 (80,1800). Each coordinate is an existing walkable snack location in the current packaged map: DoomEdNum 31126, 31342 and 31024 respectively. The ordinary snack remains. There are three rare pickups across twelve chapters, with no random respawn. Loading a save does not recreate a consumed pickup.

Levitation is capped at 48 map units above the floor at activation, with ceiling checks. It does not grant noclip, flight flags or passage through closed doors. Releasing Jump causes a slow descent. The effect does not act while a dialogue scene is open or when submerged. All three powers are destroyed on map travel. The movement bonus uses the native inventory speed-factor hook so it does not overwrite other scripts' speed state.

## Artwork

The new `art/raw/RARE_AVIATOR_SHADES.png` is used without modifying the raw file. Tea and coffee reuse full-size cuts from `art/sprites/ITEMS_FOOD2`. The builder removes only faint alpha pixels in memory, fits each drawing to a declared sprite canvas and writes its anchor. Standard and 1.5-times counterparts render independently from the sources.

The inspected `art-review.png` shows all three at three times their standard size. Standard dimensions are 56 by 28, 32 by 40 and 40 by 32. Hires dimensions are 84 by 42, 48 by 60 and 60 by 48.

## Verification still needed

Root owns engine compilation and the exclusive muted browser. After integration, verify all three ordinary map placements and pickups. Confirm the countdown reaches zero, the speed returns to normal and the tea never raises health above 100. Hold and release Jump with shades, test their height ceiling and confirm a locked door remains blocking. Save after taking one, load and check it does not reappear. Change map while a power is active and confirm it is removed. No runtime success is claimed by this source/artwork handoff.
