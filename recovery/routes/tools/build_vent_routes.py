"""Drawn optional vent entrances and first-person duct passage."""
from pathlib import Path
from PIL import Image, ImageOps

def frames(root,scale=1):
    root=Path(root); sheet=Image.open(root/'art/raw/VENT_GRILLE_DRAWN.png').convert('RGBA')
    sheet.putalpha(sheet.getchannel('A').point(lambda a:0 if a<12 else a))
    for i in range(2):
        im=sheet.crop((round(sheet.width*i/2),0,round(sheet.width*(i+1)/2),sheet.height))
        bb=im.getchannel('A').getbbox()
        if not bb:raise ValueError('Empty vent grille cell')
        im=im.crop(bb);size=(round(64*scale),round(48*scale));im.thumbnail(size,Image.Resampling.LANCZOS)
        canvas=Image.new('RGBA',size);canvas.alpha_composite(im,((size[0]-im.width)//2,size[1]-im.height))
        yield 'sprites','VENT'+chr(65+i)+'0',canvas,(32,48)
    crawl=Image.open(root/'art/raw/VENT_CRAWL_DRAWN.png').convert('RGB')
    crawl=ImageOps.fit(crawl,(round(960*scale),round(600*scale)),method=Image.Resampling.LANCZOS)
    yield 'graphics','VENTCRWL',crawl,None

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
