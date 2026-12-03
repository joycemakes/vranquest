# Toronto final artwork tour

Run only when the exclusive muted Preview slot is free:

```powershell
node build/takeover_20261203/toronto-art/toronto-tour.mjs final-toronto vranak_finalart
```

The driver runs 150 seconds of active scenes plus boot and a hires reload. It checks runtime errors and camera markers. View the resulting JPEGs to judge appearance; marker success alone does not establish visual quality.

- Skyline: scene 40 plays the real Toronto opening, with screenshots about twice a second during its first ten seconds.
- Standard: scene 20 keeps scripted combat idle. D34 cameras capture changed art for 60 seconds.
- Hires: reloads the same candidate with hires=1 and repeats the cameras for 60 seconds.

Camera screenshot suffixes:

| Marker | View |
| --- | --- |
| put1 | Street magazine rack |
| put2 | Lobby sushi vending machine |
| put3 | Lobby keypad |
| put4 | Newsroom |
| put5 | Accounts cubicles |
| put6 | Accounts vending machine |
| put7 | Editor office and masthead |
| put8 | Editor desk |
| put9 | Roof sign |

The first camera is duplicated to accommodate D34's startup delay. Real short and held mouse input occurs after the camera sequence. Output images and the combined engine log are written beside this driver. The tour does not modify game source, publish or run collapse encounters. New collapse artwork already has a separately inspected contact sheet.

## Executed result

2026-12-03: `vranak_finalart` tour passed with exit code 0, 214 seconds from the first scene start through the final scene and four real short/held clicks. All required D34 markers appeared in standard and hires modes. No script errors, fatal errors, VM aborts or page errors were observed. The engine log confirms `vranak_finalart_hires.pk3` loaded for the second pass.

Visually inspected `final-toronto-skyline-0.jpg`: the drawn skyline appears full-screen. Inspected standard put1 through put5 and put7 through put9: magazine stand, sushi vending machine, keypad, newsroom desks, cubicles, Editor office and roof masthead render as drawn assets. Inspected hires put1, put2, put5 and put8: the same objects remain correctly sized and positioned, without stale labelled stand-ins.

A map alignment limitation is visible: the newsroom panorama repeats in wall bands and the rooftop skyline repeats across tall walls. These are texture mapping details, not missing asset fallbacks. They were reported to the parent builder.

Evidence is retained beside this document as `final-toronto-*.jpg` and `final-toronto-engine.log`. The muted Preview process closed and the exclusive browser slot was released to the parent for the public release smoke test.
