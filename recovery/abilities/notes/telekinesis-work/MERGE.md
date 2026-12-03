# Telekinesis, Force Lightning and Chamber pits

Apply `telekinesis.patch`, then `test-include.patch` if the test include is not present. Apply `map-pits.patch` to the production MAP08 builder. Copy these new files:

- `mod/zscript/vrk_telekinesis.zs`
- `mod/zscript/vrk_tk_test.zs`
- `mod/cvarinfo.tk`
- `mod/mapinfo.tk`
- `tools/build_spike_pit.py`

Copy the isolated `mod/maps/MAP08.wad` after the existing validators passed with zero errors. It contains two recessed trenches, each 96 by 160 units and 128 units below the chamber floor. Safe central routes and all original thing placements remain.

Hook `build_spike_pit.build(B)` into the normal asset build and `install_hires(MOD)` into the hires build. The builder requires the real `art/raw/SPIKE_PIT.png` source. Isolated 128 and 192 pixel renders were inspected. Root supplies the DPLT A-D lightning hand sprites and SITHVRAN portrait separately.

The spell replacements retain their saved class names and IDs: VrkSpellWord/word/index5 becomes Telekinesis, VrkSpellBeam/beam/index1 becomes Force Lightning. Their existing damage IDs retain progression credit and the wizard clash hook. The WorldTick controller restores actor flags and state timing on interruption. The real actor remains alive while held. Only released body impacts deal telekinetic damage. Ordinary pit damage runs existing KO callbacks and staged WizardDown transitions.

Changed Jake instructions are captions until new recordings exist. `VrkTKGrip.StaleVoice` suppresses nine stale voice keys at runtime without deleting recordings. Other active source work also changes VoiceLine, so preserve both guards when integrating.

The patch modifies only the BEAM/WORD Arsenal keys. Preserve the parallel gun descriptions from the Arsenal audit. Do not copy an old full `language.hud` over the combined version.

## Validation

- MAP08 geometry, sector overlap, thing placement and step texture checks: passed, 38 sectors and 53 things.
- Spike texture 128/192 output: rendered and visually inspected.
- `powers-tour.mjs`: Node syntax check passed.
- Engine compilation and gameplay: pending root integration and exclusive browser assignment.

Do not rerun `prepare.py` against the now-integrated shared spell source. It was a one-time patch generator against the original baseline.

## Runtime tour

`node build/takeover_20261203/telekinesis-work/powers-tour.mjs final-powers CANDIDATE`

Five scenes run for 30 seconds each plus console overhead. The first uses real primary hold, release and secondary throw input. Later scenes verify Lightning's health floor, the Whip's pit KO, the Wizard's pit phase transition and player rescue. Test fixtures require tk_test greater than zero and MAP08. Normal games leave them inactive.
