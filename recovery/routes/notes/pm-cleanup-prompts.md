# Transparent sprite cleanup

Built-in image-generation edits, preserving the original raw sheets. Production now uses PM_CIVILIAN_CLEAN.png and PM_SCRUFF_CLEAN.png. Background samples have zero alpha; original sheets remain unchanged.

## pmCivilianClean

Remove the entire pale grey/white background and ALL translucent haze from this eight-sprite sheet. Preserve exactly the eight characters, faces, clothing, poses, grid and sizes. Every pixel outside the character silhouettes must have ALPHA ZERO: true fully transparent empty background, no mist, shadow, glow or coloured rectangle. Characters remain fully opaque. Do not draw a background or checkerboard. This is a technical game sprite cutout cleanup, no creative changes.

## pmScruffClean

Technical transparent sprite cleanup. Remove ALL pale grey/white background and translucent haze from this four-cell first-person scruff-grab animation. Preserve exactly the same hand gripping the back of the shirt collar, four man poses, clothing, faces, size and2x2layout. Outside actual person/hand/robe silhouettes every pixel must be fully transparent ALPHA ZERO. No fog, gradient, shadows, glow or coloured panel. The foreground characters and hand must be fully opaque. Do not add a checkerboard. No creative changes, only clean accurate cutout transparency.
