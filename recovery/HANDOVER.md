# VRANQUEST handover

The active checkpoint branch is `checkpoints/december-game-repairs`. The working project is `C:\Users\User\Desktop\Vranak`. The website checkout is `site_publish`. Check the latest commit when resuming. Follow the project instructions in `AGENTS.md`.

## Current build

The normal-resolution integrated game is `vranak_repair3`. All seven feature lanes, dev27 to dev29 and dev31 to dev34, are merged. The classic beam and paws pages are restored. The Quebec form, ski and adviser’s desk changes are included. Both house visits have the furnished garage. The latest full rebuild, `vranak_release`, adds the dev26 optional high-resolution walls and flats, leaving standard graphics selected by default. The 101 high-resolution wall and floor sources passed size, checksum and alignment verification.

## Verified

All twelve chapters and the practice arena started with short and held mouse inputs. The title menu opened the first chapter. Both house garages showed the workbench, cabinet, cable drum, crates and sectional door. All named map surfaces and static cutscene stills resolved. The adviser’s desk returned six correct decisions to the campaign. The Notary floor pickup, Quebec resignation, both Ottawa beam targets, hotline call, night bus and ski-to-MAP04 routes were exercised. Detailed results are in `recovery/browser-verification.md`. A continuous human playthrough remains unverified.

## Local release and GitHub status

The installed website release is local commit `68847d2fcb29a37a97f38fa8ddda956f093cbd40` on `release/dec-game-fixes` in `site_publish`. The four packages in the checkout match the local game installation. See [release-manifest.txt](release-manifest.txt) for their sizes and SHA-256 checksums. The standard site opened MAP01 from the title menu and ran for 1,808 frames. The optional sharper graphics loaded on the return visit to the garage in MAP04 and ran for 2,428 frames. Both runs accepted short and held clicks. The packaged audit found 7,365 entries, zero unresolved map surfaces and zero missing static cutscene pictures.

The public website branch was last verified at `6626ea59d338e7fd72a0e97d9c5e3c6ec538ce9a`. This branch carries source, artwork and verification checkpoints. The complete release package is awaiting explicit publication approval after automatic review declined its upload. When resuming, verify the local release against the manifest, check the public branch and confirm publication approval before transferring the release packages. Push a checkpoint after each tested repair and update this handover. Local logs and screenshots are in `build/takeover_20261203`.

## Jake’s hotline soundboard artwork

The December drawing manifests contain 59 required pictures. All 59 were present. The other three entries are backup Hopkins stills and the three originals were already drawn. The earlier Jake sheet had empty hands. The new `recovery/art/raw/JAKE_SOUNDBOARD_PRESS.png` shows Jake operating the soundboard from eight angles. Copy it to `art/raw/JAKE_SOUNDBOARD_PRESS.png` when restoring this checkpoint.

The 1536 × 1024 sheet passed a PNG readback. Each of the eight cells has a pure `#FF00FF` border and the keyed poses were inspected at the builder’s 112-pixel sprite height. The local package audit passed for 7,365 entries with all static cutscene pictures and map surfaces resolved. This is a source artwork checkpoint. The next integration step is to use the new pose for the hotline soundboard action and test it during a call. Keep the existing shout pose for Jake’s other actions.
