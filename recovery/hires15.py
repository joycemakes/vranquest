"""dev26: the asset builders' 1.5x path (Chris, 2 December: "let's make it 1.5x").

GZDoom's hires/ folder shows a picture at the size of the lump it replaces, so a 1.5x twin of a wall or flat adds
detail without moving anything. tools/make_hires.py finds most cut pictures by pixel match, but the textures the
asset builders compose (tiled walls with posters, recoloured snow, doors drawn on a drawn wall, LANCZOS cuts) match
nothing. This module lets each builder make the twin next to its 1x picture, from the same sources:

  - a cut from a big original (art/game/<ID>/<cell>.png) is cut again from the full-size picture tools/slice.py keeps
    in art/sprites/<ID>/ (framed the same way: textures centre-cropped to a square), with the builder's own filter
    (BOX almost everywhere), at exactly 1.5 times the 1x size: resized(), crop boxes mapped with exact float boxes;
  - a composition (tiling, recolouring, crops) is composed again at 1.5x from those 1.5x sources;
  - code-drawn trim on top of art (a door on a drawn wall, a sign over a tiled wall) is NOT redrawn: overlay() takes
    the 1x pixels the trim changed and lays them, 1.5x nearest-neighbour, over the 1.5x art, so they sit exactly where
    they were; procedural layers under art (noise walls) likewise come from the 1x by nearest-neighbour (up());
  - a texture drawn purely by code gets no twin (nothing to gain) and is listed by tools/../dev26 check script.

OFF unless tools/build_pk3.py is run with --hires-src: then every call below is skipped by the `if H.ON:` guards in the
builders, so the normal build computes nothing extra, draws no extra random numbers and writes the same bytes.
ON, twins go to build/hires_src/<textures|flats>/<LUMP>.png (never into mod/) with build/hires_src/manifest.json:
for each twin the sha1 of the exact 1x bytes it belongs to. A twin is bound when its 1x lump is written (put() before
the builder's write; build_pk3.write calls wrote()); a later write of the same lump without a twin removes it. So
make_hires.py only ever uses a twin whose 1x lump in mod/ is byte for byte the one it was made with.

Sizes: every wall and flat size in the game is even, so 1.5x is a whole number (64 -> 96, 40 -> 60, 152 -> 228).
For an odd size the twin is rounded half up (75 -> 113): it still holds exactly one tile period of the texture and
GZDoom stretches it to the lump's size, so tiling stays seamless; the drawing moves by under a third of a 1x pixel.
"""
import os, io, json, math, struct, hashlib, shutil
import numpy as np
from PIL import Image

SCALE = 1.5
ON = False
OUT = None             # <root>/build/hires_src
MOD = None
ROOT = None
SUBS = ('textures', 'flats', 'patches')
SUFFIXES = ('_128', '_320x200', '_640x400')
_pending = {}          # 'sub/LUMP' -> (1.5x image, how)   waiting for the 1x write
_made = {}             # 'sub/LUMP' -> dict(sha1, size, hires, how)
_mem = {}              # 'sub/LUMP' -> the bound 1.5x image (composites read it: get())
_kinds = None
problems = []


def enable(root, mod, out):
    global ON, ROOT, MOD, OUT
    ON, ROOT, MOD, OUT = True, root, mod, out
    for sub in SUBS: shutil.rmtree(os.path.join(OUT, sub), ignore_errors=True)
    if os.path.exists(os.path.join(OUT, 'manifest.json')): os.remove(os.path.join(OUT, 'manifest.json'))
    _pending.clear(); _made.clear(); _mem.clear(); problems.clear()


def hs(n):
    """1.5 times a 1x length; odd lengths round half up (see the module notes)."""
    return int(math.floor(n * SCALE + 0.5))


def hsize(size):
    return hs(size[0]), hs(size[1])


# ---------------------------------------------------------------- sources
def kind_of(sid):
    global _kinds
    if _kinds is None:
        try: _kinds = {p['id']: p['kind'] for p in json.load(open(os.path.join(ROOT, 'art', 'ART_LIST.json'), encoding='utf-8'))}
        except Exception: _kinds = {}
    return _kinds.get(sid)


