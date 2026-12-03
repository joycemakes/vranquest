"""Prepare the two house garages from the drawn masters and existing prop sheets."""

from pathlib import Path

import numpy as np
from PIL import Image


def build(B):
    game = Path(B.GAME)
    raw = game.parent / 'raw'
    mod = Path(B.MOD)
    with Image.open(raw / 'GARAGE_SURFACES.png') as source:
        surfaces = source.convert('RGB')
    middle = surfaces.width // 2
    for name, left, right in [('P4GARWL', 0, middle), ('P4GDOOR', middle, surfaces.width)]:
        tile = surfaces.crop((left, 0, right, surfaces.height)).resize((128, 128), Image.Resampling.BOX)
        B.write(str(mod / 'textures' / (name + '.png')), B.png_bytes(tile))

    with Image.open(raw / 'GARAGE_FURNITURE.png') as source:
        pixels = np.array(source.convert('RGBA'))
    red, green, blue = pixels[:, :, :3].astype(np.int16).transpose(2, 0, 1)
    pixels[(red - green > 55) & (blue - green > 55), 3] = 0
    furniture = Image.fromarray(pixels)
    # The separate drawings meet at the empty gutter two thirds across the master.
    split = 2 * furniture.width // 3
    bench = furniture.crop((0, 0, split, furniture.height))
    cabinet = furniture.crop((split, 0, furniture.width, furniture.height))
    for frame, picture, height in [('A', game / 'ITEMS_CRATES' / 'crates3.png', 62),
                                   ('B', bench, 62), ('C', cabinet, 62),
                                   ('D', game / 'ITEMS_REPAIR' / 'cabledrum.png', 59)]:
        if isinstance(picture, Path):
            with Image.open(picture) as source:
                picture = source.convert('RGBA')
        picture = picture.crop(picture.getchannel('A').getbbox())
        picture = picture.resize((round(picture.width * height / picture.height), height), Image.Resampling.LANCZOS)
        B.write(str(mod / 'sprites' / ('P4CT' + frame + '0.png')), B.png_bytes(picture, B.anchor('items', picture)))
