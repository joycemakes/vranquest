"""Drawn bout sprites, phone hands, fight meter and victory card from preserved raw art."""
from pathlib import Path
from PIL import Image

def cells(root, name, cols, rows):
    im = Image.open(Path(root)/'art/raw'/(name+'.png')).convert('RGBA')
    im.putalpha(im.getchannel('A').point(lambda a: 0 if a < 12 else a))
    return [im.crop((c*im.width//cols,r*im.height//rows,(c+1)*im.width//cols,(r+1)*im.height//rows)) for r in range(rows) for c in range(cols)]

def fit(im, size, bottom=False):
    im = im.copy()
    im.thumbnail(size, Image.Resampling.LANCZOS)
    out = Image.new('RGBA', size)
    out.alpha_composite(im, ((size[0]-im.width)//2, size[1]-im.height if bottom else (size[1]-im.height)//2))
    return out

def frames(root, scale=1):
    walks = cells(root, 'PM_BOUT_WALK', 2, 2)
    for phase, raw, prefix in [(0,'PM_BOUT_NORMAL','PMBN'),(1,'PM_BOUT_BRUISED','PMBR')]:
        poses = cells(root, raw, 3, 2)
        reference = poses[0].getchannel('A').getbbox()
        ratio = 112*scale/(reference[3]-reference[1])
        for i, im in enumerate(poses + walks[phase*2:phase*2+2]):
            box = im.getchannel('A').getbbox()
            assert box, raw
            im = im.crop(box)
            own_ratio = ratio if i < 6 else 112*scale/im.height
            im = im.resize((round(im.width*own_ratio),round(im.height*own_ratio)),Image.Resampling.LANCZOS)
            canvas = Image.new('RGBA',(round(128*scale),round(120*scale)))
            assert im.width <= canvas.width and im.height <= canvas.height, (raw,i,im.size)
            canvas.alpha_composite(im,((canvas.width-im.width)//2,canvas.height-im.height))
            yield 'sprites',prefix+chr(65+i)+'0',canvas,(64,120)
    civilian = cells(root,'PM_CIVILIAN_CLEAN',4,2)
    ref = civilian[0].getchannel('A').getbbox()
    ratio = 112*scale/(ref[3]-ref[1])
    for i, im in enumerate(civilian):
        im=im.crop(im.getchannel('A').getbbox())
        im=im.resize((round(im.width*ratio),round(im.height*ratio)),Image.Resampling.LANCZOS)
        canvas=Image.new('RGBA',(round(128*scale),round(120*scale)))
        assert im.width <= canvas.width and im.height <= canvas.height, ('civilian',i,im.size)
        canvas.alpha_composite(im,((canvas.width-im.width)//2,canvas.height-im.height))
        yield 'sprites','PMCV'+chr(65+i)+'0',canvas,(64,120)
    for raw,prefix in [('PM_SCRUFF_CLEAN','PMSCRF'),('PM_SCRUFF_CIVILIAN','PMSCRC')]:
        for i,im in enumerate(cells(root,raw,2,2)):
            yield 'graphics',prefix+str(i),im.resize((round(320*scale),round(200*scale)),Image.Resampling.LANCZOS),None
    for i,im in enumerate(cells(root,'PM_LANDED_ALIVE',2,2)):
        im=im.crop(im.getchannel('A').getbbox())
        yield 'sprites',('PMLD' if i<2 else 'PMLC')+chr(65+i%2)+'0',fit(im,(round(112*scale),round(96*scale)),True),(56,96)
    for raw,prefix in [('ALLY_JAKE_CARDS','ALLYJ'),('ALLY_RIKKI_CARDS','ALLYR'),('ALLY_LEXIE_CARDS','ALLYL')]:
        for i,im in enumerate(cells(root,raw,2,1)):
            im=im.crop(im.getchannel('A').getbbox())
            yield 'graphics',prefix+str(i),fit(im,(round(160*scale),round(180*scale))),None
    phone = cells(root,'ALLY_PHONE_HANDS',2,1)
    for i, idx in enumerate([0,1,1,0]):
        yield 'sprites','JPHN'+chr(65+i)+'0',fit(phone[idx],(round(320*scale),round(200*scale)),True),(0,32)
    for name,size in [('HZJPH',(48,48)),('HZI27',(48,48)),('HZJPP',(480,320))]:
        im=phone[0]; im=im.crop(im.getchannel('A').getbbox())
        yield 'graphics',name,fit(im,tuple(round(v*scale) for v in size)),None
    meter=Image.open(Path(root)/'art/raw/PM_FIGHT_METER.png').convert('RGBA')
    meter.putalpha(meter.getchannel('A').point(lambda a:0 if a<12 else a))
    yield 'graphics','PMMETER',meter.resize((round(320*scale),round(48*scale)),Image.Resampling.LANCZOS),None
    victory=Image.open(Path(root)/'art/raw/PM_VICTORY.png').convert('RGB')
    yield 'graphics','PMVICTRY',victory.resize((round(640*scale),round(400*scale)),Image.Resampling.LANCZOS),None

def build(B):
    for folder,name,im,grab in frames(B.ROOT):
        B.write(str(Path(B.MOD)/folder/(name+'.png')), B.png_bytes(im,grab))

def install_hires(mod,scale=1.5):
    mod=Path(mod).resolve(); out=mod/'hires'; out.mkdir(exist_ok=True)
    count=0
    for folder,name,im,grab in frames(mod.parent,scale):
        im.save(out/(name+'.webp'),format='WEBP',lossless=True); count+=1
    return count