def framed(game_path):
    """The full-size picture a game-size copy (<...>/game/<ID>/<cell>.png) was cut from, framed like the copy
    (tools/slice.py centre-crops textures to a square; every other kind keeps the registered canvas), or None
    when there is no full-size cut (made in the build, a stand-in) or it does not fit the copy."""
    if not game_path: return None
    p = os.path.abspath(game_path)
    d, f = os.path.split(p); sid = os.path.basename(d); gdir = os.path.dirname(d)
    if os.path.basename(gdir).lower() != 'game' or not f.lower().endswith('.png'): return None
    base = f[:-4]
    for s in SUFFIXES:
        if base.endswith(s): base = base[:-len(s)]
    sp = os.path.join(os.path.dirname(gdir), 'sprites', sid, base + '.png')
    if not os.path.exists(sp) or not os.path.exists(p): return None
    im = Image.open(sp); im.load()
    k = kind_of(sid) or ('texture' if base == 'tex' and sid.startswith('TEX_') else None)
    if k == 'texture' and sid != 'TEX_SCREEN':
        W, H = im.size; s = min(W, H)
        im = im.crop(((W - s) // 2, (H - s) // 2, (W - s) // 2 + s, (H - s) // 2 + s))
    gw, gh = Image.open(p).size
    if abs((im.width / im.height) / (gw / gh) - 1) > 0.03:
        problems.append(f'{sid}/{base}: full-size {im.size} does not fit the game copy {gw}x{gh}'); return None
    return im


def resized(game_path, size1, resample=Image.BOX, mode='RGB', box1=None):
    """The 1.5x twin of  Image.open(game_path).convert(mode)[crop box1].resize(size1, resample)  made from the
    full-size cut: the same area (box1 in game-copy pixels, mapped exactly), the same filter, 1.5 times the size."""
    F = framed(game_path)
    if F is None: return None
    gw, gh = Image.open(game_path).size
    rx, ry = F.width / gw, F.height / gh
    box = (0, 0, F.width, F.height) if box1 is None else (box1[0] * rx, box1[1] * ry, box1[2] * rx, box1[3] * ry)
    tw, th = hsize(size1)
    if box[2] - box[0] < tw * 0.999 or box[3] - box[1] < th * 0.999:       # the full-size cut holds less than 1.5x
        problems.append(f'{game_path}: full-size area {box} is smaller than the twin {tw}x{th}'); return None
    return F.convert(mode).resize((tw, th), resample, box=box)


def up(im):
    """A code-drawn 1x layer at 1.5x by nearest neighbour: same pixels, same places, nothing invented."""
    return im.resize(hsize(im.size), Image.NEAREST)


def overlay(art1, final1, art15):
    """final1 is art1 with code-drawn trim on it. Returns art15 with that trim laid over it: every 1x pixel the
    drawing changed, 1.5x nearest-neighbour, exactly where it was; everything else stays the 1.5x art."""
    if art15 is None: return None
    a = np.asarray(art1.convert('RGB')); f = np.asarray(final1.convert('RGB'))
    m = Image.fromarray(((a != f).any(axis=2) * 255).astype(np.uint8), 'L')
    out = art15.convert('RGB').copy()
    out.paste(up(final1.convert('RGB')), (0, 0), up(m))
    return out


def paste_mapped(dst15, src, src_box, dst_rect15, resample):
    """Paste the src_box area of src (RGBA) stretched over the float rectangle dst_rect15 of dst15: the 1.5x of a 1x
    resize-then-paste whose position is not a whole number at 1.5x. Edges falling inside a pixel blend by coverage."""
    sx0, sy0, sx1, sy1 = src_box; dx0, dy0, dx1, dy1 = dst_rect15
    X0, Y0, X1, Y1 = math.floor(dx0), math.floor(dy0), math.ceil(dx1), math.ceil(dy1)
    kx, ky = (sx1 - sx0) / (dx1 - dx0), (sy1 - sy0) / (dy1 - dy0)
    b = (sx0 + (X0 - dx0) * kx, sy0 + (Y0 - dy0) * ky, sx0 + (X1 - dx0) * kx, sy0 + (Y1 - dy0) * ky)
    # transparent margin round the source wide enough for the box (it may reach past the picture, as a 1x crop can)
    m = int(math.ceil(max(0, -b[0], -b[1], b[2] - src.width, b[3] - src.height, max(kx, ky)))) + 2
    pad = Image.new('RGBA', (src.width + 2 * m, src.height + 2 * m), (0, 0, 0, 0)); pad.paste(src.convert('RGBA'), (m, m))
    box = (b[0] + m, b[1] + m, b[2] + m, b[3] + m)
    piece = pad.resize((X1 - X0, Y1 - Y0), resample, box=box)
    dst15.paste(piece, (X0, Y0), piece)
    return dst15


# ---------------------------------------------------------------- twins
def put(sub, lump, im15, how=''):
    """Register the 1.5x twin of the lump the builder is about to write (call it just before the write)."""
    if not ON or im15 is None: return
    if im15.mode not in ('RGB', 'RGBA'): im15 = im15.convert('RGB')
    _pending[f'{sub}/{lump.upper()}'] = (im15, how)


def get(sub, lump):
    """The 1.5x twin bound to the 1x lump as it is now in mod/ (None if it has none)."""
    im = _mem.get(f'{sub}/{lump.upper()}')
    return im.copy() if im is not None else None


def _png_size(data):
    assert data[12:16] == b'IHDR'
    return struct.unpack('>II', data[16:24])


def wrote(path, data):
    """build_pk3.write's hook: binds a pending twin to the exact 1x bytes just written, or drops a stale one."""
    d, f = os.path.split(os.path.abspath(path)); sub = os.path.basename(d)
    if sub not in SUBS or os.path.normcase(os.path.dirname(d)) != os.path.normcase(os.path.abspath(MOD)): return
    key = f'{sub}/{f[:-4].upper()}'
    tp = os.path.join(OUT, sub, f[:-4].upper() + '.png')
    if key in _pending:
        im15, how = _pending.pop(key)
        size1 = _png_size(data)
        if im15.size != hsize(size1):
            raise AssertionError(f'hires15: twin of {key} is {im15.size}, 1x is {size1}: wants {hsize(size1)}')
        os.makedirs(os.path.dirname(tp), exist_ok=True)
        im15.save(tp, 'PNG', compress_level=6)
        _made[key] = dict(sha1=hashlib.sha1(data).hexdigest(), size=list(size1), hires=list(im15.size), how=how)
        _mem[key] = im15
    elif key in _made:                                        # rewritten without a twin: the old one is stale
        _made.pop(key); _mem.pop(key, None)
        if os.path.exists(tp): os.remove(tp)


def finish(log=print):
    if not ON: return
    for key in list(_pending): problems.append(f'{key}: a twin was made but its 1x lump was never written')
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, 'manifest.json'), 'w', encoding='utf-8') as fo:
        json.dump(dict(scale=SCALE, note='dev26 1.5x twins of composed textures and flats; sha1 = the 1x lump bytes',
                       lumps={k: _made[k] for k in sorted(_made)}, problems=problems), fo, indent=1)
    log(f'hires_src: {len(_made)} twins at {SCALE}x in {OUT}' + (f'; {len(problems)} problems (see manifest.json)' if problems else ''))
