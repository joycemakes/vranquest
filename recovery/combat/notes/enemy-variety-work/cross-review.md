# Finisher review

Target selection has a 256-object cap and excludes bosses, protected actors, friendly actors and invulnerable actors. Damage goes through normal death callbacks. The finisher owner is replacing temporary CF_TOTALLYFROZEN ownership with an input guard to avoid clearing a story scene freeze during cancellation. Failed damage will restore the prior noRaise value. Runtime compilation and interruption tests remain required.

# Achievement review

The achievement owner applied the reported 256-entry mercy scan cap, durable claim ledger, per-chapter finisher mask and exclusion of finisher damage from ordinary weapon-family scoring. Follow-up findings sent: set the chapter mask before claim deduplication so a previously spared foe later finished still invalidates Restraint, and reject the developer arena which grants all weapons even without dp_test. Current ledger conservatively merges same-class actors at identical spawn coordinates. This prevents duplicate claims but can undercount those actors.

# Enemy runtime preparation

The muted enemy-tour.mjs driver is syntax checked. It runs each of four fixtures using actual console keyboard input and captures warning, movement and recovery frames. It asserts runtime markers for flanking, jumping, throwing and planting, plus charge expiry. Aimed shooting/disarm and visual inspection remain required after root integration and exclusive browser allocation. No runtime success has been claimed.

Apply enemy-fixture-award-guard.patch and enemy-fixture-isolation.patch after enemy-variety.patch. They prevent achievement contamination and unrelated arena hordes during testing. Neither changes normal campaign encounters.
