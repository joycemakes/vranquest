"""Build build/vranak.pk3 from mod/ plus the cut art in art/game.   Run:  python -I tools/build_pk3.py

 - copies every sprite/graphic/texture the mod references from art/game into mod/sprites, mod/graphics,
   mod/textures, mod/flats under Doom lump names, with grAb offsets (feet on the floor, weapons bottom-centre)
 - draws a labelled placeholder for anything not cut yet, and prints the list
 - draws a few simple procedural textures/sprites (doors, marquee, sky, rain, projector)
 - copies music/out/<LUMP>.ogg (or .mid, see USE_MIDI) into mod/music when present
 - checks that every sprite frame named in the ZScript states exists, then zips mod/ to build/vranak.pk3
   and copies it to web/engine/wad/vranak.pk3
Re-run any time: new art is picked up automatically.  Run tools/build_map.py first (it writes mod/maps/MAP01.wad).
"""
import io, os, re, json, math, struct, sys, zlib, shutil, zipfile, hashlib, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont

# ---------------------------------------------------------------- switches
USE_MIDI = False          # True: package music/out/*.mid instead of *.ogg (if the browser engine cannot play Ogg)

T = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(T)
sys.path.insert(0, T)
import build_assets as A  # noqa: E402
import build_p6_assets as P6  # noqa: E402  (P6: appends Part 6's sprites, stills and textures to A's lists on import)
import build_dp_assets as DP  # noqa: E402  (DP: the Doom pass (dev12): appends its sprites, textures and still on import)
import build_pq_assets as PQ  # noqa: E402  (PQ: Part Five remade, Quebec (dev14): appends its textures and stills on import)
import hires15 as HR  # noqa: E402  (dev26: --hires-src also makes 1.5x twins of the composed walls/flats in build/hires_src)

GAME = os.path.join(ROOT, 'art', 'game'); MOD = os.path.join(ROOT, 'mod'); BUILD = os.path.join(ROOT, 'build')   # dev22: ROOT is dev22 (art, voice, music, web are junctions to the shared folders)
MUSIC_SRC = os.path.join(ROOT, 'music', 'out')
WEB_WAD = os.path.join(ROOT, 'web', 'engine', 'wad')
# --out NAME.pk3: build and copy under another name (for testing a merge with ?mod=wad/NAME.pk3)
OUT_NAME = sys.argv[sys.argv.index('--out') + 1] if '--out' in sys.argv else 'vranak.pk3'
GENERATED_DIRS = ['sprites', 'graphics', 'textures', 'flats', 'music', 'patches', 'fonts', 'sounds', 'hires']   # b9: hires/ goes in the second file (tools/build_hires_pk3.py), never this one
GENERATED_FILES = ['language.credits', 'textures.vrk', 'sndinfo.vrk', 'vrknarr.txt', 'vrklines.txt', 'textures.p4', 'textures.p3']
P4_TEXDEFS = []        # P4: names defined in textures.p4 by build_p4_assets.py
COPYING = os.path.join(ROOT, 'web', 'engine', 'wad', 'FREEDOOM-COPYING.txt')

placeholders = []      # (lump, wanted source)
procedural = []


# ---------------------------------------------------------------- PNG with grAb
def png_bytes(img, grab=None):
    buf = io.BytesIO(); img.save(buf, 'PNG', optimize=True); data = buf.getvalue()
    if grab is None:
        return data
    x, y = int(round(grab[0])), int(round(grab[1]))
    body = b'grAb' + struct.pack('>ii', x, y)
    chunk = struct.pack('>I', 8) + body + struct.pack('>I', zlib.crc32(body) & 0xffffffff)
    ihdr_end = 8 + 4 + 4 + 13 + 4
    assert data[12:16] == b'IHDR'
    return data[:ihdr_end] + chunk + data[ihdr_end:]


