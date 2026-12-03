"""Three rare pickups from existing drawings and the separate aviator artwork."""
from pathlib import Path
from PIL import Image
import math

def render(root, scale=1):
    root = Path(root)
    sources = {
        'RRGLA0': (root/'art/raw/RARE_AVIATOR_SHADES.png', (56,28)),
        'RRCFA0': (root/'art/sprites/ITEMS_FOOD2/coffee.png', (32,40)),
        'RRTEA0': (root/'art/sprites/ITEMS_FOOD2/tea.png', (40,32)),
    }
    for name,(path,logical) in sources.items():
        im = Image.open(path).convert('RGBA')
        alpha = im.getchannel('A')
        im.putalpha(alpha.point(lambda a: 0 if a < 12 else a))
        bb = im.getchannel('A').getbbox()
        if not bb: raise ValueError('Empty rare pickup: '+str(path))
        im = im.crop(bb)
        size = tuple(int(math.floor(v*scale+.5)) for v in logical)
        ratio = min(size[0]/im.width,size[1]/im.height)
        im = im.resize(tuple(max(1,round(v*ratio)) for v in im.size),Image.Resampling.LANCZOS)
        out = Image.new('RGBA',size)
        out.alpha_composite(im,((size[0]-im.width)//2,size[1]-im.height))
        yield name,out,(logical[0]//2,logical[1])

def build(B):
    for name,im,grab in render(B.ROOT):
        B.write(str(Path(B.MOD)/'sprites'/(name+'.png')),B.png_bytes(im,grab))
    print('Rare podcast items: 3 drawn pickups')

def install_hires(mod,scale=1.5):
    mod=Path(mod).resolve();out=mod/'hires';out.mkdir(exist_ok=True)
    for name,im,grab in render(mod.parent,scale):
        for suffix in ('.png','.webp','.jpg','.jpeg'):
            old=out/(name+suffix)
            if old.is_file():old.unlink()
        im.save(out/(name+'.webp'),format='WEBP',lossless=True)
    return 3
