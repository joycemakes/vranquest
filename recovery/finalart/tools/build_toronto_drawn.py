"""Wire existing drawn Toronto assets. Missing sources fail rather than drawing stand-ins."""
from pathlib import Path
from PIL import Image
from io import BytesIO
from types import SimpleNamespace
import math
import numpy as np

def clean_alpha(im):
    im=im.convert('RGBA')
    im.putalpha(im.getchannel('A').point(lambda a:0 if a<8 else a))
    return im

def down_cells(sheet):
    """Find clear gutters close to the nominal 3x2 grid, retaining whole poses."""
    sheet=clean_alpha(sheet)
    if sheet.width%3 or sheet.height%2:raise ValueError('Expected a 3x2 sheet')
    alpha=np.asarray(sheet.getchannel('A'))
    def gutter(counts,want,margin):
        choices=[i for i in range(max(1,want-margin),min(len(counts)-1,want+margin+1)) if counts[i]==0]
        if not choices:raise ValueError(f'No clear sprite gutter near {want}')
        return min(choices,key=lambda i:abs(i-want))
    middle=gutter(np.count_nonzero(alpha,axis=1),sheet.height//2,sheet.height//12)
    frames=[]
    for top,bottom in [(0,middle),(middle,sheet.height)]:
        columns=np.count_nonzero(alpha[top:bottom],axis=0)
        a=gutter(columns,sheet.width//3,sheet.width//16)
        b=gutter(columns,2*sheet.width//3,sheet.width//16)
        for left,right in [(0,a),(a,b),(b,sheet.width)]:
            frame=sheet.crop((left,top,right,bottom));bb=frame.getbbox()
            if not bb:raise ValueError('Empty collapse pose')
            frames.append(frame.crop(bb))
    return frames

# Original canvas sizes and anchors stay stable for the existing actors.
SPRITES = {
    'P5CBA0': ('ITEMS_INSPECT', 'cubicle', (96, 80)),
    'P5RAA0': ('ITEMS_TOWER2', 'mag_old', (64, 80)),
    'P5KPA0': ('ITEMS_HACK', 'keypad_red', (24, 32)),
    'P5KPB0': ('ITEMS_HACK', 'keypad_green', (24, 32)),
    'P5MGA0': ('ITEMS_TOWER2', 'mag_old', (40, 52)),
    'P5MGB0': ('ITEMS_TOWER2', 'mag_new', (40, 52)),
    'P5EVA0': ('ITEMS_MAG', 'memo', (32, 40)),
    'P5EVB0': ('ITEMS_MAG', 'expenses', (32, 40)),
    'P5EVC0': ('ITEMS_MAG', 'clipping', (32, 40)),
    'P5PQA0': ('ITEMS_TOWER2', 'slab1', (128, 48)),
    'P5PQB0': ('ITEMS_TOWER2', 'slab2', (128, 48)),
    'P5PQC0': ('ITEMS_TOWER2', 'slab3', (128, 48)),
    'P5DKA0': ('ITEMS_TOWER2', 'desk_front', (256, 72)),
    'P5MHA0': ('ITEMS_MASTHEAD', 'before', (192, 96)),
    'P5MHB0': ('ITEMS_MASTHEAD', 'after', (192, 96)),
    'P5BNA0': ('ITEMS_HILL', 'bench', (96, 40)),
    'P5BCA0': ('ITEMS_RAIL2', 'beacon_dark', (24, 24)),
    'P5BCB0': ('ITEMS_RAIL2', 'beacon_lit', (24, 24)),
}
SURFACES = {
    'P5TBRIK': ('TEX_TOBRICK', (128, 128), 'textures'),
    'P5CURB': ('TEX_SIDEWALK', (64, 16), 'textures'),
    'P5TOWER': ('TEX_LIFTGLASS', (128, 128), 'textures'),
    'P5GLASS': ('TEX_LIFTGLASS', (64, 128), 'textures'),
    'P5MARBL': ('TEX_MARBLE', (128, 128), 'textures'),
    'P5MARBF': ('TEX_MARBLEFLOOR', (64, 64), 'flats'),
    'P5NEWS': ('TEX_NEWSROOM', (128, 128), 'textures'),
    'P5NCARP': ('TEX_NEWSCARPET', (64, 64), 'flats'),
    'P5SHELF': ('TEX_ARCHIVE', (128, 128), 'textures'),
    'P5PANEL': ('TEX_WOOD', (64, 64), 'textures'),
    'P5GRAVL': ('TEX_ROOFTOP', (64, 64), 'flats'),
    'P5ASPH': ('TEX_ASPHALT', (64, 64), 'flats'),
    'P5SIDEW': ('TEX_SIDEWALK', (64, 64), 'flats'),
    'P5CEIL': ('TEX_CEIL', (64, 64), 'flats'),
    'P5SKYTO': ('TEX_DAYSKY', (512, 128), 'textures'),
}
STILLS = {'P5CSTRN':'CS_P5_TRAIN','P5CSSIL':'CS_P5_SILENCE',
          'P5CSTOR':'CS_P5_TORONTO','P5CSEDT':'CS_P5_EDITOR','P5CSPHN':'CS_P5_PHONE'}

def build(B, scale=1, require_new=True):
    root = Path(B.ROOT)
    made=[]
    if not 1 <= scale <= 3:raise ValueError('Supported asset scale is 1 to 3')
    def size_at(size):return tuple(max(1,int(math.floor(v*scale+0.5))) for v in size)
    clean=clean_alpha
    def load(sid,cell):
        path=root/'art/game'/sid/(cell+'.png')
        if not path.is_file(): raise FileNotFoundError(f'Drawn Toronto source missing: {path}')
        full=root/'art/sprites'/sid/(cell+'.png')
        im=clean(Image.open(full if full.is_file() else path))
        if full.is_file() and sid.startswith('TEX_'):
            side=min(im.size);x=(im.width-side)//2;y=(im.height-side)//2
            im=im.crop((x,y,x+side,y+side))
        return im
    def put(sub,name,im,anchor=None):
        if hasattr(B,'image_sink'):B.image_sink(sub,name,im)
        else:B.write(str(Path(B.MOD)/sub/(name+'.png')),B.png_bytes(im,anchor) if anchor else B.png_bytes(im))
        made.append(name)
    def fit(im,size,bottom=True):
        box=im.getbbox()
        if not box: raise ValueError('Empty drawn Toronto source')
        im=im.crop(box);im.thumbnail(size,Image.Resampling.LANCZOS)
        canvas=Image.new('RGBA',size)
        canvas.alpha_composite(im,((size[0]-im.width)//2,size[1]-im.height if bottom else (size[1]-im.height)//2))
        return canvas
    for name,(sid,cell,size) in SPRITES.items():
        centre=name.startswith('P5PQ')
        put('sprites',name,fit(load(sid,cell),size_at(size),not centre),(size[0]/2,size[1]/2 if centre else size[1]))
    vending=root/'art/raw/TORONTO_SUSHI_VENDING.png'
    if vending.is_file():
        put('sprites','P5VMA0',fit(clean(Image.open(vending)),size_at((64,112))),(32,112))
    elif require_new:raise FileNotFoundError(vending)
    for name,(sid,size,sub) in SURFACES.items():
        im=load(sid,'tex').convert('RGB')
        if name=='P5CURB':
            # A narrow horizontal strip keeps paving joints at the source aspect.
            im=im.crop((0,im.height//2-im.height//8,im.width,im.height//2+im.height//8))
        put(sub,name,im.resize(size_at(size),Image.Resampling.LANCZOS))
    for name,cell in [('P5MASTA','before'),('P5MASTB','after')]:
        im=load('ITEMS_MASTHEAD',cell);im=im.crop(im.getbbox())
        canvas=Image.new('RGB',size_at((512,128)),(25,24,23));im=im.resize(canvas.size,Image.Resampling.LANCZOS)
        canvas.paste(im,(0,0),im);put('textures',name,canvas)
    for name,sid in STILLS.items():
        # The full raw still preserves detail without magnifying a small game cut.
        path=root/'art/raw'/(sid+'.png')
        if not path.is_file():raise FileNotFoundError(path)
        put('graphics',name,Image.open(path).convert('RGB').resize(size_at((640,427)),Image.Resampling.LANCZOS))
    # Six equally sized cells: pain, die1..die5, in a three-column/two-row sheet.
    # Apply one scale to the whole sequence, preserving body size as it falls.
    for base,sid in [('T6CS','CHIEFSUB'),('T6CM','COMPTROLLER'),('T6WR','STAFFWRITER')]:
        path=root/'art/raw'/(sid+'_DOWN.png')
        if not path.is_file():
            if require_new:raise FileNotFoundError(path)
            continue
        sheet=clean(Image.open(path))
        if sheet.width%3 or sheet.height%2:raise ValueError(f'Expected 3x2 cells: {path}')
        frames=down_cells(sheet)
        target=size_at((124,112))
        frame_scale=min(target[0]/max(im.width for im in frames),target[1]/max(im.height for im in frames))
        for letter,im in zip('DEFGHI',frames):
            im=im.resize((max(1,round(im.width*frame_scale)),max(1,round(im.height*frame_scale))),Image.Resampling.LANCZOS)
            canvas=Image.new('RGBA',target);canvas.alpha_composite(im,((target[0]-im.width)//2,target[1]-im.height))
            put('sprites',base+letter+'0',canvas,(62,112))
    if hasattr(B,'placeholders'):B.placeholders[:]=[p for p in B.placeholders if p[0] not in made]
    if hasattr(B,'procedural'):B.procedural.append('Toronto existing drawings wired: '+', '.join(made))
    print('Toronto drawn assets:',len(made),'replacements; no generated stand-ins')
    return made

def install_hires(mod, scale=1.5):
    """After make_hires: replace stale counterparts from the real source drawings.

    GZDoom uses the normal lump's world size and offsets for hires replacements.
    Therefore these WebP counterparts intentionally carry no grAb offsets.
    """
    mod=Path(mod).resolve();root=mod.parent;out=mod/'hires';out.mkdir(parents=True,exist_ok=True)
    def save(sub,name,im):
        # Replace only this known lump's old alternate formats, never whole folders.
        for suffix in ('.png','.webp','.jpg','.jpeg'):
            old=out/(name+suffix)
            if old.is_file():old.unlink()
        im.save(out/(name+'.webp'),format='WEBP',quality=90,method=4)
    b=SimpleNamespace(ROOT=str(root),MOD=str(mod),image_sink=save)
    return len(build(b,scale=scale))
