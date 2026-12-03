"""Register new drawn idle frames, casting hands and the Arsenal portrait."""
from pathlib import Path
from PIL import Image

def cells(root, name, cols, rows):
    im=Image.open(Path(root)/'art/raw'/(name+'.png')).convert('RGBA')
    for row in range(rows):
        for col in range(cols):
            cell=im.crop((col*im.width//cols,row*im.height//rows,(col+1)*im.width//cols,(row+1)*im.height//rows))
            # Discard near-transparent generator fringe in rendered copies only.
            cell.putalpha(cell.getchannel('A').point(lambda a: 0 if a < 12 else a))
            yield cell

def render(root, scale=1):
    for sid,letter in [('IDLE_WATCH','W'),('IDLE_NOSE','N'),('IDLE_PUSHUP','P')]:
        for i,cell in enumerate(cells(root,sid,3,2)):
            size=(round(480*scale),round(320*scale)); box=(round(320*scale),round(320*scale))
            cell.thumbnail(box,Image.Resampling.LANCZOS)
            out=Image.new('RGBA',size);out.alpha_composite(cell,((size[0]-cell.width)//2,size[1]-cell.height))
            yield 'graphics',f'IDLE{letter}{i}',out,None
    for i,cell in enumerate(cells(root,'LIGHTNING_HANDS',2,2)):
        cell=cell.resize((round(320*scale),round(200*scale)),Image.Resampling.LANCZOS)
        yield 'sprites','DPLH'+chr(65+i)+'0',cell,(0,32)
    portrait=Image.open(Path(root)/'art/raw/VRAN_SITH_LORD.png').convert('RGB')
    portrait.thumbnail((round(600*scale),round(400*scale)),Image.Resampling.LANCZOS)
    yield 'graphics','SITHVRAN',portrait,None

def build(B):
    for sub,name,im,grab in render(B.ROOT):
        B.write(str(Path(B.MOD)/sub/(name+'.png')),B.png_bytes(im,grab))
    print('Ability artwork: 18 idle frames, 4 lightning hands and Sith Vran portrait')

def install_hires(mod,scale=1.5):
    mod=Path(mod);out=mod/'hires';out.mkdir(exist_ok=True)
    count=0
    for sub,name,im,grab in render(mod.parent,scale):
        im.save(out/(name+'.webp'),format='WEBP',lossless=True);count+=1
    return count
