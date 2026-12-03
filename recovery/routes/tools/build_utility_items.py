"""Render utility items and their ITEMS plates directly from preserved drawn sources."""
from pathlib import Path
from PIL import Image
SPECS=[('POCKET_DECOY','DCRDA0',(40,32),'UTDCRD',24),('INSULATED_GLOVES','INSGA0',(40,36),'UTINSG',25),('BACKSTAGE_PASS','BKPSA0',(32,40),'UTBKPS',26)]
def fit(im,size):
    copy=im.copy();copy.thumbnail(size,Image.Resampling.LANCZOS)
    out=Image.new('RGBA',size);out.alpha_composite(copy,((size[0]-copy.width)//2,(size[1]-copy.height)//2));return out

def frames(root,scale=1):
    for raw,name,size,plate,index in SPECS:
        im=Image.open(Path(root)/'art/raw'/(raw+'.png')).convert('RGBA')
        im.putalpha(im.getchannel('A').point(lambda a:0 if a<12 else a))
        bb=im.getchannel('A').getbbox()
        if not bb:raise ValueError('Empty utility source '+raw)
        im=im.crop(bb)
        yield 'sprites',name,fit(im,tuple(round(v*scale) for v in size)),(size[0]//2,size[1])
        yield 'graphics',plate,fit(im,(round(480*scale),round(320*scale))),None
        yield 'graphics','HZI'+str(index),fit(im,(round(48*scale),round(48*scale))),None

def build(B):
    for folder,name,im,grab in frames(B.ROOT):B.write(str(Path(B.MOD)/folder/(name+'.png')),B.png_bytes(im,grab))

def install_hires(mod,scale=1.5):
    mod=Path(mod).resolve();out=mod/'hires';out.mkdir(exist_ok=True)
    count=0
    for folder,name,im,grab in frames(mod.parent,scale):
        for suffix in ('.png','.webp','.jpg','.jpeg'):
            old=out/(name+suffix)
            if old.is_file():old.unlink()
        im.save(out/(name+'.webp'),format='WEBP',lossless=True);count+=1
    return count
