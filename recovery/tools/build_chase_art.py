"""Crop generated Parliament chase artwork without altering the raw originals."""
from pathlib import Path
from PIL import Image, ImageDraw
import json, hashlib

ROOT = Path(__file__).resolve().parents[1]
NAMES = ['vran-run1', 'vran-run2', 'vran-jump', 'vran-slide', 'guard',
         'crate', 'barrier', 'beam', 'door']

def build(root=ROOT):
    root = Path(root)
    out = root/'web/engine/arcade/art'
    out.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(root/'art/raw/CHASE_SPRITES.png').convert('RGBA')
    # Alpha values below12 are transparent antialias noise outside the generated figures.
    # Raw source remains byte-for-byte unchanged.
    sheet.putalpha(sheet.getchannel('A').point(lambda a: 0 if a < 12 else a))
    xs = [0, round(sheet.width*421/1263), round(sheet.width*842/1263), sheet.width]
    ys = [0, round(sheet.height*415/1245), round(sheet.height*820/1245), sheet.height]
    report = {}
    review = Image.new('RGB', (840, 930), '#253039')
    draw = ImageDraw.Draw(review)
    for i, name in enumerate(NAMES):
        row, col = divmod(i, 3)
        tile = sheet.crop((xs[col], ys[row], xs[col+1], ys[row+1]))
        bounds = tile.getchannel('A').getbbox()
        assert bounds, name
        im = tile.crop(bounds)
        scale = min(320/im.height, 400/im.width)
        im = im.resize((round(im.width*scale), round(im.height*scale)), Image.Resampling.LANCZOS)
        padded = Image.new('RGBA', (im.width+8, im.height+8))
        padded.alpha_composite(im, (4,4))
        path = out/('chase-'+name+'.png')
        padded.save(path, optimize=True)
        alpha = padded.getchannel('A')
        assert all(alpha.getpixel(p) == 0 for p in [(0,0),(padded.width-1,0),(0,padded.height-1),(padded.width-1,padded.height-1)])
        report[path.name] = {'size':list(padded.size), 'alpha_corners_zero':True,
                            'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}
        thumb = padded.copy()
        thumb.thumbnail((260,270), Image.Resampling.LANCZOS)
        x,y = col*280+(280-thumb.width)//2, row*310+280-thumb.height
        review.paste(thumb,(x,y),thumb)
        draw.text((col*280+12,row*310+287),name,fill='#f4ddaa')
    hall = Image.open(root/'art/raw/CHASE_HALL.png').convert('RGB')
    hall = hall.resize((1280,720),Image.Resampling.LANCZOS)
    hallpath = out/'chase-hall.png'
    hall.save(hallpath,optimize=True)
    report[hallpath.name] = {'size':list(hall.size),'sha256':hashlib.sha256(hallpath.read_bytes()).hexdigest()}
    work = root/'build/takeover_20261203/finale-chase/art'
    work.mkdir(parents=True,exist_ok=True)
    review.save(work/'chase-art-review.png')
    (work/'chase-art-verification.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
    print('Built9 transparent sprites and1 hall backdrop; alpha and hashes verified.')

if __name__ == '__main__':
    build()