def write(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f: f.write(data)
    if HR.ON: HR.wrote(path, data)          # dev26: binds a 1.5x twin to these exact bytes (or drops a stale one)


# ---------------------------------------------------------------- anchors (same rules as tools/slice.py)
def robust_bottom(a):
    rows = np.nonzero((a > 0).sum(axis=1) >= 3)[0]
    return int(rows[-1]) + 1 if len(rows) else a.shape[0]


def anchor(kind, img):
    a = np.array(img.convert('RGBA'))[..., 3]; h, w = a.shape
    cols = np.nonzero(a.any(axis=0))[0]
    cxb = (cols[0] + cols[-1] + 1) / 2.0 if len(cols) else w / 2.0
    if kind in ('actor8', 'seq'):
        ys, xs = np.nonzero(a > 0)
        return (float(np.median(xs)) + 0.5 if len(xs) else w / 2.0), float(robust_bottom(a))
    if kind == 'weapon':
        sub = a[int(h * 0.92):]; xs = np.nonzero(sub.any(axis=0))[0]
        return (float((xs[0] + xs[-1] + 1) / 2) if len(xs) else cxb), float(h)
    if kind in ('items', 'npc'):
        return cxb, float(robust_bottom(a))
    return cxb, h / 2.0          # shots: centre


def sheet_anchor(sid, kind, cells):
    """One anchor for every cell of a sheet (cells are registered on a common canvas), median of the cells."""
    pts = []
    for c in cells:
        p = os.path.join(GAME, sid, c + '.png')
        if os.path.exists(p):
            pts.append(anchor(kind, Image.open(p)))
    if not pts:
        return None
    return float(np.median([p[0] for p in pts])), float(np.median([p[1] for p in pts]))


# ---------------------------------------------------------------- placeholders
def font(size=None):
    try: return ImageFont.load_default(size) if size else ImageFont.load_default()
    except Exception: return None


def colour_for(s):
    h = hashlib.md5(s.encode()).digest()
    return (80 + h[0] % 150, 80 + h[1] % 150, 80 + h[2] % 150)


def placeholder(lump, src, size, kind):
    w, h = size
    col = colour_for(src[0])
    if kind in ('texture', 'flat', 'stbar'):
        im = Image.new('RGBA', (w, h), col + (255,))
        d = ImageDraw.Draw(im)
        for i in range(-h, w, 16): d.line([(i, 0), (i + h, h)], fill=tuple(int(c * 0.8) for c in col) + (255,))
        d.rectangle([0, 0, w - 1, h - 1], outline=(20, 20, 20, 255))
    else:
        im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        if kind == 'weapon':                       # one grey hoodie sleeve coming up from the bottom right, a fist on it
            d.polygon([(w * 0.55, h - 1), (w * 0.95, h - 1), (w * 0.62, h * 0.45), (w * 0.40, h * 0.52)],
                      fill=(110, 110, 118, 255))
            d.ellipse([w * 0.30, h * 0.30, w * 0.62, h * 0.58], fill=(214, 170, 130, 255), outline=(60, 40, 30, 255))
            d.ellipse([w * 0.40, h * 0.36, w * 0.52, h * 0.46], fill=col + (255,))
        elif kind == 'face':
            d.ellipse([4, 2, w - 5, h - 3], fill=col + (255,), outline=(0, 0, 0, 255))
        elif kind == 'shots':
            d.ellipse([2, 2, w - 3, h - 3], fill=col + (255,), outline=(0, 0, 0, 255))
        else:
            d.rectangle([1, 1, w - 2, h - 2], fill=col + (255,), outline=(0, 0, 0, 255))
    f = font()
    if f is not None:
        lines = [lump, src[0][:12], src[1][:12]]
        y = 2
        for ln in lines:
            d.text((3, y), ln, fill=(0, 0, 0, 255), font=f); d.text((2, y - 1), ln, fill=(255, 255, 255, 255), font=f)
            y += 11
            if y > h - 10: break
    placeholders.append((lump, f'{src[0]}/{src[1]}'))
    return im


# ---------------------------------------------------------------- sprites and graphics
def build_sprites():
    anchors = {}
    for s in A.SPRITES:
        sid, cell = s['src']; kind = s['kind']
        p = os.path.join(GAME, sid, cell + '.png')
        if os.path.exists(p):
            im = Image.open(p).convert('RGBA')
            key = (sid, kind)
            if key not in anchors:
                cells = sorted({x['src'][1] for x in A.SPRITES if x['src'][0] == sid})
                anchors[key] = sheet_anchor(sid, kind, cells)
            ax, ay = anchors[key] or anchor(kind, im)
        else:
            im = placeholder(s['lump'], s['src'], s['ph'], kind)
            ax, ay = anchor(kind, im)
            if kind in ('actor8', 'seq', 'npc', 'items'): ay = im.height
        if kind == 'weapon':
            f = A.RIGHT_ARM_SCALE if sid in A.RIGHT_ARM_SHEETS else A.WEAPON_SCALE
            nw, nh = max(1, round(im.width * f)), max(1, round(im.height * f))
            im = hard_resize(im, (nw, nh)); ax *= f; ay = nh
            # psprite: screen x = -leftoffset, screen y = 32 - topoffset (in the 320x200 frame, weapon raised)
            cx = A.RIGHT_ARM_X if sid in A.RIGHT_ARM_SHEETS else 160.0
            grab = (ax - cx, nh - (A.WEAPON_BOTTOM - 32))
        else:
            grab = (ax, ay)
        write(os.path.join(MOD, 'sprites', s['lump'] + '.png'), png_bytes(im, grab))

    procedural_sprites()
    # the rain and its splashes: drawn (FX_RAIN) when cut
    for name, cell, size in (('RAINA0', 'rain1', (30, 42)), ('RAINB0', 'splash1', (16, 11)), ('RAINC0', 'splash2', (20, 13))):
        p = os.path.join(GAME, 'FX_RAIN', cell + '.png')
        if os.path.exists(p):
            im = Image.open(p).convert('RGBA'); bb = im.getbbox(); im = im.crop(bb) if bb else im
            im = im.resize(size, Image.LANCZOS)
            write(os.path.join(MOD, 'sprites', name + '.png'), png_bytes(im, (size[0] / 2, size[1] if name != 'RAINA0' else size[1] / 2)))
    build_top_sprites()
    build_bin_sprites()
    build_prop_sprites()
    build_tv_and_news()
    build_punch_sprites()


def procedural_sprites():
    def put(name, im, grab, what):
        write(os.path.join(MOD, 'sprites', name + '.png'), png_bytes(im, grab)); procedural.append(f'{name} ({what})')
    rain = Image.new('RGBA', (3, 26), (0, 0, 0, 0)); d = ImageDraw.Draw(rain)
    for y in range(26): d.point((1, y), fill=(190, 205, 255, int(90 + 150 * y / 25)))
    d.line([(0, 18), (0, 25)], fill=(150, 170, 230, 90)); d.line([(2, 18), (2, 25)], fill=(150, 170, 230, 90))
    put('RAINA0', rain, (1, 13), 'rain streak')
    for name, r in (('RAINB0', 3), ('RAINC0', 5)):
        sp = Image.new('RGBA', (14, 6), (0, 0, 0, 0)); d = ImageDraw.Draw(sp)
        d.arc([7 - r, 1, 7 + r, 5 + r], 180, 360, fill=(200, 215, 255, 200))
        d.point((7 - r, 2), fill=(220, 230, 255, 220)); d.point((7 + r, 2), fill=(220, 230, 255, 220))
        put(name, sp, (7, 6), 'rain splash')
    # a soft grey puff of cigarette smoke
    g = np.zeros((32, 32, 4), np.uint8)
    yy, xx = np.mgrid[0:32, 0:32]
    r = np.sqrt(((xx - 15.5) / 16) ** 2 + ((yy - 15.5) / 16) ** 2)
    g[..., 0] = g[..., 1] = g[..., 2] = 200; g[..., 3] = (np.clip(1 - r, 0, 1) ** 1.6 * 220).astype(np.uint8)
    put('SMOKA0', Image.fromarray(g, 'RGBA'), (16, 16), 'cigarette smoke')
    pj = Image.new('RGBA', (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(pj)
    d.rectangle([22, 40, 42, 63], fill=(50, 50, 55, 255))
    d.rectangle([8, 22, 54, 42], fill=(70, 70, 78, 255), outline=(20, 20, 20, 255))
    d.ellipse([4, 2, 26, 24], fill=(60, 60, 66, 255), outline=(150, 130, 80, 255))
    d.ellipse([30, 2, 52, 24], fill=(60, 60, 66, 255), outline=(150, 130, 80, 255))
    d.ellipse([50, 26, 62, 38], fill=(255, 250, 210, 255))
    put('VPRJA0', pj, (32, 64), 'projector')
    # soft glow over the special seats (drawn additive)
    g = np.zeros((48, 96, 4), np.uint8)
    yy, xx = np.mgrid[0:48, 0:96]
    r = np.sqrt(((xx - 47.5) / 48) ** 2 + ((yy - 23.5) / 24) ** 2)
    a = np.clip(1 - r, 0, 1) ** 1.5
    g[..., 0] = 255; g[..., 1] = 225; g[..., 2] = 120; g[..., 3] = (a * 255).astype(np.uint8)
    put('GLOWA0', Image.fromarray(g, 'RGBA'), (48, 40), 'seat glow')
    # bus stop: pole, round sign, timetable
    b = Image.new('RGBA', (40, 112), (0, 0, 0, 0)); d = ImageDraw.Draw(b)
    d.rectangle([18, 20, 21, 111], fill=(160, 160, 168, 255))
    d.ellipse([4, 0, 35, 30], fill=(200, 30, 40, 255), outline=(240, 240, 240, 255), width=2)
    d.rectangle([7, 11, 32, 19], fill=(20, 40, 140, 255))
    f = font(9)
    if f: d.text((10, 10), 'BUS', fill=(255, 255, 255, 255), font=f)
    d.rectangle([22, 50, 36, 74], fill=(230, 230, 210, 255), outline=(60, 60, 60, 255))
    for y in range(54, 72, 4): d.line([(24, y), (34, y)], fill=(90, 90, 90, 255))
    put('BUSSA0', b, (20, 112), 'bus stop')
    # punch impact star (white), two sizes
    for name, rr in (('PUFFA0', 9), ('PUFFB0', 14)):
        im = Image.new('RGBA', (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        pts = []
        for k in range(16):
            ang = k * np.pi / 8; rad = rr if k % 2 == 0 else rr * 0.4
            pts.append((16 + rad * np.cos(ang), 16 + rad * np.sin(ang)))
        d.polygon(pts, fill=(255, 255, 240, 255), outline=(255, 210, 90, 255))
        put(name, im, (16, 16), 'punch star')
    # pale blue spark arcs
    rng = np.random.default_rng(3)
    for name in ('SPRKA0', 'SPRKB0', 'SPRKC0'):
        im = Image.new('RGBA', (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        for _ in range(4):
            x, y = 16, 16
            for _ in range(4):
                nx, ny = x + rng.integers(-7, 8), y + rng.integers(-7, 8)
                d.line([(x, y), (nx, ny)], fill=(200, 230, 255, 255), width=2); x, y = nx, ny
        d.ellipse([13, 13, 19, 19], fill=(255, 255, 255, 255))
        put(name, im, (16, 16), 'blue spark')


TOP_SHEETS = (('N_TOP', 'TOPV', ((150, 150, 158), (60, 64, 80), (122, 84, 60))),       # hoodie, jeans, hair
              ('AUD_TOP', 'TOPA', ((40, 48, 96), (30, 34, 70), (236, 200, 110))))       # suit, trousers, blonde
TOP_CELLS = ['stand', 'walk_a', 'walk_b', 'windup', 'punch', 'throw', 'hurt', 'down']
TOP2_CELLS = ['hay_windup', 'hay_swing', 'run_punch', 'jump_punch', 'hammer', 'eat', 'sit', 'throw_over']   # TOPV I-P
TOP_CROWD = (('A', (50, 70, 150)), ('B', (196, 164, 80)), ('C', (176, 112, 52)), ('D', (176, 36, 46)), ('E', (64, 64, 74)))


def top_figure(body, legs, hair, cell):
    """A stand-in overhead figure (64x64, facing the top of the picture) until the drawn N_TOP / AUD_TOP arrive."""
    im = Image.new('RGBA', (64, 64), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    dark = tuple(int(c * 0.6) for c in body) + (255,)
    skin = (214, 170, 130, 255)
    if cell == 'down':
        d.rounded_rectangle([10, 22, 54, 42], radius=8, fill=body + (255,), outline=dark)
        d.ellipse([50, 25, 62, 39], fill=hair + (255,)); return im
    step = {'walk_a': 5, 'walk_b': -5}.get(cell, 0)
    d.ellipse([22, 34 + step, 30, 46 + step], fill=legs + (255,)); d.ellipse([34, 34 - step, 42, 46 - step], fill=legs + (255,))
    d.ellipse([12, 22, 52, 42], fill=body + (255,), outline=dark)                      # shoulders, 40 across
    la, ra = (24, 24), (40, 24)
    if cell == 'windup': ra = (46, 40)
    if cell == 'punch': ra = (40, 2)
    if cell == 'throw': ra = (46, 6)
    if cell in ('walk_a', 'walk_b'): la = (20, 26 + step); ra = (44, 26 - step)
    d.line([(16, 32), la], fill=body + (255,), width=6); d.line([(48, 32), ra], fill=body + (255,), width=6)
    d.ellipse([la[0] - 3, la[1] - 3, la[0] + 3, la[1] + 3], fill=skin); d.ellipse([ra[0] - 3, ra[1] - 3, ra[0] + 3, ra[1] + 3], fill=skin)
    d.ellipse([24, 22, 40, 38], fill=hair + (255,), outline=(40, 30, 20, 255))            # head from above
    d.polygon([(29, 21), (35, 21), (32, 16)], fill=skin)                                   # nose: the way he faces
    if cell == 'hurt':
        a = np.array(im); m = a[..., 3] > 0
        a[m, 0] = np.minimum(255, a[m, 0].astype(int) + 70); im = Image.fromarray(a, 'RGBA')
    return im


PROP_SHEETS = {'TOIL': ('ITEMS_TOILET', ['urinal', 'sink', 'dryer', 'toilet', 'towelbin', 'mopbucket', 'wetsign', 'mirror']), 'BOTH': ('ITEMS_BOOTH', ['projector_side', 'projector_back', 'platter', 'bench', 'cans', 'fusebox', 'stool', 'spotlight']), 'CRAT': ('ITEMS_CRATES', ['crate', 'crates3', 'boxes', 'trolley', 'pallet', 'drum', 'sacks', 'ladder'])}


def build_prop_sprites():
    """Drawn props (playtest two, point 9): the toilets (TOIL), the projection booth (BOTH) and crates and boxes (CRAT),
    frames A-H in each sheet's cell order, from the 64-high game copies (one canvas per sheet, so their sizes agree),
    feet on the ground. VrkProp picks the sheet, frame, size and height from its map arguments."""
    for spr, (sid, cells) in PROP_SHEETS.items():
        for k, cell in enumerate(cells):
            p = os.path.join(GAME, sid, cell + '.png')
            if os.path.exists(p):
                im = Image.open(p).convert('RGBA')
                bb = im.getbbox()
                if bb: im = im.crop((bb[0], 0, bb[2], im.height))
                ax, ay = anchor('items', im)
            else:
                im = placeholder(f'{spr}{chr(65 + k)}0', (sid, cell), (40, 64), 'items'); ax, ay = im.width / 2, im.height
            write(os.path.join(MOD, 'sprites', f'{spr}{chr(65 + k)}0.png'), png_bytes(im, (ax, ay)))


def read_grab(path):
    d = open(path, 'rb').read(); i = d.find(b'grAb')
    return struct.unpack('>ii', d[i + 4:i + 12]) if i >= 0 else (0, 0)


def build_punch_sprites():
    """The haymaker (FSTH A wind, B swing), the running punch (FSTR A) and the jumping punch (FSTJ A, B): from the
    drawn FIST_HAY / FIST_RUN / FIST_JUMP sheets when they exist, else labelled stand-ins made from the fist frames
    (turned and tinted so the three read differently)."""
    src = os.path.join(MOD, 'sprites', 'FISTC0.png')
    if not os.path.exists(src): return
    if all(os.path.exists(os.path.join(GAME, sid, 'fire.png')) for sid in ('FIST_HAY', 'FIST_RUN', 'FIST_JUMP')):
        return                                     # the drawn sheets are cut: build_sprites already wrote them
    base = Image.open(src).convert('RGBA'); gx, gy = read_grab(src)
    wind = Image.open(os.path.join(MOD, 'sprites', 'FISTB0.png')).convert('RGBA'); wx, wy = read_grab(os.path.join(MOD, 'sprites', 'FISTB0.png'))

    def tint(im, rgb, k):
        a = np.array(im).astype(np.float32); m = a[..., 3] > 0
        for c in range(3): a[m, c] = a[m, c] * (1 - k) + rgb[c] * k
        return Image.fromarray(a.clip(0, 255).astype(np.uint8), 'RGBA')

    def put(name, im, grab, what):
        write(os.path.join(MOD, 'sprites', name + '.png'), png_bytes(im, grab)); placeholders.append((name, what))
    # haymaker: swung in from the right, wide, warm
    hay_w = tint(wind.transpose(Image.FLIP_LEFT_RIGHT), (255, 170, 120), 0.18)
    put('FSTHA0', hay_w, (gx - 70, wy), 'FIST_HAY/wind (stand-in: the wind-up mirrored)')
    hay = tint(base.rotate(-24, expand=True), (255, 170, 120), 0.18)
    put('FSTHB0', hay, (gx + 60, gy + 10), 'FIST_HAY/swing (stand-in: the jab turned)')
    # running punch: big, low and forward, bluish
    run = base.resize((round(base.width * 1.25), round(base.height * 1.25)), Image.NEAREST)
    run = tint(run, (150, 190, 255), 0.15)
    put('FSTRA0', run, (round(gx * 1.25), round(gy * 1.25) - 20), 'FIST_RUN (stand-in: the jab enlarged)')
    # jumping punch: the fist upside down, high then low, greenish
    ham = tint(base.transpose(Image.FLIP_TOP_BOTTOM), (170, 255, 170), 0.15)
    put('FSTJA0', ham, (gx, gy + 70), 'FIST_JUMP/up (stand-in: the jab upside down)')
    put('FSTJB0', ham, (gx, gy - 10), 'FIST_JUMP/down (stand-in)')


def build_bin_sprites():
    """Bins that break: BINS A whole, B dented, C burst (from ITEMS_BIN bin / bin_dented / bin_burst when drawn,
    else made from the old bin picture), and three bits of rubbish BINJ A-C."""
    base = os.path.join(MOD, 'sprites', 'DECOF0.png')
    old = Image.open(base).convert('RGBA') if os.path.exists(base) else None
    for fr, cell in (('A', 'bin'), ('B', 'bin_dented'), ('C', 'bin_burst')):
        p = os.path.join(GAME, 'ITEMS_BIN', cell + '.png')
        if os.path.exists(p):
            im = Image.open(p).convert('RGBA'); bb = im.getbbox(); im = im.crop(bb) if bb else im
            sc = 40.0 / max(1, im.height) if fr != 'C' else 48.0 / max(1, im.width)
            im = im.resize((max(1, round(im.width * sc)), max(1, round(im.height * sc))), Image.LANCZOS)
        elif old is not None and fr == 'A':
            im = old
        elif old is not None and fr == 'B':
            a = np.array(old).astype(np.float32); a[..., :3] *= 0.8
            im = Image.fromarray(a.astype(np.uint8), 'RGBA')
            im = im.resize((round(im.width * 1.08), round(im.height * 0.86)), Image.NEAREST)
        else:
            im = Image.new('RGBA', (64, 24), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
            d.ellipse([4, 8, 60, 23], fill=(70, 74, 80, 255)); d.polygon([(8, 16), (20, 4), (30, 15)], fill=(110, 115, 120, 255))
            for x in range(10, 56, 9): d.rectangle([x, 12, x + 5, 17], fill=(200, 190, 150, 255))
            placeholders.append(('BINSC0', 'ITEMS_BIN/bin_burst (drawn by the build)'))
        write(os.path.join(MOD, 'sprites', f'BINS{fr}0.png'), png_bytes(im, (im.width / 2, im.height)))
    cols = ((220, 210, 170), (200, 60, 50), (240, 240, 235))
    for k, c in enumerate(cols):
        im = Image.new('RGBA', (12, 10), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.polygon([(1, 9), (5, 1), (11, 7)], fill=c + (255,), outline=(60, 50, 40, 255))
        write(os.path.join(MOD, 'sprites', f'BINJ{chr(65 + k)}0.png'), png_bytes(im, (6, 10)))


def build_tv_and_news():
    """The living-room television (TELEA0) and the evening news still (CSNEWS, when CS_NEWS is not drawn): stand-ins."""
    im = Image.new('RGBA', (64, 56), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([2, 2, 61, 44], fill=(40, 36, 34, 255), outline=(20, 18, 16, 255), width=2)
    d.rectangle([7, 7, 50, 39], fill=(40, 70, 120, 255))
    d.rectangle([16, 16, 30, 39], fill=(30, 30, 40, 255)); d.ellipse([18, 10, 28, 20], fill=(210, 170, 140, 255))
    d.rectangle([7, 32, 50, 38], fill=(170, 30, 40, 255))
    d.rectangle([54, 10, 58, 14], fill=(200, 180, 120, 255)); d.rectangle([54, 18, 58, 22], fill=(200, 180, 120, 255))
    d.line([(16, 44), (10, 55)], fill=(30, 28, 26, 255), width=3); d.line([(48, 44), (54, 55)], fill=(30, 28, 26, 255), width=3)
    write(os.path.join(MOD, 'sprites', 'TELEA0.png'), png_bytes(im, (32, 56))); placeholders.append(('TELEA0', 'ITEMS_HOME/tv (drawn by the build)'))
    if not os.path.exists(os.path.join(GAME, 'CS_NEWS', 'still.png')):
        W, H = 640, 427
        im = Image.new('RGB', (W, H), (18, 26, 52)); d = ImageDraw.Draw(im)
        for y in range(H): d.line([(0, y), (W, y)], fill=(18 + y // 20, 26 + y // 18, 52 + y // 10))
        d.rectangle([60, 40, 580, 250], fill=(40, 60, 110), outline=(200, 170, 90), width=3)            # the backdrop
        d.polygon([(220, 300), (420, 300), (460, 360), (180, 360)], fill=(90, 60, 40))                   # the desk
        d.rectangle([280, 170, 360, 300], fill=(40, 40, 50))                                             # the suit
        d.ellipse([292, 112, 348, 176], fill=(214, 172, 140))                                            # the head
        d.rectangle([300, 300, 316, 360], fill=(40, 40, 50)); d.rectangle([324, 300, 340, 360], fill=(40, 40, 50))
        for k, c in enumerate([(230, 60, 60), (60, 160, 230), (240, 200, 60), (90, 200, 90)]):          # the socks
            d.rectangle([298, 360 + k * 4, 318, 363 + k * 4], fill=c); d.rectangle([322, 360 + k * 4, 342, 363 + k * 4], fill=c)
        d.rectangle([0, 372, W, 410], fill=(170, 30, 40)); f = font(20)
        if f: d.text((24, 380), 'EVENING NEWS   OTTAWA', fill=(255, 245, 230), font=f)
        write(os.path.join(MOD, 'graphics', 'CSNEWS.png'), png_bytes(im)); placeholders.append(('CSNEWS', 'CS_NEWS/still (drawn by the build)'))


def build_top_sprites():
    """The top-down view: flat overhead sprites lying on the floor, turned with the actor's facing (VrkTopFigure).
    Vran (TOPV) and Audrey (TOPA) from the drawn sheets N_TOP / AUD_TOP when cut, else a stand-in figure; the crowd
    (TOPC A-E: Lad, Big Fella, Handbag, Attendant, Duty Manager) a disc in their clothing colour, a darker head dot and
    a short facing tick. Every picture faces the top of the image; the offset is the head (the turning point)."""
    sys.path.insert(0, T)
    drawn = []
    for sid, spr, cols in TOP_SHEETS:
        # the cut cells share one canvas registered on the head (tools/slice.py, kind top): one scale for the whole
        # sheet, from the standing figure (about 40 units across the shoulders), and the head as the turning point
        stand = os.path.join(GAME, sid, 'stand.png')
        sc = grab = None
        if os.path.exists(stand):
            a = np.array(Image.open(stand).convert('RGBA'))[..., 3]
            xs = np.nonzero(a.any(axis=0))[0]
            sc = 46.0 / max(1, xs[-1] - xs[0] + 1)
            ys, xx = np.nonzero(a > 0)
            cy, cx = float(np.median(ys)), float(np.median(xx))
            r = max(4, int(min(a.shape) * 0.18)); gy, gx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
            dy, dx = np.nonzero((a > 0) & ((gy - cy) ** 2 + (gx - cx) ** 2 <= r * r))
            if len(dx): cx, cy = float(dx.mean()), float(dy.mean())
            grab = (cx * sc, cy * sc)
            drawn.append(sid)
        for k, cell in enumerate(TOP_CELLS):
            fr = chr(ord('A') + k)
            p = os.path.join(GAME, sid, cell + '.png')
            if sc is not None and os.path.exists(p):
                im = Image.open(p).convert('RGBA')
                im = im.resize((max(1, round(im.width * sc)), max(1, round(im.height * sc))), Image.LANCZOS)
                g = grab
            else:
                im = top_figure(*cols, cell); g = (32, 30)
            write(os.path.join(MOD, 'sprites', f'{spr}{fr}0.png'), png_bytes(im, g))
        if sid == 'N_TOP' and sc is not None:
            for k, cell in enumerate(TOP2_CELLS):
                p2 = os.path.join(GAME, 'N_TOP2', cell + '.png')
                if not os.path.exists(p2): continue
                im = Image.open(p2).convert('RGBA')
                a2 = np.array(im)[..., 3]; ys2, xs2 = np.nonzero(a2 > 0)
                g2 = ((float(np.median(xs2)) if len(xs2) else im.width / 2) * sc, (float(np.median(ys2)) if len(ys2) else im.height / 2) * sc)
                im = im.resize((max(1, round(im.width * sc)), max(1, round(im.height * sc))), Image.LANCZOS)
                write(os.path.join(MOD, 'sprites', f'TOPV{chr(ord("I") + k)}0.png'), png_bytes(im, g2))
    for fr, col in TOP_CROWD:
        im = Image.new('RGBA', (48, 48), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        dark = tuple(int(c * 0.55) for c in col)
        d.ellipse([6, 8, 42, 40], fill=col + (255,), outline=dark + (255,), width=2)
        d.ellipse([18, 16, 30, 28], fill=dark + (255,))
        d.polygon([(20, 8), (28, 8), (24, 0)], fill=(250, 245, 230, 255))
        write(os.path.join(MOD, 'sprites', f'TOPC{fr}0.png'), png_bytes(im, (24, 24)))
    procedural.append('TOPV/TOPA (overhead ' + ('drawn: ' + ', '.join(drawn) if drawn else 'stand-in figures') + '), TOPC (crowd markers)')


def hard_resize(im, size):
    if size == im.size: return im
    r = im.convert('RGBa').resize(size, Image.BOX).convert('RGBA')
    a = np.array(r); m = a[..., 3] >= 128
    a[..., 3] = np.where(m, 255, 0); a[~m] = 0
    return Image.fromarray(a, 'RGBA')


FACE_HIRES = 3          # faces are packaged at 3x their HUD size from the high-resolution cuts, scaled in TEXTURES
FACE_HUD_H = {'VAUDF': 32}   # logical height on the 320x200 grid (everything else: 48)


def build_graphics():
    nface = 0
    for g in A.GRAPHICS:
        sid, cell = g['src']
        # the big medallion never shows the goriest face: the level-4 slots get the level-3 drawings (the level-4
        # drawings stay in art/game and art/sprites, unused)
        if g['kind'] == 'face' and re.fullmatch(r'(STF(ST|TL|TR)4\d|STF(OUCH|EVL|KILL)4|VCHEW4)', g['lump']) and cell.endswith('4'):
            cell = cell[:-1] + '3'
        p = os.path.join(GAME, sid, cell + '.png')
        hp = os.path.join(ROOT, 'art', 'sprites', sid, cell + '.png')
        if g['kind'] == 'face' and os.path.exists(hp):
            im = Image.open(hp).convert('RGBA')
            lh = FACE_HUD_H.get(g['lump'][:5], 48)
            th = lh * FACE_HIRES
            im = im.resize((max(1, round(im.width * th / im.height)), th), Image.LANCZOS)
            hires(g['lump'], im, FACE_HIRES, f'VF{nface:03d}'); nface += 1
            continue
        if os.path.exists(p):
            im = Image.open(p).convert('RGBA')
            if g['kind'] == 'stbar':
                im = im.resize((320, 32), Image.BOX)
        else:
            im = placeholder(g['lump'], g['src'], g['ph'], g['kind'])
        write(os.path.join(MOD, 'graphics', g['lump'] + '.png'), png_bytes(im))
    build_portraits()
    build_stills()
    build_bubbles()
    build_frontend()


# ---------------------------------------------------------------- dialogue portraits
def head_crop(im):
    """Head and shoulders of a front-facing full-body sprite: a square from the top of the drawing."""
    a = np.array(im)[..., 3]
    ys, xs = np.nonzero(a > 0)
    if not len(ys): return None
    y0, y1 = ys.min(), ys.max() + 1
    hgt = y1 - y0
    side = int(hgt * 0.27)
    band = a[y0:y0 + max(4, int(hgt * 0.12))]
    bx = np.nonzero(band.any(axis=0))[0]
    cx = int((bx[0] + bx[-1]) / 2) if len(bx) else im.width // 2
    x0 = max(0, cx - side // 2)
    top = max(0, y0 - side // 20)
    return im.crop((x0, top, x0 + side, top + side))


def build_portraits():
    for pt in A.PORTRAITS:
        im = None
        for sid, cell, how in pt['srcs']:
            if how == 'face':
                p = os.path.join(ROOT, 'art', 'sprites', sid, cell + '.png')
                if not os.path.exists(p): p = os.path.join(GAME, sid, cell + '.png')
                if os.path.exists(p):
                    im = Image.open(p).convert('RGBA'); break
            else:
                p = os.path.join(ROOT, 'art', 'sprites', sid, cell + '.png')
                if os.path.exists(p):
                    im = head_crop(Image.open(p).convert('RGBA'))
                    if im is not None: break
        if im is None:
            im = placeholder(pt['lump'], (pt['srcs'][0][0], 'portrait'), (128, 128), 'face')
        else:
            sc = 128 / max(im.width, im.height)
            im = im.resize((max(1, round(im.width * sc)), max(1, round(im.height * sc))), Image.LANCZOS)
            base = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
            base.alpha_composite(im, ((128 - im.width) // 2, 128 - im.height))
            im = base
        write(os.path.join(MOD, 'graphics', pt['lump'] + '.png'), png_bytes(im))


# ---------------------------------------------------------------- stills, title, menus
def still_placeholder(lump, sid, size=(640, 427)):
    w, h = size
    col = colour_for(sid)
    arr = np.zeros((h, w, 3), np.uint8)
    for y in range(h): arr[y] = [int(c * (0.25 + 0.35 * y / h)) for c in col]
    im = Image.fromarray(arr); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h - 1], outline=(200, 200, 200))
    f = font(28); f2 = font(16)
    if f:
        d.text((24, 24), sid, fill=(255, 255, 255), font=f)
        d.text((24, 62), 'placeholder: picture not drawn yet (' + lump + ')', fill=(230, 230, 230), font=f2)
    placeholders.append((lump, f'{sid}/still'))
    return im


def velvet(size, label=None):
    w, h = size
    x = np.arange(w)
    fold = 0.55 + 0.45 * np.sin(x / w * np.pi * 18) ** 2 * (0.8 + 0.2 * np.sin(x / w * 7.3))
    arr = np.zeros((h, w, 3), np.float32)
    shade = np.linspace(1.0, 0.75, h)[:, None]
    edge = 0.55 + 0.45 * np.sin(np.linspace(0, np.pi, w))[None, :]
    base = fold[None, :] * shade * edge
    arr[..., 0] = 150 * base; arr[..., 1] = 14 * base; arr[..., 2] = 26 * base
    glow = np.linspace(0, 1, h)[:, None] ** 6
    arr[..., 0] += 60 * glow; arr[..., 1] += 40 * glow
    fr = int(h * 0.06)
    arr[h - fr:, :, 0] = 200; arr[h - fr:, :, 1] = 150; arr[h - fr:, :, 2] = 50
    arr[h - fr:, ::6, :] *= 0.6
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    if label:
        d = ImageDraw.Draw(im); f = font(12)
        if f: d.text((6, 4), label, fill=(255, 200, 200), font=f)
    return im


def load_game(sid, cell):
    p = os.path.join(GAME, sid, cell + '.png')
    return Image.open(p).convert('RGB') if os.path.exists(p) else None


def build_stills():
    for lump, sid in A.STILLS:
        im = load_game(sid, 'still')
        if im is None:
            if sid == 'UI_CURTAIN':
                im = velvet((640, 427), 'UI_CURTAIN placeholder (procedural)')
                placeholders.append((lump, f'{sid}/still (procedural velvet)'))
            else:
                im = still_placeholder(lump, sid)
        if im.size != (640, 427): im = im.resize((640, 427), Image.BOX)
        write(os.path.join(MOD, 'graphics', lump + '.png'), png_bytes(im))


def metallic_text(text, height, fill_top=(225, 235, 255), fill_bot=(110, 140, 200), edge=(220, 170, 60)):
    f = font(height)
    sw = max(2, height // 14)
    bb = f.getbbox(text, stroke_width=sw)
    w, h = bb[2] - bb[0] + 8, bb[3] - bb[1] + 8
    mask = Image.new('L', (w, h), 0); ImageDraw.Draw(mask).text((4 - bb[0], 4 - bb[1]), text, fill=255, font=f)
    outer = Image.new('L', (w, h), 0)
    ImageDraw.Draw(outer).text((4 - bb[0], 4 - bb[1]), text, fill=255, font=f, stroke_width=sw, stroke_fill=255)
    grad = np.zeros((h, w, 3), np.float32)
    t = np.linspace(0, 1, h)[:, None]
    for c in range(3): grad[..., c] = fill_top[c] * (1 - t) + fill_bot[c] * t
    out = np.zeros((h, w, 4), np.uint8)
    m = np.array(mask) > 100; o = np.array(outer) > 100
    out[o, :3] = edge; out[o, 3] = 255
    out[m, :3] = grad[m].astype(np.uint8); out[m, 3] = 255
    return Image.fromarray(out, 'RGBA')


def medallion():
    """The face's frame: a dark wood arch with a brass rim, 3x size (logical 60 x 60)."""
    W, H = 180, 180
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, W - 1, H - 1], radius=70, fill=(150, 110, 40, 255))
    d.rounded_rectangle([6, 6, W - 7, H - 7], radius=64, fill=(220, 180, 90, 255))
    d.rounded_rectangle([12, 12, W - 13, H - 13], radius=58, fill=(110, 75, 30, 255))
    d.rounded_rectangle([18, 18, W - 19, H - 19], radius=52, fill=(46, 26, 16, 255))
    for k in range(18, H - 19, 6): d.line([(20, k), (W - 21, k)], fill=(54, 32, 20, 255))
    for a in range(0, 360, 30):
        x = W / 2 + 84 * np.cos(np.radians(a)); y = H / 2 + 84 * np.sin(np.radians(a))
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(255, 230, 150, 255))
    return im


BUBBLE_SIZES = {'VBUBSP': ('speech', (192, 96)), 'VBUBNR': ('narration', (192, 96)), 'VBUBTL': ('tail', (36, 30)),
                'VBUBPL': ('plaque', (160, 64))}


def bubble_proc(lump):
    """Speech-box pieces drawn by the build (used until UI_BUBBLE is cut): 9-slice panels with a 24 px border."""
    cream, brass, dark, wood = (244, 234, 208, 255), (196, 150, 64, 255), (22, 28, 62, 236), (72, 42, 22, 255)
    if lump == 'VBUBTL':
        im = Image.new('RGBA', (36, 30), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.polygon([(2, 0), (33, 0), (10, 29)], fill=brass); d.polygon([(8, 0), (27, 0), (11, 22)], fill=cream)
        return im
    w, h = BUBBLE_SIZES[lump][1]
    fill = {'VBUBSP': cream, 'VBUBNR': dark, 'VBUBPL': wood}[lump]
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, w - 1, h - 1], radius=14, fill=brass)
    d.rounded_rectangle([6, 6, w - 7, h - 7], radius=10, fill=fill)
    d.rounded_rectangle([10, 10, w - 11, h - 11], radius=8, outline=brass, width=1)
    for (x, y) in ((3, 3), (w - 10, 3), (3, h - 10), (w - 10, h - 10)):
        d.rectangle([x, y, x + 6, y + 6], fill=(240, 205, 120, 255))
    return im


def build_bubbles():
    for lump, (cell, size) in BUBBLE_SIZES.items():
        p = os.path.join(ROOT, 'art', 'sprites', 'UI_BUBBLE', cell + '.png')
        if os.path.exists(p):
            im = Image.open(p).convert('RGBA')
            bb = im.getbbox()
            if bb: im = im.crop(bb)
            if cell == 'speech':
                # the drawn speech card has its own name tab on top: the game draws the tab itself, so cut it off
                im = im.crop((0, int(im.height * 0.17), im.width, im.height))
                bb = im.getbbox()
                if bb: im = im.crop(bb)
            im = im.resize(size, Image.LANCZOS)
        else:
            im = bubble_proc(lump)
            placeholders.append((lump, f'UI_BUBBLE/{cell} (drawn by the build)'))
        write(os.path.join(MOD, 'graphics', lump + '.png'), png_bytes(im))


def ui_sprite(sid, cell):
    p = os.path.join(GAME, sid, cell + '.png')
    return Image.open(p).convert('RGBA') if os.path.exists(p) else None


def burrito(bite):
    im = Image.new('RGBA', (64, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse([2, 6, 58, 34], fill=(190, 192, 200, 255), outline=(60, 60, 70, 255), width=2)
    for x in range(10, 50, 8): d.line([(x, 9), (x + 4, 31)], fill=(150, 150, 160, 255))
    d.ellipse([44, 8, 62, 32], fill=(230, 190, 120, 255), outline=(120, 80, 40, 255), width=2)
    d.ellipse([49, 13, 58, 27], fill=(150, 60, 40, 255))
    if bite:
        d.ellipse([52, 2, 70, 18], fill=(0, 0, 0, 0)); d.ellipse([54, 20, 70, 36], fill=(0, 0, 0, 0))
    return im


TEXDEFS = []      # (name, w, h, scale, patch)


def hires(name, im, scale, patchname):
    """Write a high-resolution picture to patches/ and define a TEXTURES graphic that shows it at 1/scale size."""
    write(os.path.join(MOD, 'patches', patchname + '.png'), png_bytes(im))
    TEXDEFS.append((name, im.width, im.height, scale, patchname))


def text_page(lines, title=None, size=(640, 400)):
    im = velvet(size).convert('RGB')
    im = Image.fromarray((np.array(im).astype(np.float32) * 0.35).astype(np.uint8)); d = ImageDraw.Draw(im)
    y = 20
    if title:
        t = metallic_text(title, 40); im.paste(t, ((size[0] - t.width) // 2, y), t); y += t.height + 14
    for ln, sz, col in lines:
        f = font(sz)
        w = f.getbbox(ln)[2] if ln else 0
        d.text(((size[0] - w) // 2, y), ln, fill=col, font=f); y += int(sz * 1.45)
    return im


def build_frontend():
    t = load_game('TITLE2', 'title_640x400')
    if t is None:
        t = velvet((640, 400), 'TITLE2 placeholder: title picture not drawn yet').convert('RGB')
        lg = metallic_text('VRANQUEST', 72); t.paste(lg, ((640 - lg.width) // 2, 60), lg)
        placeholders.append(('VTITLE', 'TITLE2/title'))
    hires('VTITLE', t, 2, 'VTITLEH')
    tal = load_game('UI_TALLY', 'still')
    if tal is None:
        tal = velvet((640, 427), 'UI_TALLY placeholder').convert('RGB'); placeholders.append(('VTALLY', 'UI_TALLY/still'))
    tal = tal.resize((640, 427), Image.BOX).crop((0, 13, 640, 413))
    tal = Image.fromarray((np.array(tal).astype(np.float32) * 0.7).astype(np.uint8))
    hires('VTALLY', tal, 2, 'VTALLYH')
    lg = ui_sprite('UI_LOGO', 'logo')
    if lg is None:
        lg = metallic_text('VRANQUEST', 96); placeholders.append(('M_VLOGO', 'UI_LOGO/logo (lettering drawn by the build)'))
    sc = min(560 / lg.width, 150 / lg.height); lg = lg.resize((max(1, round(lg.width * sc)), max(1, round(lg.height * sc))), Image.LANCZOS)
    if lg.width < 560:
        pad = Image.new('RGBA', (560, lg.height), (0, 0, 0, 0)); pad.alpha_composite(lg, ((560 - lg.width) // 2, 0)); lg = pad
    hires('M_VLOGO', lg, 2, 'VLOGOH')
    for i, cell in enumerate(['cursor1', 'cursor2']):
        c = ui_sprite('UI_CURSOR', cell)
        if c is None:
            c = burrito(i == 1)
            if i == 0: placeholders.append(('M_VCUR1', 'UI_CURSOR (burrito drawn by the build)'))
        sc = 40 / c.height; c = c.resize((max(1, round(c.width * sc)), 40), Image.LANCZOS)
        hires(f'M_VCUR{i + 1}', c, 2, f'VCURH{i + 1}')
    hires('VMEDAL', medallion(), 3, 'VMEDALH')
    # the tally's 'finished' / 'entering' captions (replacing Freedoom's patches)
    hires('WIF', metallic_text('Two stars', 40, (255, 240, 200), (230, 170, 60), (90, 10, 20)), 2, 'VWIFH')
    hires('WIENTER', metallic_text('Now showing', 40, (255, 240, 200), (230, 170, 60), (90, 10, 20)), 2, 'VWIENTH')
    # the WHIFF in CS_WHIFF: bright white to pale blue, a dark blue edge, a soft pale glow behind it
    wf = metallic_text('WHIFF', 120, (255, 255, 255), (170, 222, 255), (18, 34, 86))
    glow = Image.new('RGBA', (wf.width + 40, wf.height + 40), (0, 0, 0, 0))
    a = np.array(wf)[..., 3].astype(np.float32)
    g = np.zeros((glow.height, glow.width), np.float32); g[20:20 + wf.height, 20:20 + wf.width] = a
    from PIL import ImageFilter
    gl = Image.fromarray(g.astype(np.uint8), 'L').filter(ImageFilter.GaussianBlur(10))
    glow = Image.merge('RGBA', (Image.new('L', glow.size, 190), Image.new('L', glow.size, 225), Image.new('L', glow.size, 255),
                                gl.point(lambda v: int(v * 0.55))))
    glow.alpha_composite(wf, (20, 20))
    hires('VWHIFF', glow, 2, 'VWHIFFH')
    # Audrey's plasters are ready: a small sticking plaster by her bar on the HUD (3x, shown 16 x 9)
    pl = Image.new('RGBA', (48, 27), (0, 0, 0, 0)); d = ImageDraw.Draw(pl)
    d.rounded_rectangle([1, 3, 46, 23], radius=9, fill=(236, 196, 150, 255), outline=(120, 70, 40, 255), width=2)
    d.rectangle([16, 6, 31, 20], fill=(250, 240, 225, 255), outline=(190, 150, 110, 255))
    for x, y in ((7, 9), (7, 16), (39, 9), (39, 16)): d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=(170, 120, 80, 255))
    d.line([(23, 9), (23, 17)], fill=(220, 40, 40, 255), width=3); d.line([(19, 13), (27, 13)], fill=(220, 40, 40, 255), width=3)
    hires('VPLASTR', pl, 3, 'VPLASTH')
    hires('VPAUSE', metallic_text('Paused', 48, (255, 240, 200), (230, 170, 60), (90, 10, 20)), 2, 'VPAUSEH')
    gold = (255, 220, 140); wh = (235, 235, 235); grey = (190, 190, 200)
    page = text_page([
        ('Episode One: Now Showing', 22, gold), ('', 10, wh),
        ('Move  W A S D      Look  mouse      Jump  Space', 16, wh),
        ('Punch  click (hold for a heavier swing)      Throw  2 3 4, then click', 16, wh),
        ('Use, talk, next line  E      Change view  V      Skip a cutscene  hold E', 16, wh),
        ('', 10, wh),
        ('Built on Freedoom (freedoom.github.io), BSD licence:', 16, gold),
        ('Copyright 2001-2024 Contributors to the Freedoom project. All rights reserved.', 14, grey),
        ('Full licence notice: press F1, then turn the page.', 14, grey), ('', 8, wh),
        ('Runs on GZDoom, GNU GPL v3, in a WebAssembly build:', 16, gold),
        ('source  https://github.com/nbarkhina/ZDoomWeb', 14, grey), ('', 4, wh),
        ('Web mini-games: LittleJS and LittleJS Arcade by Frank Force, MIT licence;', 13, grey),
        ('Box2D (box2d.wasm), MIT licence. Texts in arcade/LICENSE-*.txt.', 13, grey), ('', 4, wh),
        ('A free, non-commercial game.', 14, grey)], 'VRANQUEST')
    hires('VCREDIT', page, 2, 'VCREDITH')
    out = ['// generated by tools/build_pk3.py: high-resolution pictures shown at a lower logical size']
    for name, w, h, sc, patch in TEXDEFS:
        out.append(f'Graphic "{name}", {w}, {h}\n{{\n\tXScale {sc}.0\n\tYScale {sc}.0\n\tPatch "{patch}", 0, 0\n}}')
    with open(os.path.join(MOD, 'textures.vrk'), 'w', encoding='utf-8') as f: f.write('\n'.join(out) + '\n')
    build_language_credits()
    build_bigfont()
    build_speech_fonts()


def build_language_credits():
    try: lic = open(COPYING, encoding='utf-8-sig').read().strip()
    except OSError: lic = 'Freedoom licence file missing: see https://freedoom.github.io'
    esc = lic.replace('\\', '\\\\').replace('"', '\\"').replace('\r', '').replace('\n', '\\n')
    with open(os.path.join(MOD, 'language.credits'), 'w', encoding='utf-8') as f:
        f.write('[enu default]\n\n// generated by tools/build_pk3.py from web/engine/wad/FREEDOOM-COPYING.txt\n')
        f.write(f'VRK_LICENCE = "{esc}";\n')


def build_font(folder, size, H, top, bot, outline=True, pad=1):
    """A bitmap font from Pillow's bundled Aileron (public domain), hard pixels, one PNG per character."""
    f = font(size)
    if f is None: return
    chars = [chr(c) for c in range(33, 127)] + list('’‘“”…é')
    d = os.path.join(MOD, 'fonts', folder)
    top = np.array(top, np.float32); bot = np.array(bot, np.float32)
    t = np.linspace(0, 1, H)[:, None, None]
    sw = 1 if outline else 0
    for ch in chars:
        bb = f.getbbox(ch, stroke_width=sw)
        w = max(2, bb[2] - bb[0] + pad)
        m = Image.new('L', (w, H), 0); o = Image.new('L', (w, H), 0)
        ImageDraw.Draw(m).text((-bb[0] + sw, 0), ch, fill=255, font=f)
        if outline: ImageDraw.Draw(o).text((-bb[0] + sw, 0), ch, fill=255, font=f, stroke_width=1, stroke_fill=255)
        mm = np.array(m) > 110; oo = np.array(o) > 110
        arr = np.zeros((H, w, 4), np.uint8)
        col = (top * (1 - t) + bot * t).astype(np.uint8).repeat(w, 1)
        arr[oo] = (30, 8, 8, 255)
        arr[mm, :3] = col[mm]; arr[mm, 3] = 255
        write(os.path.join(d, f'{ord(ch):04X}.png'), png_bytes(Image.fromarray(arr, 'RGBA')))
    write(os.path.join(d, '0020.png'), png_bytes(Image.new('RGBA', (max(3, size // 3), H), (0, 0, 0, 0))))


def engine_hex_font():
    """The engine's own pixel lettering (the 8x16 bitmap glyphs NewSmallFont and the console are made from), read
    from gzdoom.pk3 inside web/engine/gzdoom.data. Returns {codepoint: (width, rows of bits)} or None."""
    data = os.path.join(ROOT, 'web', 'engine', 'gzdoom.data')
    if not os.path.exists(data): return None
    raw = open(data, 'rb').read()
    # the data bundle holds several archives one after another: try each end-of-archive record in turn
    txt, start = None, 0
    end = raw.find(b'PK\x05\x06')
    while end >= 0 and txt is None:
        try:
            z = zipfile.ZipFile(io.BytesIO(raw[start:end + 22]))
            if 'newconsolefont.hex' in z.namelist(): txt = z.read('newconsolefont.hex').decode('ascii', 'replace')
        except Exception:
            pass
        start = end + 22
        end = raw.find(b'PK\x05\x06', end + 4)
    if txt is None: return None
    out = {}
    for ln in txt.splitlines():
        if ':' not in ln: continue
        cp, hx = ln.split(':', 1)
        hx = hx.strip()
        w = 8 if len(hx) == 32 else 16
        rows = [int(hx[i:i + w // 4], 16) for i in range(0, len(hx), w // 4)]
        out[int(cp, 16)] = (w, rows)
    return out


def build_speech_fonts():
    """The speech-box lettering (playtest two): the game's own pixel typeface, without the black outline NewSmallFont
    draws round every glyph. fonts/vpx: one white glyph per character from the engine's 8x16 bitmap font, trimmed to
    its ink with one pixel of space after it, so letters never touch. The game tints it (DTA_Color) and draws it at a
    whole-number scale only."""
    glyphs = engine_hex_font()
    if not glyphs:
        print('speech font: engine bitmap font not found, speech boxes fall back to NewSmallFont'); return
    chars = list(range(33, 127)) + [0x2019, 0x2018, 0x201C, 0x201D, 0x2026, 0x2013, 0x2014, 0xE9]
    d = os.path.join(MOD, 'fonts', 'vpx')
    for cp in chars:
        if cp not in glyphs: continue
        w, rows = glyphs[cp]
        a = np.zeros((16, w), np.uint8)
        for y, r in enumerate(rows[:16]):
            for x in range(w):
                if r & (1 << (w - 1 - x)): a[y, x] = 255
        cols = np.nonzero(a.any(axis=0))[0]
        x0, x1 = (int(cols[0]), int(cols[-1]) + 1) if len(cols) else (0, 4)
        g = a[:, x0:x1]
        im = np.zeros((16, g.shape[1] + 1, 4), np.uint8)
        im[:, :g.shape[1], :3] = 255; im[:, :g.shape[1], 3] = g
        write(os.path.join(d, f'{cp:04X}.png'), png_bytes(Image.fromarray(im, 'RGBA')))
    write(os.path.join(d, '0020.png'), png_bytes(Image.new('RGBA', (5, 16), (0, 0, 0, 0))))
    print('speech font: the engine\'s pixel lettering without its outline (fonts/vpx, 16 px cells, +1 px spacing)')


def build_bigfont():
    """BigFont and SmallFont of our own (replacing Freedoom's): gold for menus, cream for messages."""
    build_font('bigfont', 15, 21, (255, 236, 170), (215, 150, 50), True, 0)
    build_font('smallfont', 9, 12, (255, 248, 225), (225, 205, 160), True, 0)


def tex_source(sid, cell, size):
    """Prefer the 128 px game copy when the target is 128 or smaller."""
    d = os.path.join(GAME, sid)
    if max(size) <= 128 and os.path.exists(os.path.join(d, cell + '_128.png')):
        return os.path.join(d, cell + '_128.png')
    p = os.path.join(d, cell + '.png')
    return p if os.path.exists(p) else None


def build_textures():
    for group, folder, kind in ((A.TEXTURES, 'textures', 'texture'), (A.FLATS, 'flats', 'flat')):
        for t in group:
            p = tex_source(t['src'][0], t['src'][1], t['size'])
            if p:
                im = Image.open(p).convert('RGB').resize(t['size'], Image.BOX)
                if HR.ON: HR.put(folder, t['lump'], HR.resized(p, t['size']), 'cut ' + t['src'][0])
            else:
                im = placeholder(t['lump'], t['src'], t['size'], kind).convert('RGB')
            write(os.path.join(MOD, folder, t['lump'] + '.png'), png_bytes(im))
    # posters on a strip of lobby wall
    wall_p = tex_source('TEX_WALL', 'tex', (64, 192))
    for t in A.POSTERS:
        w, h = t['size']
        base = Image.new('RGB', (w, h), (205, 190, 150))
        base15 = Image.new('RGB', HR.hsize((w, h)), (205, 190, 150)) if HR.ON else None        # dev26: the 1.5x twin
        if wall_p:
            wt = Image.open(wall_p).convert('RGB').resize((64, 64), Image.BOX)
            for y in range(0, h, 64):
                for x in range(0, w, 64): base.paste(wt, (x, y))
            wt15 = HR.resized(wall_p, (64, 64)) if HR.ON else None
            if wt15 is not None:
                for y in range(0, h, 64):
                    for x in range(0, w, 64): base15.paste(wt15, (HR.hs(x), HR.hs(y)))
            else: base15 = None
        else: base15 = None
        # half as big again as before (84 x 165), as low as the wall allows: the middle is about 90 units up, the
        # bottom 6 above the floor (the walls are 192 high; the texture hangs from the ceiling)
        PW, PH, PY = 84, 165, 192 - 6 - 165
        p = os.path.join(GAME, t['src'][0], t['src'][1] + '.png')
        if os.path.exists(p):
            po = Image.open(p).convert('RGBA'); bb = po.getbbox() or (0, 0, po.width, po.height); po = po.crop(bb)
            s = min(PW / po.width, PH / po.height)
            po = po.resize((max(1, round(po.width * s)), max(1, round(po.height * s))), Image.LANCZOS)
            px, py = (w - po.width) // 2, PY + (PH - po.height) // 2
            base.paste(po, (px, py), po)
            F = HR.framed(p) if base15 is not None else None
            if F is not None:                                   # the same poster area, from the full-size cut
                g = Image.open(p).size; rx, ry = F.width / g[0], F.height / g[1]
                HR.paste_mapped(base15, F, (bb[0] * rx, bb[1] * ry, bb[2] * rx, bb[3] * ry),
                               (px * 1.5, py * 1.5, (px + po.width) * 1.5, (py + po.height) * 1.5), Image.LANCZOS)
            else: base15 = None
        else:
            ph = placeholder(t['lump'], t['src'], (PW, PH), 'texture')
            base.paste(ph, ((w - PW) // 2, PY)); base15 = None
        if base15 is not None: HR.put('textures', t['lump'], base15, 'TEX_WALL tiles + ' + t['src'][0])
        write(os.path.join(MOD, 'textures', t['lump'] + '.png'), png_bytes(base))
    procedural_textures()


def procedural_textures():
    rng = np.random.default_rng(7)

    def save(folder, name, im, what):
        write(os.path.join(MOD, folder, name + '.png'), png_bytes(im.convert('RGB'))); procedural.append(f'{name} ({what})')

    # red leather door with brass studs and a round porthole
    im = Image.new('RGB', (64, 128), (110, 22, 30)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 127], outline=(170, 130, 60)); d.rectangle([3, 3, 60, 124], outline=(80, 15, 20))
    for y in range(12, 124, 14):
        for x in (8, 56): d.point((x, y), fill=(220, 180, 90))
    d.ellipse([20, 22, 44, 46], fill=(30, 30, 40), outline=(200, 160, 70)); d.rectangle([26, 70, 38, 74], fill=(200, 160, 70))
    save('textures', 'VDOOR', im, 'red leather door')
    # brass turnstile gate
    im = Image.new('RGB', (128, 128), (40, 30, 30)); d = ImageDraw.Draw(im)
    for x in range(4, 128, 12): d.rectangle([x, 0, x + 3, 127], fill=(190, 150, 60))
    d.rectangle([0, 56, 127, 63], fill=(210, 170, 70)); d.rectangle([0, 0, 127, 5], fill=(210, 170, 70))
    save('textures', 'VTURN', im, 'brass turnstile gate')
    # door track
    im = Image.new('RGB', (16, 128), (60, 60, 64)); d = ImageDraw.Draw(im)
    for y in range(0, 128, 8): d.line([(0, y), (15, y + 4)], fill=(90, 90, 96))
    save('textures', 'VTRAK', im, 'door track')
    # stacked film cans (the secret door)
    im = Image.new('RGB', (64, 128), (45, 35, 28)); d = ImageDraw.Draw(im)
    for y in range(0, 128, 16):
        d.ellipse([2, y + 1, 61, y + 15], fill=(120, 120, 128), outline=(60, 60, 66)); d.ellipse([26, y + 6, 37, y + 10], fill=(70, 70, 76))
    save('textures', 'VCANS', im, 'stacked film cans')
    # marquee: dark facade above, lit sign in the bottom half
    im = Image.new('RGB', (128, 128), (40, 22, 26)); d = ImageDraw.Draw(im)
    d.rectangle([0, 64, 127, 127], fill=(150, 20, 30))
    for x in range(4, 128, 8): d.ellipse([x - 2, 66, x + 2, 70], fill=(255, 230, 140)); d.ellipse([x - 2, 121, x + 2, 125], fill=(255, 230, 140))
    f = font()
    if f: d.text((14, 80), 'NOW SHOWING', fill=(255, 240, 200), font=f); d.text((22, 96), 'VRANQUEST', fill=(255, 210, 90), font=f)
    save('textures', 'VMARQ', im, 'neon marquee')
    # wet dark brick (street)
    im = Image.new('RGB', (64, 64), (52, 40, 42)); d = ImageDraw.Draw(im)
    for r, y in enumerate(range(0, 64, 16)):
        d.line([(0, y), (63, y)], fill=(28, 24, 26))
        for x in range(0 if r % 2 else 16, 64, 32): d.line([(x, y), (x, y + 15)], fill=(28, 24, 26))
    save('textures', 'VBRICK', im, 'wet brick')
    # exit sign
    im = Image.new('RGB', (64, 128), (40, 40, 44)); d = ImageDraw.Draw(im)
    d.rectangle([6, 30, 57, 52], fill=(20, 140, 60))
    if f: d.text((18, 36), 'EXIT', fill=(230, 255, 230), font=f)
    save('textures', 'VEXIT', im, 'exit sign')
    # night sky
    sky = np.zeros((128, 256, 3), np.uint8)
    for y in range(128): sky[y] = (8 + y // 10, 8 + y // 9, 26 + y // 4)
    for _ in range(90):
        x, y = rng.integers(0, 256), rng.integers(0, 90); sky[y, x] = (200, 200, 230)
    save('textures', 'VSKY', Image.fromarray(sky), 'night sky')
    # wet asphalt, bulb ceiling, concrete
    a = (rng.integers(0, 18, (64, 64, 1)) + np.array([34, 34, 40])).astype(np.uint8)
    save('flats', 'VSTREET', Image.fromarray(a), 'wet asphalt')
    im = Image.new('RGB', (64, 64), (90, 20, 25)); d = ImageDraw.Draw(im)
    for x in range(8, 64, 16):
        for y in range(8, 64, 16): d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(255, 235, 160))
    save('flats', 'VMARQF', im, 'marquee bulbs')
    a = (rng.integers(0, 14, (64, 64, 1)) + np.array([88, 84, 78])).astype(np.uint8)
    save('flats', 'VCONC', Image.fromarray(a), 'concrete')
    # green fire exit door with the white running figure
    im = Image.new('RGB', (64, 128), (20, 110, 60)); d = ImageDraw.Draw(im)
    # the door itself (80 units show, rows 48-127): a FIRE EXIT plate and a push bar; the lit sign is above the alcove
    d.rectangle([0, 0, 63, 127], outline=(10, 50, 25))
    d.rectangle([8, 56, 55, 70], fill=(240, 250, 240), outline=(10, 60, 30))
    fs = font(8)
    if fs: d.text((11, 58), 'FIRE EXIT', fill=(20, 110, 60), font=fs)
    d.rectangle([4, 86, 59, 92], fill=(210, 210, 214), outline=(90, 90, 95))
    # the lit green running-figure sign over the alcove (80 wide, 256 tall: the sign at the bottom, wall above)
    wall_png = os.path.join(MOD, 'textures', 'VAUDWAL.png')
    sg = Image.new('RGB', (80, 256), (30, 30, 60))
    sg15 = None
    if os.path.exists(wall_png):
        wt = Image.open(wall_png).convert('RGB')
        for yy in range(0, 256, wt.height):
            for xx in range(0, 80, wt.width): sg.paste(wt, (xx, yy))
        wt15 = HR.get('textures', 'VAUDWAL') if HR.ON else None             # dev26: the wall tiled at 1.5x
        if wt15 is not None:
            sg15 = Image.new('RGB', HR.hsize((80, 256)), (30, 30, 60))
            for yy in range(0, 256, wt.height):
                for xx in range(0, 80, wt.width): sg15.paste(wt15, (HR.hs(xx), HR.hs(yy)))
            sg1 = sg.copy()
    d2 = ImageDraw.Draw(sg)
    d2.rectangle([4, 214, 75, 252], fill=(18, 150, 60), outline=(200, 255, 210), width=2)
    d2.ellipse([12, 218, 20, 226], fill=(245, 255, 245))
    d2.line([(16, 226), (22, 236), (14, 246)], fill=(245, 255, 245), width=3); d2.line([(22, 236), (30, 246)], fill=(245, 255, 245), width=3)
    d2.line([(10, 230), (28, 228)], fill=(245, 255, 245), width=2)
    d2.rectangle([34, 226, 48, 236], fill=(245, 255, 245)); d2.polygon([(48, 220), (66, 231), (48, 242)], fill=(245, 255, 245))
    if sg15 is not None: HR.put('textures', 'VEXITSG', HR.overlay(sg1, sg, sg15), 'VAUDWAL tiles + drawn sign')
    save('textures', 'VEXITSG', sg, 'lit fire exit sign over the alcove')
    save('textures', 'VFIRE', im, 'fire exit door')
    # store-room shelves with boxes and tins
    im = Image.new('RGB', (128, 128), (50, 40, 32)); d = ImageDraw.Draw(im)
    for y in (30, 62, 94, 126): d.rectangle([0, y, 127, y + 2], fill=(120, 100, 70))
    for y in (6, 38, 70, 102):
        x = 2
        while x < 120:
            bw = int(rng.integers(10, 24)); bh = int(rng.integers(12, 24))
            c = tuple(int(v) for v in rng.integers(60, 200, 3))
            d.rectangle([x, y + 24 - bh, x + bw, y + 23], fill=c, outline=(30, 25, 20)); x += bw + 2
    save('textures', 'VSHELF', im, 'store shelves')
    # claw machine cabinet front (40 units tall): red, chrome trim, the prize chute
    im = Image.new('RGB', (64, 40), (170, 20, 40)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 3], fill=(210, 210, 220)); d.rectangle([20, 12, 44, 32], fill=(25, 20, 25), outline=(210, 210, 220))
    d.text((6, 4), '', fill=(255, 255, 255))
    for x in range(4, 64, 12): d.ellipse([x, 35, x + 3, 38], fill=(255, 230, 120))
    save('textures', 'VCLAW', im, 'claw machine front')
    # wooden crate side and top
    im = Image.new('RGB', (64, 64), (140, 100, 55)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 63], outline=(70, 45, 20), width=3); d.line([(0, 0), (63, 63)], fill=(90, 60, 30), width=4)
    for y in range(8, 64, 14): d.line([(3, y), (60, y)], fill=(120, 85, 45))
    save('textures', 'VCRATE', im, 'crate')
    save('flats', 'VCRATEF', im, 'crate top')
    # planter / low brick wall
    im = Image.new('RGB', (64, 32), (120, 60, 45)); d = ImageDraw.Draw(im)
    for r, y in enumerate(range(0, 32, 8)):
        d.line([(0, y), (63, y)], fill=(70, 40, 30))
        for x in range(0 if r % 2 else 8, 64, 16): d.line([(x, y), (x, y + 7)], fill=(70, 40, 30))
    d.rectangle([0, 0, 63, 3], fill=(150, 150, 140))
    save('textures', 'VPLANT', im, 'low brick wall')
    # the church door across the street: a pointed arch of pale stone, an oak door with iron straps (128 x 256)
    im = Image.new('RGB', (128, 256), (96, 92, 88)); d = ImageDraw.Draw(im)
    for y in range(0, 256, 16):
        for x in range(0 if (y // 16) % 2 else 16, 128, 32): d.rectangle([x, y, x + 31, y + 15], outline=(70, 66, 62))
    d.polygon([(24, 255), (24, 120), (64, 60), (104, 120), (104, 255)], fill=(150, 142, 128))
    d.polygon([(32, 255), (32, 124), (64, 72), (96, 124), (96, 255)], fill=(86, 52, 28))
    for y in (150, 196, 236): d.rectangle([34, y, 94, y + 4], fill=(40, 36, 34))
    d.line([(64, 76), (64, 255)], fill=(50, 30, 18), width=2)
    d.ellipse([70, 196, 78, 204], fill=(160, 140, 90))
    d.ellipse([54, 30, 74, 50], fill=(60, 70, 110), outline=(150, 142, 128), width=3)
    save('textures', 'VCHURCH', im, 'church door')
    # stage door: a painted maroon steel door with a brass kick plate, a push bar, and a lit STAGE DOOR plate in
    # the middle third (the top of a 128-high door face is cut off by the low frame, so nothing important sits there)
    im = Image.new('RGB', (64, 128), (92, 28, 34)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 127], outline=(30, 10, 12), width=2)
    d.rectangle([6, 8, 57, 40], outline=(130, 50, 56)); d.rectangle([6, 84, 57, 112], outline=(130, 50, 56))
    for y in range(10, 120, 6): d.line([(3, y), (3, y + 2)], fill=(70, 20, 26)); d.line([(60, y), (60, y + 2)], fill=(70, 20, 26))
    d.rectangle([8, 46, 55, 64], fill=(236, 220, 170), outline=(160, 120, 50))
    fs = font(8)
    if fs:
        d.text((12, 47), 'STAGE', fill=(60, 20, 20), font=fs); d.text((14, 55), 'DOOR', fill=(60, 20, 20), font=fs)
    d.rectangle([6, 70, 57, 75], fill=(200, 200, 205), outline=(90, 90, 95))
    d.rectangle([4, 114, 59, 125], fill=(190, 150, 60), outline=(120, 90, 30))
    d.polygon([(48, 20), (50, 25), (55, 25), (51, 28), (53, 33), (48, 30), (43, 33), (45, 28), (41, 25), (46, 25)], fill=(225, 190, 90))
    save('textures', 'VSTAGED', im, 'stage door')
    for name, sid, size in (('VSTAGED', 'TEX_STAGEDOOR', (64, 96)), ('VFIRE', 'TEX_FIREEXIT', (64, 80)),
                            ('VTOILD', 'TEX_TOILETDOOR', (80, 112)), ('VCUBIC', 'TEX_CUBICLE', (128, 128))):
        p = os.path.join(GAME, sid, 'tex.png')
        if os.path.exists(p):
            if HR.ON: HR.put('textures', name, HR.resized(p, size, Image.LANCZOS), 'cut ' + sid)
            save('textures', name, Image.open(p).convert('RGB').resize(size, Image.LANCZOS), sid + ' (drawn)')
        elif name in ('VTOILD', 'VCUBIC'):
            save('textures', name, placeholder(name, (sid, 'tex'), size, 'texture').convert('RGB'), sid + ' (placeholder)')
    # The cinema's church frontage uses the existing Gothic door drawing.
    p = os.path.join(GAME, 'TEX_CHURCHDOOR', 'tex.png')
    if not os.path.isfile(p): raise FileNotFoundError(p)
    if HR.ON: HR.put('textures', 'VCHURCH', HR.resized(p, (128, 256), Image.LANCZOS), 'cut TEX_CHURCHDOOR')
    save('textures', 'VCHURCH', Image.open(p).convert('RGB').resize((128, 256), Image.LANCZOS), 'TEX_CHURCHDOOR (drawn)')
    # crates: the drawn crate's face as the crate texture
    p = os.path.join(GAME, 'ITEMS_CRATES', 'crate.png')
    if os.path.exists(p):
        c = Image.open(p).convert('RGBA'); bb = c.getbbox(); c = c.crop(bb) if bb else c
        face = c.crop((0, c.height // 3, c.width, c.height)).convert('RGB').resize((64, 64), Image.LANCZOS)
        top = c.crop((0, 0, c.width, c.height // 3)).convert('RGB').resize((64, 64), Image.LANCZOS)
        if HR.ON and bb:                                             # dev26: the same crops of the full-size cut
            HR.put('textures', 'VCRATE', HR.resized(p, (64, 64), Image.LANCZOS, box1=(bb[0], bb[1] + c.height // 3, bb[2], bb[3])), 'cut ITEMS_CRATES')
            HR.put('flats', 'VCRATEF', HR.resized(p, (64, 64), Image.LANCZOS, box1=(bb[0], bb[1], bb[2], bb[1] + c.height // 3)), 'cut ITEMS_CRATES')
        save('textures', 'VCRATE', face, 'ITEMS_CRATES crate (drawn)'); save('flats', 'VCRATEF', top, 'ITEMS_CRATES crate top (drawn)')


# ---------------------------------------------------------------- music
def build_music():
    ext = '.mid' if USE_MIDI else '.ogg'
    got = []
    for name in A.MUSIC:
        p = os.path.join(MUSIC_SRC, name + ext)
        if os.path.exists(p):
            os.makedirs(os.path.join(MOD, 'music'), exist_ok=True)
            shutil.copyfile(p, os.path.join(MOD, 'music', name + ext)); got.append(name)
    missing = [m for m in A.MUSIC if m not in got]
    return got, missing


# ---------------------------------------------------------------- Vran's narration (voice/out/best/<ID>.ogg)
VOICE = os.path.join(ROOT, 'voice')
AUDIO_CACHE = os.path.join(ROOT, 'tools', 'audio', 'cache')


def ogg_seconds(path):
    """Length of an Ogg Vorbis file: the last page's granule position over the sample rate."""
    d = open(path, 'rb').read()
    i = d.find(b'\x01vorbis')
    rate = struct.unpack('<I', d[i + 12:i + 16])[0] if i >= 0 else 44100
    j = d.rfind(b'OggS')
    gran = struct.unpack('<q', d[j + 6:j + 14])[0]
    return gran / float(rate)


def _norm(w):
    return re.sub(r"[^a-z0-9']", '', w.lower().replace('’', "'"))


def word_times(idx, lid, text, dur, results):
    """Start time (seconds into the clip) of every word of the line, from the recogniser's word timings of the take
    that was cut (tools/audio/cache). Words it did not match are placed between their neighbours by length; with no
    usable timing at all the words are spread evenly by length over the clip."""
    words = text.split()
    lens = [max(1, len(_norm(w))) for w in words]

    def spread(t0, t1, ws):
        tot = float(sum(ws)); out = []; acc = 0
        for w in ws:
            out.append(t0 + (t1 - t0) * acc / tot); acc += w
        return out

    best = results.get('best', {}).get(lid)
    res = results.get('results', {}).get(f'{best}|{lid}') if best else None
    if not res:
        return spread(0.1, dur * 0.92, lens)
    batch = 1 if idx < BATCH2_FROM else 2
    p = os.path.join(AUDIO_CACHE, f'b{batch}t{best}.json')
    if not os.path.exists(p):
        return spread(0.1, dur * 0.92, lens)
    rec = []
    for seg in json.load(open(p, encoding='utf-8')).get('segments', []):
        for w in seg.get('words', []):
            if res['start'] - 0.05 <= w['s'] < res['end']:
                rec.append((_norm(w['w']), max(0.0, w['s'] - res['start'])))
    t0 = max(0.0, res.get('wstart', res['start']) - res['start'])
    t1 = max(t0 + 0.2, res.get('wend', res['end']) - res['start'])
    if not rec:
        return spread(t0, t1, lens)
    import difflib
    sm = difflib.SequenceMatcher(None, [_norm(w) for w in words], [r[0] for r in rec], autojunk=False)
    times = [None] * len(words)
    for a, b, n in sm.get_matching_blocks():
        for k in range(n): times[a + k] = rec[b + k][1]
    if times[0] is None: times[0] = t0
    # fill the gaps between known times by word length
    k = 0
    while k < len(words):
        if times[k] is not None: k += 1; continue
        j = k
        while j < len(words) and times[j] is None: j += 1
        lo = times[k - 1]; hi = times[j] if j < len(words) else t1
        seg = spread(lo, hi, lens[k - 1:j])[1:]
        for q in range(k, j): times[q] = seg[q - k]
        k = j
    for q in range(1, len(times)): times[q] = max(times[q], times[q - 1])
    return times


BATCH2_FROM = 17       # set by build_narration: the index of V1_SUSPECT, the first line of recording batch 2


def build_narration():
    """Copy the 34 narration clips into mod/sounds/nar, write SNDINFO (vrk/nar/<ID>) and vrknarr.txt (ID, length in
    tics, the start tic of every word, the words). Missing clips are skipped silently."""
    spec = os.path.join(VOICE, 'narration_ep1.json')
    if not os.path.exists(spec): return [], []
    lines = json.load(open(spec, encoding='utf-8'))['lines']
    tips = os.path.join(VOICE, 'tips_ep1.json')
    if os.path.exists(tips):
        have = {l['id'] for l in lines}
        lines = lines + [l for l in json.load(open(tips, encoding='utf-8'))['lines'] if l['id'] not in have]
    import build_p2_assets                                                         # P2: Part 2 narration (caption only until recorded)
    have = {l['id'] for l in lines}
    lines = lines + [l for l in build_p2_assets.narration_lines(ROOT) if l['id'] not in have]
    import po_assets                                                               # PO: the Passport Office, caption only
    have = {l['id'] for l in lines}
    lines = lines + [l for l in po_assets.narration_lines(ROOT) if l['id'] not in have]
    for extra in ('narration_p4.json', 'narration_p5.json', 'narration_p6.json', 'narration_dp.json', 'narration_b7.json', 'narration_pq.json'):                                         # later parts: caption only until recorded
        pn = os.path.join(VOICE, extra)
        if os.path.exists(pn):
            have = {l['id'] for l in lines}
            lines = lines + [l for l in json.load(open(pn, encoding='utf-8'))['lines'] if l['id'] not in have]
    global BATCH2_FROM
    BATCH2_FROM = next((i for i, l in enumerate(lines) if l['id'] == 'V1_SUSPECT'), 17)
    try: results = json.load(open(os.path.join(AUDIO_CACHE, 'narration_results.json'), encoding='utf-8'))
    except (OSError, ValueError): results = {}
    snd = ['// generated by tools/build_pk3.py: Vran\'s narration, voice/out/best/<ID>.ogg']
    data = ['// generated by tools/build_pk3.py: ID|length in tics|start tic of each word|has a clip (1/0)|the words']
    got, missing = [], []
    for idx, ln in enumerate(lines):
        lid, text = ln['id'], ln['text']
        src = os.path.join(VOICE, 'out', 'best', lid + '.ogg')
        if not os.path.exists(src):
            # no recording yet: the caption still shows, timed at about two and a half words a second
            missing.append(lid)
            nw = len(text.split())
            dur = 0.8 + nw / 2.5
            tt = [0.3 + k / 2.5 for k in range(nw)]
            data.append(f'{lid}|{int(math.ceil(dur * 35))}|{",".join(str(int(round(t * 35))) for t in tt)}|0|{text}')
            continue
        dst = os.path.join(MOD, 'sounds', 'nar', lid + '.ogg')
        os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copyfile(src, dst)
        dur = ogg_seconds(src)
        tt = word_times(idx, lid, text, dur, results)
        snd.append(f'vrk/nar/{lid} "sounds/nar/{lid}.ogg"')
        data.append(f'{lid}|{int(math.ceil(dur * 35))}|{",".join(str(int(round(t * 35))) for t in tt)}|1|{text}')
        got.append(lid)
    with open(os.path.join(MOD, 'sndinfo.vrk'), 'w', encoding='utf-8') as f: f.write('\n'.join(snd) + '\n')
    with open(os.path.join(MOD, 'vrknarr.txt'), 'w', encoding='utf-8') as f: f.write('\n'.join(data) + '\n')
    return got, missing


def build_line_voices():
    """The other characters' (and Vran's spoken) lines: voice/out/lines/<id>.ogg for each entry of
    voice/lines_ep1.json, packaged as vrk/line/<id>; vrklines.txt maps LANGUAGE key + speaker to it. Absent files are
    skipped silently (the line is then shown without a voice)."""
    spec = os.path.join(VOICE, 'lines_ep1.json')
    data = ['// generated by tools/build_pk3.py: KEY|SPEAKER|ID|length in tics (voice/out/lines/<ID>.ogg)']
    snd = []
    got = []
    entries = []
    for sp in (spec, os.path.join(VOICE, 'lines_p2.json'), os.path.join(VOICE, 'lines_po.json'), os.path.join(VOICE, 'lines_p4.json'), os.path.join(VOICE, 'lines_p5.json'), os.path.join(VOICE, 'lines_p6.json'), os.path.join(VOICE, 'lines_p3.json'), os.path.join(VOICE, 'lines_dp.json'), os.path.join(VOICE, 'lines_hud.json'), os.path.join(VOICE, 'lines_talk_effective.json')):   # episode one, Part 2, the Passport Office; b7: Part 3 and the Basement too
        if os.path.exists(sp): entries += json.load(open(sp, encoding='utf-8'))['lines']
    for sp in (os.path.join(VOICE, 'lines_pq.json'), os.path.join(VOICE, 'lines_ktv.json'), os.path.join(VOICE, 'lines_phone.json'), os.path.join(VOICE, 'lines_chase.json'), os.path.join(VOICE, 'lines_parliament.json')):   # Quebec, Kevin TV, ally phone, pursuit, skiing and Parliament
        if os.path.exists(sp): entries += json.load(open(sp, encoding='utf-8'))['lines']
    if entries:
        for ln in entries:
            src = os.path.join(VOICE, 'out', 'lines', ln['id'] + '.ogg')
            if not os.path.exists(src): continue
            dst = os.path.join(MOD, 'sounds', 'lines', ln['id'] + '.ogg')
            os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copyfile(src, dst)
            snd.append(f'vrk/line/{ln["id"]} "sounds/lines/{ln["id"]}.ogg"')
            data.append(f'{ln.get("key", ln["id"])}|{ln["speaker"]}|{ln["id"]}|{int(math.ceil(ogg_seconds(src) * 35))}')
            got.append(ln['id'])
    # b9: the clips the voice run recorded that no lines_*.json names (voice/voice_run/PACKAGING_GAPS.md: the On Air quiz,
    # the Trials, On Air, episode one, Part 2 ... and the lines under proposed keys) and the 64 approved on 2 December
    # (voice/LINES_TO_APPROVE.md: Lexie's and Rikki's hit lines, each household member's own). Keyed by the LANGUAGE key,
    # so whatever shows that key through VrkHandler.VoiceLine says it. A key already packaged is left as it is.
    have_keys = {d.split('|')[0] for d in data[1:]}
    gaps = []
    gp = os.path.join(VOICE, 'voice_run', 'PACKAGING_GAPS.md')
    if os.path.exists(gp):
        for row in open(gp, encoding='utf-8').read().splitlines():
            c = [x.strip() for x in row.strip().strip('|').split('|')]
            if len(c) >= 3 and re.fullmatch(r'[A-Z][A-Z0-9_]+', c[0]) and re.fullmatch(r'[A-Z][A-Z0-9 _\-\']*', c[1]):
                clip = c[2] if re.fullmatch(r'[A-Z][A-Z0-9_]+', c[2]) else c[0]
                gaps.append((c[0], c[1], clip))
    ap = os.path.join(VOICE, 'LINES_TO_APPROVE.md')
    if os.path.exists(ap):
        who = 'VRAN'
        for row in open(ap, encoding='utf-8').read().splitlines():
            if row.startswith('## '): who = re.sub(r'[^A-Z ]', '', row[3:].split('(')[0].split(',')[0].upper()).strip() or 'VRAN'
            m = re.match(r'\d+\.\s+`([A-Z0-9_]+)`', row)
            if m: gaps.append((m.group(1), who, m.group(1)))
    for lb9 in (os.path.join(MOD, 'language.b9'), os.path.join(MOD, 'language.b22'), os.path.join(MOD, 'language.d23'), os.path.join(MOD, 'language.d21'), os.path.join(MOD, 'language.brk'), os.path.join(MOD, 'language.flv')):   # dev25: b9, dev22 (Shalom 3, 5), dev23 (Shalom 2), dev21 (Shalom 1)   # b9's own lines (Audrey's angry get-up ...), dev23's (SHALOM_2 ...): clip named by key
      if os.path.exists(lb9):
        for row in open(lb9, encoding='utf-8').read().splitlines():
            m = re.match(r'\s*([A-Z][A-Z0-9_]+)\s*=\s*"([A-Z][A-Z \-\']*):', row)
            if m: gaps.append((m.group(1), m.group(2), m.group(1)))
    gap_n = 0
    for key, spk, clip in gaps:
        if key in have_keys: continue
        src = os.path.join(VOICE, 'out', 'lines', clip + '.ogg')
        if not os.path.exists(src): continue
        dst = os.path.join(MOD, 'sounds', 'lines', clip + '.ogg')
        os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copyfile(src, dst)
        snd.append(f'vrk/line/{clip} "sounds/lines/{clip}.ogg"')
        data.append(f'{key}|{spk}|{clip}|{int(math.ceil(ogg_seconds(src) * 35))}')
        have_keys.add(key); got.append(key); gap_n += 1
    print(f'voice gaps: packaged {gap_n} more lines from PACKAGING_GAPS.md and LINES_TO_APPROVE.md')
    # dev25 FLAVOUR: the 20 radio clips (lower case names), played by VrkFlavour as vrk/line/<clip> (the FLV_*R reactions come by key above)
    lines_dir = os.path.join(VOICE, 'out', 'lines')
    for fn in sorted(os.listdir(lines_dir)) if os.path.isdir(lines_dir) else []:
        clip = os.path.splitext(fn)[0]
        if not fn.endswith('.ogg') or not re.fullmatch(r'flv_[a-z]+_\d+', clip): continue
        dst = os.path.join(MOD, 'sounds', 'lines', clip + '.ogg')
        os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copyfile(os.path.join(lines_dir, fn), dst)
        snd.append(f'vrk/line/{clip} "sounds/lines/{clip}.ogg"')
    with open(os.path.join(MOD, 'vrklines.txt'), 'w', encoding='utf-8') as f: f.write('\n'.join(data) + '\n')
    if snd:
        with open(os.path.join(MOD, 'sndinfo.vrk'), 'a', encoding='utf-8') as f: f.write('\n'.join(snd) + '\n')
    return got


# ---------------------------------------------------------------- checks
STATE_RE = re.compile(r'^\s*([A-Z0-9_]{4})\s+([A-Z\[\]\\]+)\s+-?\d+\b')


def check_references(names):
    """Every SPRITE+FRAME used in a ZScript state, every Inventory.Icon and DrawImage name, must exist."""
    have_sprite_frames = {}
    for n in names['sprites']:
        base, fr, rot = n[:4], n[4], n[5:]
        have_sprite_frames.setdefault((base, fr), set()).add(rot)
    errors = []
    for (base, fr), rots in have_sprite_frames.items():
        if not (rots == {'0'} or rots == {str(i) for i in range(1, 9)}):
            errors.append(f'sprite {base}{fr} has rotations {sorted(rots)} (needs 0 or all of 1-8)')
    zs = []
    for dp, dn, fn in os.walk(MOD):
        for f in fn:
            if f.endswith('.zs'): zs.append(os.path.join(dp, f))
    used = 0
    for path in zs:
        for ln_no, line in enumerate(open(path, encoding='utf-8'), 1):
            code = line.split('//')[0]
            m = STATE_RE.match(code)
            if m and m.group(1) != 'TNT1':
                for fr in m.group(2):
                    if fr in '[]\\': continue
                    used += 1
                    if (m.group(1), fr) not in have_sprite_frames:
                        errors.append(f'{os.path.basename(path)}:{ln_no}: sprite {m.group(1)} frame {fr} not in pk3')
            for icon in re.findall(r'Inventory\.Icon\s+"([A-Z0-9]+)"', code):
                if icon not in names['all']:
                    errors.append(f'{os.path.basename(path)}:{ln_no}: icon {icon} not in pk3')
            for img in re.findall(r'DrawImage\("([A-Z0-9_]+)"', code):
                if img not in names['all'] and img not in names['texdefs']:
                    errors.append(f'{os.path.basename(path)}:{ln_no}: graphic {img} not in pk3')
            for img in re.findall(r'(?:CheckForTexture|GFX)\("([A-Z0-9_]+)"\s*,', code):
                if img not in names['all'] and img not in names['texdefs']:
                    errors.append(f'{os.path.basename(path)}:{ln_no}: graphic {img} not in pk3')
    required = ['VSTBAR', 'VCHEW0', 'VCHEW4', 'STFST01', 'STFGOD0', 'STFDEAD0', 'VAUDF0', 'VAUDF5']
    required += [p['lump'] for p in A.PORTRAITS] + [l for l, _ in A.STILLS]
    for g in required:
        if g not in names['all'] and g not in names['texdefs']: errors.append(f'graphic {g} missing')
    return errors, used


def lump_names():
    out = {'sprites': [], 'all': set(), 'texdefs': {t[0] for t in TEXDEFS} | set(P4_TEXDEFS)}
    for sub in ('sprites', 'graphics', 'textures', 'flats', 'music', 'patches'):
        d = os.path.join(MOD, sub)
        if not os.path.isdir(d): continue
        for f in os.listdir(d):
            n = os.path.splitext(f)[0]
            if len(n) > 8: raise SystemExit(f'lump name too long: {sub}/{f}')
            if n != n.upper(): raise SystemExit(f'lump name not upper case: {sub}/{f}')
            if sub == 'sprites': out['sprites'].append(n)
            out['all'].add(n)
    return out


# ---------------------------------------------------------------- zip
def make_zip(dest):
    tmp = dest + '.tmp'
    files = []
    for dp, dn, fn in os.walk(MOD):
        dn.sort()
        for f in sorted(fn):
            if f.lower().endswith(('.md', '.bak', '.tmp')): continue
            full = os.path.join(dp, f); rel = os.path.relpath(full, MOD).replace('\\', '/')
            files.append((rel, full))
    lite = lite_oggs([full for rel, full in files if rel.startswith('sounds/') and rel.endswith('.ogg')])
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as z:
        for rel, full in files:
            z.write(lite.get(full, full), rel)
    os.replace(tmp, dest)
    return files


# b9: the website takes no file over 100 MB. Spoken clips (sounds/lines, sounds/nar) arrive as mono 44.1 kHz Vorbis at
# 96 kb/s; for speech, mono 24 kHz Vorbis quality 2 sounds the same and is about half the size. The packaged copy is
# made once per source file (cache: build/ogg_lite, keyed by name, size and time) and the source is never touched.
# Music (music/) is left as it is. With no ffmpeg on the PC the clips are packaged unchanged.
OGG_LITE = os.path.join(ROOT, 'build', 'ogg_lite')


def lite_oggs(paths):
    import subprocess, concurrent.futures
    ff = shutil.which('ffmpeg')
    if not ff:
        g = glob.glob(os.path.join(os.environ.get('LOCALAPPDATA', ''), 'Microsoft', 'WinGet', 'Packages', 'Gyan.FFmpeg*', '*', 'bin', 'ffmpeg.exe'))
        ff = g[0] if g else None
    if not ff:
        print('ogg lite: no ffmpeg found, spoken clips packaged unchanged'); return {}
    os.makedirs(OGG_LITE, exist_ok=True)
    out = {}

    def one(src):
        st = os.stat(src)
        dst = os.path.join(OGG_LITE, f'{os.path.splitext(os.path.basename(src))[0]}_{st.st_size}_{int(st.st_mtime)}.ogg')
        if not os.path.exists(dst):
            tmp = dst + '.part.ogg'
            r = subprocess.run([ff, '-v', 'error', '-y', '-i', src, '-ac', '1', '-ar', '24000', '-c:a', 'libvorbis',
                                '-q:a', '2', tmp], capture_output=True, timeout=120)
            if r.returncode != 0 or not os.path.exists(tmp) or os.path.getsize(tmp) < 200: return src, src
            os.replace(tmp, dst)
        return src, (dst if os.path.getsize(dst) < os.path.getsize(src) else src)
    with concurrent.futures.ThreadPoolExecutor(8) as ex:
        for s, d in ex.map(one, paths): out[s] = d
    saved = sum(os.path.getsize(s) - os.path.getsize(d) for s, d in out.items())
    print(f'ogg lite: {sum(1 for s, d in out.items() if s != d)} of {len(paths)} spoken clips packaged at mono 24 kHz, {saved / 1e6:.1f} MB saved')
    return out


def main():
    if not os.path.exists(os.path.join(MOD, 'maps', 'MAP01.wad')):
        raise SystemExit('mod/maps/MAP01.wad missing: run  python -I tools/build_map.py  first')
    for sub in GENERATED_DIRS:
        d = os.path.join(MOD, sub)
        if os.path.isdir(d): shutil.rmtree(d)
    for f in GENERATED_FILES:
        if os.path.exists(os.path.join(MOD, f)): os.remove(os.path.join(MOD, f))
    # dev26: --hires-src also writes 1.5x twins of the walls and flats the builders compose to build/hires_src (read by
    # tools/make_hires.py through tools/build_hires_pk3.py); without it nothing extra is computed and mod/ is the same
    if '--hires-src' in sys.argv: HR.enable(ROOT, MOD, os.path.join(BUILD, 'hires_src'))
    import inbuild_art; inbuild_art.main()                                        # b8: the 17 refused sheets made in the build (art/game/<ID>/MADE_IN_BUILD.txt)
    build_sprites(); build_graphics(); build_textures()
    import oa_assets; oa_assets.build(sys.modules[__name__])                      # OA: On Air (MAP09), Lexie and Rikki (data in tools/onair)
    import build_p2_assets; build_p2_assets.build(sys.modules[__name__])          # P2: Part 2 sprites, graphics, textures
    import build_cousin_variety; build_cousin_variety.build(sys.modules[__name__])
    import po_assets; po_assets.build(sys.modules[__name__])                      # PO: the Passport Office
    import build_p4_assets as P4; P4.build(sys.modules[__name__])                 # P4: the Kitchen (textures.p4)
    P6.build(sys.modules[__name__])                                               # P6: Part 6 procedural pictures
    music_got, music_missing = build_music()
    nar_got, nar_missing = build_narration()
    line_got = build_line_voices()
    oa_assets.after_narration(sys.modules[__name__])                              # OA: On Air captions, Lexie's and Rikki's clips
    import build_p3_assets as P3A; P3A.build(sys.modules[__name__])               # P3: Scandinavia (MAP03) and the duel (MAP11): pictures, textures.p3, captions (after vrknarr.txt)
    import build_p5 as P5; P5.B = sys.modules[__name__]                           # P5: Truth to Power's pictures
    P5.build_art_sprites(); P5.build_people(); P5.build_props(); P5.build_textures(); P5.build_graphics()
    import ui_d23_assets; ui_d23_assets.build(sys.modules[__name__])              # dev23: the drawn UI pictures (VrkUiPic, d23_ui.zs)
    import ktv_assets; ktv_assets.build(sys.modules[__name__])                    # KTV: Kevin TV's fifteen channel stills (dev18)
    import flv_props_art; flv_props_art.build(sys.modules[__name__])              # dev34: the FLAVOUR radios, newspaper boxes and plaques (FLRD FLRW FLNB FLPQ)
    PQ.build(sys.modules[__name__])                                               # PQ: the Ministry of Conformity (dev14)
    import build_t6_assets; build_t6_assets.build(sys.modules[__name__])
    import build_toronto_drawn; build_toronto_drawn.build(sys.modules[__name__])
    DP.build(sys.modules[__name__])                                               # DP: the Doom pass's stand-ins and textures (after everything it may draw over)
    import build_fp_weapons as FPW; procedural.append(f'{FPW.install(MOD)} first-person gun and blade frames that point forward (dev27: tools/fp_weapons, made by tools/build_fp_weapons.py)')   # dev27: over DP's weapon lumps
    import build_cs24; build_cs24.OUT = os.path.join(MOD, 'graphics'); build_cs24.build()   # CS24 (dev24, merged by dev25): the 24 stop-motion shot pictures C24*.jpg (stand-ins until BATCH20)
    import build_cs31; build_cs31.OUT = os.path.join(MOD, 'graphics'); build_cs31.build()
    import make_pipe_art; make_pipe_art.main(MOD)                                 # dev17 fix 12 (merged by dev25): the boiling-water pipes (D7PI A whole, B burst)
    import d33_post_art; d33_post_art.main(MOD)
    import build_d21_assets as D21; D21.B = sys.modules[__name__]; D21.main()     # dev21 (merged by dev25): relatives, Canadian cars, the Son's room, postcard, TV frames, bus stop (overwrites P4CR*, TELEA0, BUSSA0 on purpose)
    # HUD (dev19, merged by b10): the bar, ring, brochure pictures (graphics/HZ*.png) and the handwriting font (Caveat, OFL;
    # licence shipped as mod/credits/caveat-OFL.txt) into fonts/vhand (fonts/ is regenerated by every build)
    import build_hud_assets; build_hud_assets.main(MOD)
    import build_diary_assets; build_diary_assets.main(MOD)                       # DIARY (dev20, merged by dev25): graphics DY*.png, GZ*.png
    if os.path.exists(os.path.join(MOD, 'hud_standins.txt')): shutil.move(os.path.join(MOD, 'hud_standins.txt'), os.path.join(BUILD, 'hud_standins.txt'))
    import subprocess
    subprocess.run([sys.executable, '-I', os.path.join(ROOT, 'tools', 'make_hand_font.py'),
                    os.path.join(ROOT, 'third_party', 'fonts', 'caveat', 'Caveat-VariableFont_wght.ttf'), MOD], check=True)
    import b22_cards; b22_cards.build(sys.modules[__name__])                      # dev22: handwritten cards (CARD_<KEY>, only the ones checked word for word)
    import build_hot_assets; build_hot_assets.main(MOD)                           # dev28: the hotline's pictures (batch 25) cut from art/raw
    import build_campaign_drawn; build_campaign_drawn.build(sys.modules[__name__])
    import build_spike_pit; build_spike_pit.build(sys.modules[__name__])
    import build_rare_items; build_rare_items.build(sys.modules[__name__])
    import build_achievement_art; build_achievement_art.build(sys.modules[__name__])
    import build_ability_art; build_ability_art.build(sys.modules[__name__])
    import build_wall_tv; build_wall_tv.build(sys.modules[__name__])
    import build_finishers; build_finishers.build(sys.modules[__name__])
    import build_enemy_tactics; build_enemy_tactics.build(sys.modules[__name__])
    import build_vent_routes; build_vent_routes.build(sys.modules[__name__])
    import build_utility_items; build_utility_items.build(sys.modules[__name__])
    import build_secret_icons; build_secret_icons.build(sys.modules[__name__])
    import build_pm_bout_art; build_pm_bout_art.build(sys.modules[__name__])
    HR.finish()                                                                     # dev26: build/hires_src/manifest.json (only with --hires-src)
    names = lump_names()
    errors, used = check_references(names)
    if errors:
        print('\n'.join('ERROR ' + e for e in errors))
        raise SystemExit(f'{len(errors)} reference errors: pk3 not written')
    os.makedirs(BUILD, exist_ok=True)
    dest = os.path.join(BUILD, OUT_NAME)
    files = make_zip(dest)
    # manifest + placeholder list
    with zipfile.ZipFile(dest) as z:
        info = sorted(z.infolist(), key=lambda i: i.filename)
    with open(os.path.join(BUILD, 'manifest.txt'), 'w', encoding='utf-8') as f:
        for i in info: f.write(f'{i.file_size:>9}  {i.filename}\n')
    with open(os.path.join(BUILD, 'placeholders.txt'), 'w', encoding='utf-8') as f:
        for lump, src in placeholders: f.write(f'{lump:<9} {src}\n')
        mib = os.path.join(BUILD, 'madeinbuild.txt')        # b8: sheets made in the build, to be replaced by real pictures
        if os.path.exists(mib):
            f.write('# made in build (tools/inbuild_art.py): a real picture under this id in art/raw replaces it once sliced\n')
            f.write(open(mib, encoding='utf-8').read())
    copied = False
    if os.path.isdir(WEB_WAD):
        # b10: the site takes no file over 100 MB: the build is shipped as three files (tools/split_pk3.py):
        # OUT_NAME (code, maps, text, sounds), *_art.pk3 (sprites, textures), *_gfx.pk3 (stills, UI pictures).
        # Test with ?build=<name without .pk3>. build/<OUT_NAME> stays the whole game in one file for the tools.
        import split_pk3; split_pk3.split(dest, os.path.join(WEB_WAD, OUT_NAME)); copied = True
    # report
    real_sprites = len(A.SPRITES) - sum(1 for l, _ in placeholders if l in {s['lump'] for s in A.SPRITES})
    print(f'pk3: {dest}  ({os.path.getsize(dest):,} bytes, {len(files)} files)' + (f'  -> copied to web/engine/wad/{OUT_NAME}' if copied else ''))
    print(f'sprites: {len(A.SPRITES)} lumps from art ({real_sprites} real, {len(A.SPRITES) - real_sprites} placeholders); '
          f'{used} sprite-frame references in ZScript checked')
    print('procedural: ' + ', '.join(procedural))
    print(f'music ({"mid" if USE_MIDI else "ogg"}): packaged {music_got or "none"}; not found {music_missing or "none"}')
    print(f'character voices: packaged {len(line_got)} of the lines in voice/lines_ep1.json (voice/out/lines)')
    print(f'narration and tips: packaged {len(nar_got)} clips as vrk/nar/<ID>' + (f'; caption only (no clip yet): {nar_missing}' if nar_missing else ''))
    by_sheet = {}
    for lump, src in placeholders:
        by_sheet.setdefault(src.split('/')[0], []).append(lump)
    print(f'PLACEHOLDERS USED: {len(placeholders)} lumps (full list in build/placeholders.txt)')
    for sid in sorted(by_sheet):
        ls = by_sheet[sid]
        print(f'  {sid:<14} {len(ls):>3}: ' + (' '.join(ls) if len(ls) <= 8 else ' '.join(ls[:6]) + f' ... {ls[-1]}'))


if __name__ == '__main__':
    main()
