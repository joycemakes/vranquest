"""Install campaign drawings last, preserving existing world sizes and anchors."""
from pathlib import Path
from io import BytesIO
import math
import struct
from PIL import Image

PROPS = {
    'FOBKA0': ('QUEST_KEYFOB_DRAWN', None),
    'NOTBA0': ('QUEST_BAGNOTE_DRAWN', None),
    'TOWLA0': ('QUEST_TOWEL_DRAWN', 'left'),
    'TOWLB0': ('QUEST_TOWEL_DRAWN', 'right'),
    'D7PIA0': ('PIPE_STATES_DRAWN_V2', 'top'),
    'D7PIB0': ('PIPE_STATES_DRAWN_V2', 'bottom'),
}
SURFACES = {name: name for name in (
    'VDOOR', 'VMARQ', 'VCANS', 'VSHELF', 'VCLAW', 'VHDOOR',
    'VWINDOW', 'VWNDOWB', 'P4SHELF', 'P6OAKD', 'P6WINDW', 'P6DESKF', 'P6PARAP')}
SURFACES.update(P4HDOOR='VHDOOR', P4WIND='VWINDOW')

def anchor(path):
    data = Path(path).read_bytes()
    pos = 8
    while pos + 12 <= len(data):
        length = struct.unpack('>I', data[pos:pos+4])[0]
        if data[pos+4:pos+8] == b'grAb':
            return struct.unpack('>ii', data[pos+8:pos+16])
        pos += length + 12
    return None

def source(root, sid, cell):
    im = Image.open(root/'art/raw'/(sid+'.png')).convert('RGBA')
    w, h = im.size
    boxes = {'left': (0,0,w//2,h), 'right': (w//2,0,w,h),
             'top': (0,0,w,h//2), 'bottom': (0,h//2,w,h)}
    if cell:
        im = im.crop(boxes[cell])
    bounds = im.getchannel('A').point(lambda a: 255 if a >= 16 else 0).getbbox()
    if not bounds:
        raise ValueError('Empty drawn sprite: '+sid)
    return im.crop(bounds)

def fitted(im, size):
    ratio = min(size[0]/im.width, size[1]/im.height)
    dims = tuple(max(1, int(math.floor(v*ratio+0.5))) for v in im.size)
    im = im.resize(dims, Image.Resampling.LANCZOS)
    canvas = Image.new('RGBA', size)
    canvas.alpha_composite(im, ((size[0]-im.width)//2, size[1]-im.height))
    return canvas

def rendered(root, mod, scale=1, only_props=False):
    if not 1 <= scale <= 3:
        raise ValueError('Supported scale is 1 to 3')
    for name, (sid, cell) in PROPS.items():
        path = mod/'sprites'/(name+'.png')
        size = Image.open(path).size
        target = tuple(int(math.floor(v*scale+0.5)) for v in size)
        yield 'sprites', name, fitted(source(root, sid, cell), target), anchor(path)
    if only_props:
        return
    for name, sid in SURFACES.items():
        path = mod/'textures'/(name+'.png')
        size = Image.open(path).size
        target = tuple(int(math.floor(v*scale+0.5)) for v in size)
        im = Image.open(root/'art/raw'/('TEX_DRAWN_'+sid+'.png')).convert('RGB')
        yield 'textures', name, im.resize(target, Image.Resampling.LANCZOS), anchor(path)
    yield from render_existing_wired(root, mod, scale)

def render_existing_wired(root, mod, scale=1):
    """Render 15 previously disconnected drawings from full-size registered cuts."""
    root, mod = Path(root), Path(mod)
    props = {
        'P6KPA0': ('ITEMS_HACK', 'keypad_red'),
        'P6KPB0': ('ITEMS_HACK', 'keypad_green'),
        'P6DFA0': ('ITEMS_HILL', 'flag'),
        'P6TBA0': ('ITEMS_HILL', 'mace'),
        'P6TVA0': ('ITEMS_TV', 'tv'),
        'P6FSA0': ('ITEMS_AMMO', 'focus'),
        'P6FSB0': ('ITEMS_AMMO', 'focus'),
        'P6LTA0': None,
        'P3ITN0': ('ITEMS_MOODBOARD', 'board'),
        'P3PLA0': ('ITEMS_SCANDI3', 'pole'),
    }
    def cut(sid, cell):
        im = Image.open(root/'art/sprites'/sid/(cell+'.png')).convert('RGBA')
        bb = im.getchannel('A').getbbox()
        if not bb: raise ValueError('Empty registered cut: '+sid+'/'+cell)
        return im.crop(bb)
    def dimensions(path):
        return tuple(int(math.floor(v*scale+0.5)) for v in Image.open(path).size)
    for name, item in props.items():
        path = mod/'sprites'/(name+'.png')
        w, h = dimensions(path)
        if item:
            im = fitted(cut(*item), (w,h))
            if name == 'P6DFA0':
                bb = im.getchannel('A').getbbox()
                left = Image.new('RGBA', (w,h))
                left.alpha_composite(im, (-bb[0],0))
                im = left
        else:
            split = int(w*.72)
            im = Image.new('RGBA', (w,h))
            im.alpha_composite(fitted(cut('ITEMS_PODCAST','laptop'), (split,h)), (0,0))
            im.alpha_composite(fitted(cut('ITEMS_PODCAST','mic'), (w-split,h)), (split,0))
        yield 'sprites', name, im, anchor(path)
    surfaces = {
        'P6PORTR': ('textures','TEX_HILLPORTRAIT'),
        'P6DIVD': ('textures','TEX_DIVDOOR'),
        'P6SNOWF': ('flats','TEX_SNOW'),
        'P6COPRF': ('flats','TEX_COPPERROOF'),
        'VCHURCH': ('textures','TEX_CHURCHDOOR'),
    }
    for name, (sub,sid) in surfaces.items():
        path = mod/sub/(name+'.png')
        im = Image.open(root/'art/sprites'/sid/'tex.png').convert('RGB')
        # slice.py centre-crops every registered texture to a square.
        w,h = im.size; side = min(w,h)
        im = im.crop(((w-side)//2,(h-side)//2,(w-side)//2+side,(h-side)//2+side))
        yield sub, name, im.resize(dimensions(path), Image.Resampling.LANCZOS), anchor(path)

def build(B, only_props=False):
    root, mod = Path(B.ROOT), Path(B.MOD)
    made = []
    import hires15 as HR
    high = {(sub,name):im for sub,name,im,grab in rendered(root,mod,HR.SCALE,only_props)} if HR.ON else {}
    for sub, name, im, grab in rendered(root, mod, 1, only_props):
        if HR.ON and sub in HR.SUBS:
            HR.put(sub, name, high[(sub,name)], 'campaign drawing from art/raw')
        B.write(str(mod/sub/(name+'.png')), B.png_bytes(im, grab))
        made.append(name)
    if hasattr(B, 'placeholders'):
        B.placeholders[:] = [p for p in B.placeholders if p[0] not in made]
    print('Campaign drawings:', len(made), 'replacements')
    return made

def install_hires(mod, scale=1.5, root=None, only_props=False):
    mod = Path(mod).resolve()
    root = Path(root) if root else mod.parent
    out = mod/'hires'
    out.mkdir(parents=True, exist_ok=True)
    made = []
    for sub, name, im, grab in rendered(root, mod, scale, only_props):
        for suffix in ('.png', '.webp', '.jpg', '.jpeg'):
            old = out/(name+suffix)
            if old.is_file():
                old.unlink()
        im.save(out/(name+'.webp'), format='WEBP', lossless=True, method=4)
        made.append(name)
    return len(made)
