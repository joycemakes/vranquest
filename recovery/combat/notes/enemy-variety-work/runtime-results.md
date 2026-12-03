# Enemy runtime results

Candidate vranak_combat compiled after three syntax/API corrections. Hash 82acd0a6b6206156e3baf028381abca5382274a75a93f91550aedf152e0452dc was used for the final planted-charge run.

All four movement and attack variants passed live-engine checks: flanking, jumping, throwing a charge and planting a charge.

Flanking and jumping ran in the real engine. The footprint and blue jump-chevron warnings were visually inspected. The translator launched after the warning. The thrown charge used the drawn violet orb and expired after its logged 126-tic fuse. A separate planted-charge run passed both spawn and expiry assertions. Screenshots show the charge remaining at the planting point while its owner walks away. No VM errors occurred during these mechanics.

The first disarm aiming attempts were inconclusive due to test input: an unsupported console pitch command, pointer movement changing aim and F opening the Feats menu. No disarm success is claimed. A separate test-only mode5 patch now supplies a stationary real charge and holds the camera on it; actual pistol firing remains required. enemy-disarm-aimed.mjs is prepared for the next available exclusive browser slot.

Evidence: combat-enemies-engine.log and its warning/motion screenshots, plus combat-plant-engine.log and combat-plant-warning-4.jpg / combat-plant-motion-4.jpg. Test profiles remain local and are not release assets.

The mode5 fixture is integrated in candidate 4e080024a4e00e3443792b4e776411509f0e98c41163f2e2374a976b71229e9c. Its API review found no new issue: atan2 uses the existing engine degree convention, positive pitch looks down, the aim point is inside the charge hitbox and the 175-tic camera hold is bounded. It cannot run outside DPARENA or without the explicit test event. Runtime disarm remains pending the browser handover.
