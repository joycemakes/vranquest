# VRANQUEST recovery handover, 3 December 2026

## Published release

Main is verified at `da3d8941d09737c333cefae408bc2c1a09e3d504`. The four public game archives match `recovery/fullpage/release-manifest.txt` exactly. This release contains the completed original A-F integration, one-word cheats VRANGOD and VRANWORLD, the 95-entry drawn artwork pass, weapon/disarm flinch and final caption/tally repairs. The bottom controls strip is removed, the canvas fills the page and a generated Shift + F11 prompt appears in MAP01. A persistent full-screen button uses the browser Fullscreen API.

The Toronto tour passed 214 seconds with real short/held input in standard and hires modes. Full-page regression passed 125 seconds at 1152x720, 800x900 and 1280x720. First-level hint, dismissal, session persistence and keyboard dispatch passed. Tally screenshots at 1152x720 and 800x600 show all values with margins and one time. Offscreen WebView and headless Chrome deny native fullscreen even on an independent minimal page; state-transition tests used an instrumented adapter. Native visible-browser fullscreen has not been observed. A continuous human campaign playthrough has not been performed.

Prior public campaign checks passed the Quebec ticket machine, resignation, waiting-room clearance, both sprinklers, wizard beam target and complete ski chase to MAP04. All twelve chapters have passed startup checks. The ordinary public URL smoke check for da3d894 remains to be completed.

## Published ability and repair release

The ability candidate includes all eight illustrated controls, Tab automap removal, three rare items, idle hand animations, telekinesis, Force Lightning and the Sith portrait. All 17 Arsenal explanations are updated. The phone ally-calling system is removed, including old-save cleanup. Five Rikki/Lexie comparison lines were rewritten and their old recordings suppressed.

The Parliament office TV is now a small non-solid wall-mounted CRT above and left of the west doorway. A 149-second focused engine regression passed actual collision-based movement from office to lawn without E, telekinetic body-to-body damage, physical knockback into a spike pit and corrected boss spawn placement. Earlier tests passed held lightning health drain stopping at 1, wizard pit phase progression and player pit rescue. Both abort checkers report zero hits.

Enemy food and ammunition retain 50% of prior drop chances on skills 0-2, 35% on skill 3 and 20% on skill 4. Native drop quantity and toss semantics are preserved. Placed supplies and first weapons are unaffected. Probability checks pass and the native helper compiles with explicit play scope.

UI tests passed all seven automatic first-level prompts and the manual Breathe card, all 17 revealed Arsenal pages and all three idle animations with cancellation and restored view height. Rare levitation reached 48 units and returned to floor; tea healed actual health 60 upwards; all power timers expire. A 14% black sunglasses tint required Super.InitEffect() in the custom power. The final tint retest passed: active world pixels darken by 14% and expired pixels match the original exactly. CRT art placement and the clear door were visually confirmed. Candidate main SHA is 911cda86c5961dfd88aa9cd29b3471585c2fbb2bcd20bd8b83e107a3d6906295.

## Newly requested combat expansion

The user now requests flanking, jumping, planted and thrown attacks using existing enemies, weapon-specific K finishers, Brutality/Sadism/Mercy scores and achievements. These are being developed in isolated agent patches under enemy-variety-work, finisher-work and minigame-audit/achievement-work. They are integrated in mod and tools, with vranak_combat candidate archives. They are not published. Compilation repairs are in progress. Generated warning icons, arcane charge art, four finisher sheets, twelve achievement badges and a K tutorial card are saved in art/raw. Raw sources remain untouched. Combat-art-prompts.md records built-in image tool prompts.

## Next steps

Main is now 3a7cd2af5faafd201416841542b95a445d0bba41, verified remotely. GitHub Pages deployment succeeded and all four public archives match abilities-manifest.txt. Ordinary public browser smoke remains. Integrate the new combat patches with explicit source allowlists and true-source standard/hires artwork. Compile, exercise real inputs and achievement persistence in one owned muted browser at a time. Checkpoint each recoverable batch and publish only after its checks pass. Never touch the user's browser or play sound. Keep credentials, voice account files and browser profiles outside the repository.
