# Carry and ending runtime

Candidate ef2741f7ad95e3c005adb83153afe5b897cbec7635e2c82185d4186341cf0fbc. Same preserved real-fight profile test-profile-cwgyst. Prior candidate backup was explicitly extracted from its IndexedDB save namespace before normal console load; no gameplay state was edited.

PASS: actual E scruff pickup,42-unit physical tether, save pmheld and load pmheld retained grip. printinv showed VrkJakeCallState and no VrkJakePhone before and after load. Player remained17HP and PM1HP. Collision at side arch stopped body and released grip when separation exceeded128, then actual return/re-grip recovered without teleportation. Centre-of-arch route carried body to east window. Save pmwindow is held at player1583.9,1324.6 and PM1625.8,1324.3.

PASS: E produced physical throw, real fall and alive landing at1745.8,1324.3,-256 with1HP. Stage35 advanced36, victory card displayed, actual E skip completed credits, stage33 and vrk_done MAP07,MAP08 persisted. Title screen returned. No VM errors.

Visual repairs required and already reported to root: duplicate world PM plus foreground scruff while first-person held; window sill obscures most of landed body at current4-unit east throw speed; generated victory image lasts only70tics before black completion card. Root owns these repairs. Corrected civilian alpha is clean.

Evidence screenshots pm-carry-final-actual-scruff-grip.jpg, held-save-restored.jpg, real-window-throw-flight.jpg, alive-courtyard-landing.jpg, victory-card-readable.jpg and credits-completion.jpg. Engine log pm-carry-final-engine.log. Browser closed after test.

New-build saved backup namespace: gzdoom-savestate|vranak_routesfinal.pk3:34338694:bc07dfc9|vranak_routesfinal_art.pk3:57084587:337ab11f|vranak_routesfinal_gfx.pk3:68283729:211d46c5. Preserve this for next candidate visual retest from pmheld or pmwindow.
