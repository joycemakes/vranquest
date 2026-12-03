"""Slice the four drawn 2x2 finishing sheets without modifying their sources."""
from pathlib import Path
from PIL import Image
import numpy as np

SHEETS = (
    ('FINISH_FISTS.png', 'FNFST'),
    ('FINISH_BLADE.png', 'FNBLD'),
    ('FINISH_GUN.png', 'FNGUN'),
    ('FINISH_STAFF.png', 'FNSTF'),
)

def rendered(root, scale=1):
    size = (round(320 * scale), round(200 * scale))
    for filename, prefix in SHEETS:
        source = Path(root) / 'art/raw' / filename
        with Image.open(source) as src:
            pixels = np.array(src.convert('RGBA'))
        pixels[pixels[:, :, 3] < 8] = 0
        pixels[:, :, 3][pixels[:, :, 3] >= 248] = 255
        sheet = Image.fromarray(pixels)
        width, height = sheet.size
        # Retain each full cell so windup and impact keep their relative scale.
        for frame in range(4):
            col, row = frame % 2, frame // 2
            cell = sheet.crop((round(col * width / 2), round(row * height / 2),
                               round((col + 1) * width / 2), round((row + 1) * height / 2)))
            ratio = min(size[0] / cell.width, size[1] / cell.height)
            fitted = cell.resize((round(cell.width * ratio), round(cell.height * ratio)), Image.Resampling.LANCZOS)
            canvas = Image.new('RGBA', size)
            canvas.alpha_composite(fitted, ((size[0] - fitted.width) // 2, size[1] - fitted.height))
            yield prefix + chr(65 + frame), canvas

def build(B, scale=1):
    mod = Path(B.MOD)
    dest = mod / 'graphics'
    dest.mkdir(parents=True, exist_ok=True)
    names = []
    for name, im in rendered(mod.parent, scale):
        im.save(dest / (name + '.png'))
        names.append('graphics/' + name + '.png')
    return names

def install_hires(mod, scale=1.5):
    mod = Path(mod)
    dest = mod / 'hires'
    dest.mkdir(parents=True, exist_ok=True)
    names = []
    for name, im in rendered(mod.parent, scale):
        im.save(dest / (name + '.webp'), 'WEBP', lossless=True)
        names.append('hires/' + name + '.webp')
    return names
