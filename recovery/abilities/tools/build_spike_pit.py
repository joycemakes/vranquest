"""Drawn pit floor. Hook build(B) into build_pk3 and install_hires(MOD) before zip."""
from pathlib import Path
import io
from PIL import Image

def render(root, scale=1):
    source = Path(root) / 'art/raw/SPIKE_PIT.png'
    if not source.is_file():
        raise FileNotFoundError(f'Drawn spike pit source required: {source}')
    with Image.open(source) as im:
        return im.convert('RGB').resize((round(128 * scale), round(128 * scale)), Image.Resampling.LANCZOS)

def build(B, scale=1):
    im = render(Path(B.MOD).parent, scale)
    dest = Path(B.MOD) / 'flats/P6SPIKES.png'
    dest.parent.mkdir(parents=True, exist_ok=True)
    im.save(dest)
    return ['flats/P6SPIKES.png']

def install_hires(mod, scale=1.5):
    mod = Path(mod)
    dest = mod / 'hires/P6SPIKES.webp'
    dest.parent.mkdir(parents=True, exist_ok=True)
    render(mod.parent, scale).save(dest, 'WEBP', lossless=True)
    return ['hires/P6SPIKES.webp']
