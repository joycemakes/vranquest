"""Drawn warnings and timed arcane charges for existing enemy special moves."""
from pathlib import Path
from PIL import Image

def frames(root,scale=1):
    root=Path(root)
    for sid,count,prefix,size in [('ENEMY_TACTIC_ICONS',4,'EVTW',(40,40)),('ENEMY_ARCANE_CHARGE',2,'EVBM',(32,28))]:
        sheet=Image.open(root/'art/raw'/(sid+'.png')).convert('RGBA')
        sheet.putalpha(sheet.getchannel('A').point(lambda a:0 if a<12 else a))
        for index in range(count):
            image=sheet.crop((round(sheet.width*index/count),0,round(sheet.width*(index+1)/count),sheet.height))
            bb=image.getchannel('A').getbbox()
            if not bb:raise ValueError('Empty tactic art '+sid+str(index))
            image=image.crop(bb)
            target=tuple(round(v*scale) for v in size)
            factor=min(target[0]/image.width,target[1]/image.height)
            image=image.resize(tuple(max(1,round(v*factor)) for v in image.size),Image.Resampling.LANCZOS)
            canvas=Image.new('RGBA',target)
            canvas.alpha_composite(image,((target[0]-image.width)//2,target[1]-image.height))
            yield prefix+chr(65+index)+'0',canvas,(size[0]//2,size[1])

def build(B):
    for name,image,grab in frames(B.ROOT):
        B.write(str(Path(B.MOD)/'sprites'/(name+'.png')),B.png_bytes(image,grab))

def install_hires(mod,scale=1.5):
    mod=Path(mod).resolve();out=mod/'hires';out.mkdir(exist_ok=True)
    count=0
    for name,image,grab in frames(mod.parent,scale):
        for suffix in ('.png','.webp','.jpg','.jpeg'):
            old=out/(name+suffix)
            if old.is_file():old.unlink()
        image.save(out/(name+'.webp'),format='WEBP',lossless=True)
        count+=1
    return count
