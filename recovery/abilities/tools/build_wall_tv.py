"""The Parliament exit's small wall-mounted CRT, from its preserved raw drawing."""
from pathlib import Path
from PIL import Image

def render(root, scale=1):
    im = Image.open(Path(root)/'art/raw/CRT_WALL_BRACKET.png').convert('RGBA')
    im.putalpha(im.getchannel('A').point(lambda a: 0 if a < 12 else a))
    box = im.getchannel('A').getbbox()
    if not box: raise ValueError('Empty CRT drawing')
    im = im.crop(box)
    target = (round(96*scale), round(72*scale))
    factor = min(target[0]/im.width,target[1]/im.height)
    im = im.resize((max(1,round(im.width*factor)),max(1,round(im.height*factor))),Image.Resampling.LANCZOS)
    result = Image.new('RGBA',target)
    result.alpha_composite(im,((target[0]-im.width)//2,target[1]-im.height))
    return result

def build(B):
    B.write(str(Path(B.MOD)/'sprites/KTWMA0.png'),B.png_bytes(render(B.ROOT),(48,72)))

def install_hires(mod,scale=1.5):
    mod = Path(mod).resolve()
    out = mod/'hires';out.mkdir(exist_ok=True)
    for suffix in ('.png','.webp','.jpg','.jpeg'):
        old=out/('KTWMA0'+suffix)
        if old.is_file():old.unlink()
    render(mod.parent,scale).save(out/'KTWMA0.webp',format='WEBP',lossless=True)
    return 1
