"""Part 3 (Undisclosed Location: Scandinavia, MAP03): the pictures, textures and caption data this level adds.

Called by tools/build_pk3.py (main, after build_textures) with the build_pk3 module itself, so it can use the same
anchors, grAb offsets and placeholder drawing.  Everything it writes has a P3 name:
  sprites  P3JK Jake, P3BR bear, P3CL Vran in the grey cloak, P3DM the inner demon (grey Vran), P3WV wolverine,
           P3FX beam and manifestation, P3IT forest things and food, P3SB snowball, P3LG thrown log, P3ST the staff
  graphics P3F* the cloak-stage status-bar face (mugshot prefix P3F), P3NT/P3NL/P3JT/P3JL thinking and landed faces,
           P3CRAV / P3CRAVF the craving bubble, P3CSFIRE / P3CSCLK cutscene stills
  textures P3SNOW P3ICE P3PINES P3REDCB P3CABIN P3BARK P3STMPF P3ROCK P3NET P3ROOF P3WOODF P3DSKY P3NSKY P3DOOR
           P3CEIL P3LOGF P3BOARD
  lumps    textures.p3 (TEXTURES for the high-resolution faces), vrknarr_p3.txt (captions for Vran's narration,
           read by VrkP3Handler; no recordings yet, so every line is caption-only)
Pictures that are not drawn yet get labelled stand-ins (see dev3/ART_NEEDED.md).
"""
import os, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import hires15 as HR        # dev26: 1.5x twins (only with build_pk3.py --hires-src)

B = None            # the build_pk3 module
GAME = SPR = MOD = DEV = None
TEXDEFS = []
made = []


def cell(sid, c):
    p = os.path.join(GAME, sid, c + '.png')
    return Image.open(p).convert('RGBA') if os.path.exists(p) else None


def hi(sid, c):
    p = os.path.join(SPR, sid, c + '.png')
    if os.path.exists(p): return Image.open(p).convert('RGBA')
    return cell(sid, c)


def put_sprite(lump, im, kind, anc=None):
    if anc is None: anc = B.anchor(kind, im)
    B.write(os.path.join(MOD, 'sprites', lump + '.png'), B.png_bytes(im, anc))


ROT = ['front', 'frontleft', 'left', 'backleft', 'back', 'backright', 'right', 'frontright']


def sheet8(base, fr, sid, ph, fx=None):
    """Eight rotations from an art sheet (shared anchor), or the labelled placeholder."""
    cells = [cell(sid, c) for c in ROT]
    if all(c is not None for c in cells):
        if fx: cells = [fx(c) for c in cells]
        pts = [B.anchor('actor8', c) for c in cells]
        anc = (float(np.median([p[0] for p in pts])), float(np.median([p[1] for p in pts])))
        for i, c in enumerate(cells):
            put_sprite(f'{base}{fr}{i + 1}', c, 'actor8', anc)
        return True
    for i in range(8):
        im = B.placeholder(f'{base}{fr}{i + 1}', (sid, ROT[i]), ph, 'actor8')
        put_sprite(f'{base}{fr}{i + 1}', im, 'actor8', (im.width / 2, im.height))
    return False


def one(lump, sid, c, kind, ph, fx=None):
    im = cell(sid, c)
    if im is None:
        im = B.placeholder(lump, (sid, c), ph, kind)
        put_sprite(lump, im, kind, (im.width / 2, im.height if kind != 'shots' else im.height / 2))
        return False
    if fx: im = fx(im)
    put_sprite(lump, im, kind)
    return True


# ------------------------------------------------------------------------------------------------ the demon
def demon_fx(im, hunch=0.86, unstar=False):
    """Vran in grey: desaturated, a cold blue-grey cast, darker, hunched (squashed a little), pale eyes are left."""
    a = np.array(im).astype(np.float32)
    if unstar:   # the knock-out frames have yellow stars drawn over the head: take them out for the sitting frame
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        top = np.zeros(a.shape[:2], bool); top[: int(a.shape[0] * 0.35)] = True
        yellow = (r > 150) & (g > 120) & (b < 110) & ((r - b) > 70) & top
        a[yellow, 3] = 0
    lum = 0.30 * a[..., 0] + 0.59 * a[..., 1] + 0.11 * a[..., 2]
    lum = 18 + lum * 0.62
    a[..., 0] = lum * 0.92; a[..., 1] = lum * 0.96; a[..., 2] = lum * 1.08
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
    w, h = out.size
    nh = max(1, int(round(h * hunch)))
    out = out.resize((w, nh), Image.LANCZOS)
    base = Image.new('RGBA', (w, h), (0, 0, 0, 0)); base.alpha_composite(out, (0, h - nh))
    return base


def build_demon():
    """P3DM: A walk_a, B walk_b, C attack, D standing behind the tree (8 angles); E pain (8); F..K down 1..6;
    L sitting in the snow (8 angles). The drawn DEMON_* sheets when they are cut; otherwise Vran's ordinary-stage
    sprites turned grey and hunched."""
    drawn = all(cell('DEMON_WALK_A', c) is not None for c in ROT)
    if drawn:
        for fr, sid in zip('ABCD', ['DEMON_WALK_A', 'DEMON_WALK_B', 'DEMON_ATTACK', 'DEMON_HIDE']):
            if not sheet8('P3DM', fr, sid, (52, 112)): sheet8('P3DM', fr, 'DEMON_WALK_A', (52, 112))
        sheet8('P3DM', 'E', 'DEMON_WALK_A', (52, 112))               # no eight-angle pain sheet: never shown in play
        for fr, c in zip('FGHIJK', ['die1', 'die2', 'die3', 'die4', 'die5', 'die5']):
            one(f'P3DM{fr}0', 'DEMON_DOWN', c, 'seq', (112, 112))
        if not sheet8('P3DM', 'L', 'DEMON_SIT', (52, 112)): pass
        made.append('P3DM (the demon: DEMON_* sheets)')
        return
    for fr, sid in zip('ABCD', ['N_WALK_A', 'N_WALK_B', 'N_PUNCH', 'N_STAND']):
        sheet8('P3DM', fr, sid, (52, 112), demon_fx)
    sheet8('P3DM', 'E', 'N_PAIN', (52, 112), demon_fx)
    for fr, c in zip('FGHIJK', ['die1', 'die2', 'die3', 'die4', 'die5', 'die6']):
        one(f'P3DM{fr}0', 'N_DOWN', c, 'seq', (112, 112), demon_fx)
    # L: sitting in the snow (no stars), from the kneeling frame (the same picture from every side)
    im = cell('N_DOWN', 'die3')
    for i in range(8):
        if im is None: break
        put_sprite(f'P3DML{i + 1}', demon_fx(im, 0.86, True), 'seq')


# ------------------------------------------------------------------------------------------------ procedural bits
def glow_dot(size, core=(255, 255, 255), edge=(150, 200, 255)):
    n = size
    yy, xx = np.mgrid[0:n, 0:n]
    r = np.sqrt(((xx - (n - 1) / 2) / (n / 2)) ** 2 + ((yy - (n - 1) / 2) / (n / 2)) ** 2)
    a = np.clip(1 - r, 0, 1) ** 1.6
    g = np.zeros((n, n, 4), np.uint8)
    t = np.clip(1 - r * 1.8, 0, 1)
    for k in range(3): g[..., k] = (core[k] * t + edge[k] * (1 - t)).astype(np.uint8)
    g[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(g, 'RGBA')


def snowball(burst):
    im = Image.new('RGBA', (32, 32), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    if not burst:
        d.ellipse([8, 8, 23, 23], fill=(245, 248, 255, 255), outline=(170, 185, 210, 255))
        d.ellipse([11, 10, 16, 14], fill=(255, 255, 255, 255))
    else:
        rng = np.random.default_rng(burst)
        for _ in range(14):
            x, y = rng.integers(2, 29, 2); s = rng.integers(2, 5)
            d.ellipse([x - s, y - s, x + s, y + s], fill=(240, 245, 255, 230))
    return im


def mood_board():
    """The mood board on the cabin wall: cork, three pinned pictures, PUNANY HAS NO WEAKNESS. across the top."""
    W, H = 128, 96
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W - 1, H - 1], fill=(92, 60, 34, 255))
    d.rectangle([4, 4, W - 5, H - 5], fill=(186, 140, 88, 255))
    rng = np.random.default_rng(5)
    for _ in range(260):
        x, y = rng.integers(5, W - 5), rng.integers(5, H - 5)
        d.point((int(x), int(y)), fill=(150, 108, 64, 255))
    d.rectangle([7, 7, W - 8, 25], fill=(250, 248, 240, 255))
    f = B.font(10)
    txt1, txt2 = 'PUNANY HAS', 'NO WEAKNESS.'
    for i, t in enumerate((txt1, txt2)):
        w = f.getbbox(t)[2] if f else len(t) * 6
        d.text(((W - w) / 2, 6 + i * 9), t, fill=(20, 20, 24, 255), font=f)
    # pictures: a polar bear, a barbell, Jake's face
    d.rectangle([10, 32, 44, 66], fill=(210, 225, 235, 255)); d.ellipse([16, 42, 38, 60], fill=(245, 245, 240, 255))
    d.ellipse([30, 38, 40, 48], fill=(245, 245, 240, 255)); d.point((36, 42), fill=(0, 0, 0, 255))
    d.rectangle([50, 36, 82, 62], fill=(240, 236, 220, 255)); d.line([(54, 49), (78, 49)], fill=(40, 40, 40, 255), width=2)
    d.rectangle([53, 43, 57, 55], fill=(30, 30, 30, 255)); d.rectangle([75, 43, 79, 55], fill=(30, 30, 30, 255))
    j = cell('JAKE_FACES', 'stern')
    if j is not None:
        j = j.resize((30, 32), Image.LANCZOS)
        d.rectangle([88, 32, 120, 66], fill=(250, 250, 250, 255)); im.alpha_composite(j, (89, 33))
    for x, y in ((27, 32), (66, 36), (104, 32)): d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(200, 30, 30, 255))
    d.text((10, 72), 'BEEF 2X DAY', fill=(60, 30, 20, 255), font=B.font(9))
    return im


def build_sprites():
    # Jake: A walk_a, B stand, C walk_b, D punch, E lunge, F throw, G shout, H pain (8 angles); I..N down 1..6
    for fr, sid in zip('ABCDEFGH', ['JAKE_WALK_A', 'JAKE_STAND', 'JAKE_WALK_B', 'JAKE_PUNCH', 'JAKE_LUNGE',
                                     'JAKE_THROW', 'JAKE_SHOUT', 'JAKE_PAIN']):
        sheet8('P3JK', fr, sid, (52, 112))
    for fr, c in zip('IJKLMN', ['die1', 'die2', 'die3', 'die4', 'die5', 'die6']):
        one(f'P3JK{fr}0', 'JAKE_DOWN', c, 'seq', (112, 112))
    # the bear: A walk_a, B walk_b, C attack (8); D pain, E..I down 1..5 (E crouch, F sitting up, I asleep)
    for fr, sid in zip('ABC', ['BEAR_WALK_A', 'BEAR_WALK_B', 'BEAR_ATTACK']):
        sheet8('P3BR', fr, sid, (120, 112))
    one('P3BRD0', 'BEAR_DOWN', 'pain', 'seq', (112, 112))
    for fr, c in zip('EFGHI', ['die1', 'die2', 'die3', 'die4', 'die5']):
        one(f'P3BR{fr}0', 'BEAR_DOWN', c, 'seq', (112, 112))
    # Vran in the grey cloak (the junior wizard): the same letters as VRNN so the sprite can be swapped in place:
    # A walk_a, B stand, C walk_b, D stand, E cast, F cast, G pain (8); H..M down
    for fr, sid in zip('ABCDEFG', ['VRANAK_WALK_A', 'VRANAK_STAND', 'VRANAK_WALK_B', 'VRANAK_STAND', 'VRANAK_CAST',
                                    'VRANAK_CAST', 'VRANAK_PAIN']):
        sheet8('P3CL', fr, sid, (52, 112))
    for fr, c in zip('HIJKLM', ['die1', 'die2', 'die3', 'die4', 'die5', 'die6']):
        one(f'P3CL{fr}0', 'VRANAK_DEATH', c, 'seq', (112, 112))
    build_demon()
    # the wolverine: real art when it exists (WOLVERINE_WALK_A/B, eight angles), otherwise a labelled flat figure
    if not sheet8('P3WV', 'A', 'WOLVERINE_PROWL', (64, 40)):          # b6: WOLVERINE_WALK_A was drawn as WOLVERINE_PROWL
        pass
    sheet8('P3WV', 'B', 'WOLVERINE_WALK_B', (64, 40))
    # the wild (labelled stand-ins until drawn: ART_NEEDED.md): A walk_a, B walk_b, C attack (8 angles), D down
    for base, sid, size in (('P3DG', 'WILDDOG', (64, 44)), ('P3WF', 'WOLF', (76, 52)), ('P3HN', 'HUNTER', (52, 112)),
                            ('P3BF', 'BIGFOOT', (96, 176))):
        for fr, part in zip('ABC', ('WALK_A', 'WALK_B', 'ATTACK')):
            sheet8(base, fr, f'{sid}_{part}', size)
        one(f'{base}D0', f'{sid}_DOWN', 'down', 'seq', (size[1], size[0]) if size[1] > size[0] else size)
    # The beef (playtest five: "there's no picture of the beef ... there's just some of the Indian food"): the 'dinner'
    # cell of ITEMS_FOOD2 is a thali. Until ITEMS_BEEF is drawn the build draws its own: a steak on a white plate.
    bf = cell('ITEMS_BEEF', 'beef')
    if bf is None:
        bf = Image.new('RGBA', (48, 34), (0, 0, 0, 0)); d = ImageDraw.Draw(bf)
        d.ellipse([1, 8, 46, 32], fill=(232, 232, 226, 255), outline=(150, 150, 146, 255))
        d.ellipse([6, 11, 41, 28], fill=(214, 214, 208, 255))
        d.polygon([(10, 20), (14, 12), (24, 9), (35, 11), (39, 18), (34, 25), (22, 27), (13, 25)], fill=(112, 52, 34, 255), outline=(66, 28, 18, 255))
        d.line([(16, 15), (30, 13)], fill=(150, 78, 52, 255), width=2)
        d.line([(15, 21), (33, 19)], fill=(84, 38, 24, 255), width=1)
        d.ellipse([29, 20, 35, 24], fill=(236, 214, 150, 255))
        made.append('P3ITL0 (beef on a plate: drawn by the build until ITEMS_BEEF)')
    put_sprite('P3ITL0', bf, 'items', (bf.width / 2, bf.height))
    # dev3 2h (merged by dev25): the demon's bar (UI_DEMONBAR: the frame, and his face in each state, cut to the face): graphics P3DBFRM, P3DB<state>
    for lump, c in (('P3DBFRM', 'frame'), ('P3DBANG', 'angry'), ('P3DBTIR', 'tiring'), ('P3DBOPN', 'open'), ('P3DBKNL', 'kneeling')):
        im = cell('UI_DEMONBAR', c)
        if im is None: continue
        if c != 'frame':
            bb = im.split()[3].getbbox()
            if bb: im = im.crop(bb)
        B.write(os.path.join(MOD, 'graphics', lump + '.png'), B.png_bytes(im)); made.append(lump + ' (UI_DEMONBAR ' + c + ')')
    # the hint arrow (drawn by the build: a yellow arrow pointing down)
    ar = Image.new('RGBA', (40, 56), (0, 0, 0, 0)); d = ImageDraw.Draw(ar)
    d.polygon([(13, 2), (27, 2), (27, 30), (38, 30), (20, 54), (2, 30), (13, 30)], fill=(250, 214, 60, 255), outline=(96, 66, 10, 255))
    d.line([(16, 5), (16, 30)], fill=(255, 240, 150, 255), width=2)
    put_sprite('P3ARA0', ar, 'items', (20, 56)); made.append('P3ARA0 (hint arrow)')
    # the wood shed: ITEMS_SHED when drawn; until then (b11, QA2) a plain red-timber shed with a dark doorway, no words.
    # dev34: the drawn shed (3 Dec) comes from the full-size cut (art/sprites) brought down to 200 pixels tall; VrkP3Shed
    # shows it at Scale 0.5, so it stands 100 units high (a man is 56) on the snow beside the red cabin.
    shed = hi('ITEMS_SHED', 'shed')
    if shed is not None:
        bb = shed.getbbox()
        if bb: shed = shed.crop(bb)
        th = 200
        shed = B.hard_resize(shed, (max(1, round(shed.width * th / shed.height)), th))
        put_sprite('P3SHA0', shed, 'items')
        made.append(f'P3SHA0 (ITEMS_SHED, {shed.width}x{shed.height})')
    else:
        import random as _r
        from PIL import Image as _I, ImageDraw as _D
        rnd = _r.Random(7); sw_, sh_ = 176, 150; roof = int(sh_ * 0.28)
        sh = _I.new('RGBA', (sw_, sh_), (0, 0, 0, 0)); sd = _D.Draw(sh)
        sd.polygon([(4, roof), (sw_ // 2, 4), (sw_ - 4, roof)], fill=(58, 34, 28, 255))                  # the roof
        for x in range(10, sw_ - 10, 12):                                                                 # red planks
            sd.rectangle([x, roof, x + 11, sh_ - 1], fill=(128 + rnd.randint(-14, 14), 40 + rnd.randint(-8, 8), 30 + rnd.randint(-6, 6), 255))
            sd.line([x, roof, x, sh_ - 1], fill=(62, 22, 18, 255))
        sd.rectangle([sw_ // 2 - 24, int(sh_ * 0.45), sw_ // 2 + 24, sh_ - 1], fill=(22, 14, 12, 255))   # the dark doorway
        sd.rectangle([8, roof, sw_ - 9, roof + 5], fill=(70, 30, 24, 255))
        sh = sh.resize((sw_ * 2, sh_ * 2), _I.NEAREST)                  # dev34: VrkP3Shed is at Scale 0.5 now
        put_sprite('P3SHA0', sh, 'items', (sw_, sh_ * 2))
        B.placeholders.append(('P3SHA0', 'ITEMS_SHED/shed (drawn stand-in, no label)'))
    # beam and manifestation: A fade, B full, C gather, D thin; E..H manifest 1..4; I the beam's glowing dot
    for fr, c in zip('ABCD', ['fade', 'full', 'gather', 'thin']):
        one(f'P3FX{fr}0', 'FX_BEAM', c, 'items', (60, 112))
    for fr, c in zip('EFGH', ['f1', 'f2', 'f3', 'f4']):
        one(f'P3FX{fr}0', 'FX_MANIFEST', c, 'shots', (106, 112))
    put_sprite('P3FXI0', glow_dot(24), 'shots', (12, 12)); made.append('P3FXI0 (beam dot)')
    put_sprite('P3FXJ0', glow_dot(48, (255, 255, 255), (120, 190, 255)), 'shots', (24, 24)); made.append('P3FXJ0 (beam flare)')
    # forest things and Scandinavian food
    for fr, c in zip('ABCDEFGH', ['pine', 'birch', 'stump', 'logpile', 'boulder', 'campfire', 'runestone', 'dummy']):
        one(f'P3IT{fr}0', 'ITEMS_FOREST', c, 'items', (48, 64))
    for fr, c in zip('IJKM', ['tea', 'dill', 'hotchoc', 'coffee']):                # (L, the beef, is drawn above)
        one(f'P3IT{fr}0', 'ITEMS_FOOD2', c, 'items', (48, 48))
    mb = cell('ITEMS_MOODBOARD', 'board')
    if mb is None: raise FileNotFoundError('ITEMS_MOODBOARD/board.png')
    mb = mb.crop(mb.getchannel('A').getbbox())
    mb.thumbnail((128, 96), Image.Resampling.LANCZOS)
    put_sprite('P3ITN0', mb, 'items', (mb.width / 2, mb.height)); made.append('P3ITN0 (drawn ITEMS_MOODBOARD)')
    # snowball (A B flying, C D burst); thrown log from SHOTS_JAKE
    for fr, k in zip('ABCD', (0, 0, 1, 2)):
        im = snowball(k)
        if fr == 'B': im = im.rotate(90)
        put_sprite(f'P3SB{fr}0', im, 'shots', (16, 16))
    made.append('P3SB (snowball)')
    for fr, c in zip('ABCD', ['log1', 'log2', 'log3', 'log4']):
        one(f'P3LG{fr}0', 'SHOTS_JAKE', c, 'shots', (56, 48))
    # a rock off the forest floor (SHOTS_JAKE rock1..4): A B flying, C D breaking
    for fr, c in zip('ABCD', ['rock1', 'rock2', 'rock3', 'rock4']):
        one(f'P3RK{fr}0', 'SHOTS_JAKE', c, 'shots', (40, 36))
    # The course marker uses the cut pole with its red rag.
    pl = cell('ITEMS_SCANDI3', 'pole')
    if pl is None: raise FileNotFoundError('ITEMS_SCANDI3/pole.png')
    pl = pl.crop(pl.getchannel('A').getbbox())
    pl.thumbnail((32, 100), Image.Resampling.LANCZOS)
    put_sprite('P3PLA0', pl, 'items', (pl.width / 2, pl.height)); made.append('P3PLA0 (drawn ITEMS_SCANDI3 pole)')
    # the oak staff in first person: A idle, B charge, C fire, D recoil (centred, like the old staffs)
    for fr, c in zip('ABCD', ['idle', 'charge', 'fire', 'recoil']):
        im = cell('STAFF_OAK', c)
        if im is None:
            im = B.placeholder(f'P3ST{fr}0', ('STAFF_OAK', c), (200, 200), 'weapon')
        f = B.A.WEAPON_SCALE
        nw, nh = max(1, round(im.width * f)), max(1, round(im.height * f))
        ax, _ = B.anchor('weapon', im)
        im = B.hard_resize(im, (nw, nh)); ax *= f
        cx = 196.0                                        # the staff hand comes in right of centre
        grab = (ax - cx, nh - (B.A.WEAPON_BOTTOM - 32))
        B.write(os.path.join(MOD, 'sprites', f'P3ST{fr}0.png'), B.png_bytes(im, grab))


# ------------------------------------------------------------------------------------------------ graphics
FACE_HIRES = 3


def face_graphic(lump, sid, c, n):
    """A status-bar face at 3x (high-resolution cut), shown at 48 units tall through textures.p3."""
    p = os.path.join(SPR, sid, c + '.png')
    if not os.path.exists(p): p = os.path.join(GAME, sid, c + '.png')
    if not os.path.exists(p):
        im = B.placeholder(lump, (sid, c), (56, 60), 'face')
        B.write(os.path.join(MOD, 'graphics', lump + '.png'), B.png_bytes(im)); return
    im = Image.open(p).convert('RGBA')
    th = 48 * FACE_HIRES
    im = im.resize((max(1, round(im.width * th / im.height)), th), Image.LANCZOS)
    patch = f'P3V{n:03d}'
    B.write(os.path.join(MOD, 'patches', patch + '.png'), B.png_bytes(im))
    TEXDEFS.append((lump, im.width, im.height, FACE_HIRES, patch))


def build_graphics():
    n = 0
    # the junior wizard's mugshot (the first art run's hero faces: grey cloak collar), prefix P3F
    for d in range(5):
        dd = min(d, 3)          # like the live build: the level-4 slots show the level-3 drawing
        for k, side in enumerate(['left', 'mid', 'right']):
            face_graphic(f'P3FST{d}{k}', 'FACE_LOOK', f'look{dd}_{side}', n); n += 1
        face_graphic(f'P3FTL{d}0', 'FACE_TURN', f'turnleft{dd}', n); n += 1
        face_graphic(f'P3FTR{d}0', 'FACE_TURN', f'turnright{dd}', n); n += 1
        face_graphic(f'P3FOUCH{d}', 'FACE_REACT', f'ouch{dd}', n); n += 1
        face_graphic(f'P3FEVL{d}', 'FACE_REACT', f'grin{dd}', n); n += 1
        face_graphic(f'P3FKILL{d}', 'FACE_REACT', f'rage{dd}', n); n += 1
        face_graphic(f'P3FCHW{d}', 'FACE_TURN', f'chew{dd}', n); n += 1
        # thinking and landed: ordinary (N_FACE_BEAM) and junior (J_FACE_BEAM)
        face_graphic(f'P3NT{d}', 'N_FACE_BEAM', f'think{dd}', n); n += 1
        face_graphic(f'P3NL{d}', 'N_FACE_BEAM', f'landed{dd}', n); n += 1
        face_graphic(f'P3JT{d}', 'J_FACE_BEAM', f'think{dd}', n); n += 1
        face_graphic(f'P3JL{d}', 'J_FACE_BEAM', f'landed{dd}', n); n += 1
    face_graphic('P3FGOD0', 'FACE_SPECIAL', 'god', n); n += 1
    face_graphic('P3FDEAD0', 'FACE_SPECIAL', 'dead', n); n += 1
    # the craving bubble with a burrito in it, and fed
    for lump, c in (('P3CRAV', 'bubble'), ('P3CRAVF', 'bubble_fed')):
        b = hi('UI_CRAVING', c)
        if b is None:
            b = B.placeholder(lump, ('UI_CRAVING', c), (64, 64), 'face')
        b = b.resize((96, round(96 * b.height / b.width)), Image.LANCZOS)
        bur = hi('ITEMS_FOOD', 'burrito_m')
        if bur is not None:
            bb = bur.crop(bur.getbbox()); s = 50 / bb.width
            bb = bb.resize((50, max(1, round(bb.height * s))), Image.LANCZOS)
            if c == 'bubble_fed':
                a = np.array(bb); a[..., 3] = (a[..., 3] * 0.45).astype(np.uint8); bb = Image.fromarray(a, 'RGBA')
            b.alpha_composite(bb, ((b.width - bb.width) // 2, max(0, (b.height - bb.height) // 2 - 4)))
        B.write(os.path.join(MOD, 'graphics', lump + '.png'), B.png_bytes(b))
    # cutscene stills: the drawn picture when it exists, else the labelled stand-in
    for lump, sid in (('P3CSFIRE', 'CS_FIRE'), ('P3CSCLK', 'CS_CLOAK')):
        im = B.load_game(sid, 'still')
        if im is None: im = B.still_placeholder(lump, sid)
        if im.size != (640, 427): im = im.resize((640, 427), Image.BOX)
        B.write(os.path.join(MOD, 'graphics', lump + '.png'), B.png_bytes(im))
    out = ['// generated by tools/build_p3_assets.py: Part 3 high-resolution faces shown at 48 units tall']
    for name, w, h, sc, patch in TEXDEFS:
        out.append(f'Graphic "{name}", {w}, {h}\n{{\n\tXScale {sc}.0\n\tYScale {sc}.0\n\tPatch "{patch}", 0, 0\n}}')
    with open(os.path.join(MOD, 'textures.p3'), 'w', encoding='utf-8') as f: f.write('\n'.join(out) + '\n')


# ------------------------------------------------------------------------------------------------ textures
def tex(sid, size):
    p = B.tex_source(sid, 'tex', size)
    return Image.open(p).convert('RGB').resize(size, Image.BOX) if p else None


def tex15(sid, size):
    """dev26: tex()'s 1.5x twin, from the full-size cut."""
    p = B.tex_source(sid, 'tex', size)
    return HR.resized(p, size) if p else None


def arr15(fn, im15):
    """dev26: a pixel-wise recolouring applied to the 1.5x twin (None stays None)."""
    return None if im15 is None else Image.fromarray(np.clip(fn(np.array(im15).astype(np.float32)), 0, 255).astype(np.uint8))


def save(folder, name, im, what, hi=None):
    if hi is not None: HR.put(folder, name, hi, what)          # dev26: its 1.5x twin (only computed when HR.ON)
    B.write(os.path.join(MOD, folder, name + '.png'), B.png_bytes(im.convert('RGB'))); made.append(f'{name} ({what})')


def snowify(im, amount):
    a = np.array(im).astype(np.float32)
    lum = a.mean(axis=2, keepdims=True)
    white = np.array([236, 242, 250], np.float32)
    out = a * (1 - amount) + (white * (0.78 + 0.22 * lum / 255)) * amount
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def noise_flat(size, base, var, seed, blur=1.2):
    rng = np.random.default_rng(seed)
    n = rng.normal(0, 1, (size, size)).astype(np.float32)
    im = Image.fromarray(np.clip(128 + n * 50, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur))
    n = (np.array(im).astype(np.float32) - 128) / 50
    a = np.zeros((size, size, 3), np.float32)
    for k in range(3): a[..., k] = base[k] + n * var[k]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def build_textures():
    rng = np.random.default_rng(31)
    # snow: the forest floor buried (a hint of needles and stones under it), plus sparkle
    ff = tex('TEX_FORESTFLOOR', (128, 128))
    snow = noise_flat(128, (226, 232, 242), (10, 10, 8), 3, 1.6)
    if ff is not None: snow = Image.blend(snow, snowify(ff, 0.9), 0.35)
    a = np.array(snow)
    for _ in range(90):
        x, y = rng.integers(0, 128, 2); a[y, x] = (255, 255, 255)
    real = tex('TEX_SNOW', (128, 128))
    snow = real if real is not None else Image.fromarray(a)
    snow15 = tex15('TEX_SNOW', (128, 128)) if HR.ON and real is not None else None     # dev26: 1.5x (None: no twin)
    save('flats', 'P3SNOW', snow, 'snow (TEX_SNOW)' if real is not None else 'snow', snow15)
    # trodden snow (paths, the yard, the ring): the same, greyer, with boot marks
    t = np.array(snow).astype(np.float32) * np.array([0.86, 0.88, 0.92])
    tr = Image.fromarray(np.clip(t, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(tr)
    tr1 = tr.copy() if snow15 is not None else None
    for _ in range(26):
        x, y = rng.integers(4, 120, 2)
        d.ellipse([int(x), int(y), int(x) + 5, int(y) + 9], fill=(176, 184, 198))
    save('flats', 'P3TROD', tr, 'trodden snow',
         HR.overlay(tr1, tr, arr15(lambda a: a * np.array([0.86, 0.88, 0.92]), snow15)) if snow15 is not None else None)
    # the side of a snow drift (the low steps in the open ground)
    dr = np.array(snow).astype(np.float32) * np.array([0.90, 0.93, 0.98])
    dr[96:] *= 0.94

    def drift15(a):                                           # dev26: the same at 1.5x (row 96 -> 144)
        a = a * np.array([0.90, 0.93, 0.98]); a[HR.hs(96):] *= 0.94; return a
    save('textures', 'P3DRIFT', Image.fromarray(np.clip(dr, 0, 255).astype(np.uint8)), 'snow drift side', arr15(drift15, snow15))
    # ice: pale blue-grey with cracks
    ice = noise_flat(128, (170, 196, 214), (14, 14, 12), 4, 3)
    d = ImageDraw.Draw(ice)
    for _ in range(9):
        x, y = rng.integers(0, 128, 2)
        for _ in range(5):
            nx, ny = x + rng.integers(-22, 23), y + rng.integers(-22, 23)
            d.line([(int(x), int(y)), (int(nx), int(ny))], fill=(230, 242, 250)); x, y = nx, ny
    for _ in range(14):
        x, y = rng.integers(4, 124, 2); r = rng.integers(1, 4)
        d.ellipse([int(x - r), int(y - r), int(x + r), int(y + r)], outline=(210, 228, 240))
    real = tex('TEX_ICE', (128, 128))
    save('flats', 'P3ICE', real if real is not None else ice, 'frozen stream (TEX_ICE)' if real is not None else 'frozen stream',
         tex15('TEX_ICE', (128, 128)) if HR.ON and real is not None else None)
    # pines in snow: the spruce wall, whitened at the top of each tree and on the ground
    sp = tex('TEX_SPRUCEWALL', (128, 128))
    sp15 = tex15('TEX_SPRUCEWALL', (128, 128)) if HR.ON and sp is not None else None    # dev26
    if sp is None: sp = noise_flat(128, (30, 60, 40), (10, 20, 10), 5)
    a = np.array(sp).astype(np.float32)
    lum = a.mean(axis=2)
    mask = (lum > np.percentile(lum, 70)).astype(np.float32)
    snowc = np.array([232, 238, 246], np.float32)
    a = a * (1 - 0.65 * mask[..., None]) + snowc * 0.65 * mask[..., None]
    a[112:] = a[112:] * 0.3 + snowc * 0.7

    def pines15(b, thr=float(np.percentile(lum, 70))):       # dev26: the 1x threshold, row 112 -> 168
        m = (b.mean(axis=2) > thr).astype(np.float32)[..., None]
        b = b * (1 - 0.65 * m) + snowc * 0.65 * m; b[HR.hs(112):] = b[HR.hs(112):] * 0.3 + snowc * 0.7; return b
    save('textures', 'P3PINES', Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), 'snowy pines (from TEX_SPRUCEWALL)',
         arr15(pines15, sp15))
    # red cabin: the log wall painted Falun red, white corner trim, snow on the bottom
    lw = tex('TEX_LOGWALL', (128, 128))
    if lw is None: lw = noise_flat(128, (110, 70, 40), (20, 14, 8), 6)
    a = np.array(lw).astype(np.float32)
    lum = a.mean(axis=2) / 255
    red = np.zeros_like(a); red[..., 0] = 60 + 140 * lum; red[..., 1] = 14 + 40 * lum; red[..., 2] = 12 + 34 * lum
    im = Image.fromarray(np.clip(red, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 5, 127], fill=(236, 232, 222)); d.rectangle([122, 0, 127, 127], fill=(236, 232, 222))
    real = tex('TEX_CABINRED', (128, 128))
    if real is not None: im = real
    red15 = tex15('TEX_CABINRED', (128, 128)) if HR.ON and real is not None else None   # dev26
    save('textures', 'P3REDCB', im, 'red cabin wall (TEX_CABINRED)' if real is not None else 'red cabin wall (from TEX_LOGWALL)', red15)
    # the cabin door on the red wall
    dr = im.copy(); d = ImageDraw.Draw(dr)
    d.rectangle([28, 24, 99, 127], fill=(70, 44, 26)); d.rectangle([28, 24, 99, 127], outline=(236, 232, 222), width=3)
    for x in (44, 62, 80): d.line([(x, 28), (x, 127)], fill=(52, 32, 18))
    d.ellipse([84, 78, 90, 84], fill=(190, 170, 120))
    save('textures', 'P3DOOR', dr, 'cabin door', HR.overlay(im, dr, red15) if red15 is not None else None)
    # inside the cabin: the log wall, warm
    a = np.array(lw).astype(np.float32) * np.array([1.08, 0.98, 0.86]) + 8
    real = tex('TEX_CABININ', (128, 128))
    save('textures', 'P3CABIN', real if real is not None else Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)),
         'cabin inside (TEX_CABININ)' if real is not None else 'cabin inside (TEX_LOGWALL warm)',
         tex15('TEX_CABININ', (128, 128)) if HR.ON and real is not None else None)
    # bark for the stump sides, rings for the tops, log top
    bark = noise_flat(64, (92, 64, 40), (22, 16, 10), 7, 0.8).resize((64, 64))
    d = ImageDraw.Draw(bark)
    for x in range(0, 64, 7): d.line([(x, 0), (x + rng.integers(-3, 4), 63)], fill=(58, 38, 22))
    save('textures', 'P3BARK', bark, 'bark')
    rings = Image.new('RGB', (64, 64), (176, 140, 96)); d = ImageDraw.Draw(rings)
    for r in range(30, 2, -4): d.ellipse([32 - r, 32 - r, 32 + r, 32 + r], outline=(140, 104, 66))
    d.ellipse([0, 0, 63, 63], outline=(92, 64, 40), width=3)
    rings = snowify(rings, 0.25)
    save('flats', 'P3STMPF', rings, 'stump top')
    logf = Image.new('RGB', (64, 64), (120, 86, 52)); d = ImageDraw.Draw(logf)
    for y in range(0, 64, 5): d.line([(0, y), (63, y + rng.integers(-1, 2))], fill=(92, 64, 38))
    save('flats', 'P3LOGF', snowify(logf, 0.3), 'log top')
    # ravine rock
    mr = tex('TEX_MOSSROCK', (128, 128))
    mr15 = tex15('TEX_MOSSROCK', (128, 128)) if HR.ON and mr is not None else None       # dev26
    if mr is None: mr = noise_flat(128, (110, 110, 110), (20, 20, 20), 8)
    save('textures', 'P3ROCK', snowify(mr, 0.18), 'ravine rock (TEX_MOSSROCK)', snowify(mr15, 0.18) if mr15 is not None else None)
    # the rope net on the climbing posts
    net = Image.new('RGB', (64, 64), (60, 46, 32)); d = ImageDraw.Draw(net)
    for k in range(-64, 64, 12):
        d.line([(k, 0), (k + 64, 64)], fill=(196, 168, 120), width=2); d.line([(k + 64, 0), (k, 64)], fill=(196, 168, 120), width=2)
    save('textures', 'P3NET', net, 'rope net')
    # snow-covered roof, plank floor, ceiling
    roof = snowify(noise_flat(64, (120, 40, 30), (10, 6, 6), 9), 0.85)
    save('flats', 'P3ROOF', roof, 'snowy roof')
    wf = Image.new('RGB', (64, 64), (128, 92, 58)); d = ImageDraw.Draw(wf)
    for y in range(0, 64, 16): d.line([(0, y), (63, y)], fill=(86, 60, 36), width=2)
    save('flats', 'P3WOODF', wf, 'plank floor')
    save('flats', 'P3CEIL', noise_flat(64, (84, 60, 40), (10, 8, 6), 10), 'cabin ceiling')
    # skies: a pale winter day over snowy pines, and the northern lights (TEX_NORDICSKY) for the night
    W, H = 512, 128
    sky = np.zeros((H, W, 3), np.float32)
    t = np.linspace(0, 1, H)[:, None]
    sky[..., 0] = 150 + 90 * t; sky[..., 1] = 176 + 64 * t; sky[..., 2] = 214 + 30 * t
    sk = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(sk)
    d.ellipse([380, 86, 412, 118], fill=(255, 226, 210))
    for x in range(0, W, 9):
        h = int(18 + 14 * abs(math.sin(x * 0.37)) + rng.integers(0, 8))
        d.polygon([(x - 7, H), (x + 7, H), (x, H - h)], fill=(40, 62, 56))
        d.polygon([(x - 3, H - h + 8), (x + 3, H - h + 8), (x, H - h)], fill=(226, 232, 240))
    save('textures', 'P3DSKY', sk, 'winter day sky')
    ns = tex('TEX_AURORANIGHT', (256, 256)); ns_sid = 'TEX_AURORANIGHT'
    if ns is None: ns = tex('TEX_NORDICSKY', (256, 256)); ns_sid = 'TEX_NORDICSKY'
    ns15 = None
    if ns is not None:
        ns = ns.resize((512, 256), Image.BOX).crop((0, 64, 512, 256)).resize((512, 128), Image.BOX)
        if HR.ON:                                              # dev26: the same stretch and crop at 1.5x
            F = HR.framed(B.tex_source(ns_sid, 'tex', (256, 256)))
            if F is not None:
                ns15 = F.convert('RGB').resize((768, 384), Image.BOX).crop((0, 96, 768, 384)).resize((768, 192), Image.BOX)
    else:
        ns = noise_flat(128, (10, 20, 40), (6, 20, 10), 11).resize((512, 128))
    save('textures', 'P3NSKY', ns, 'northern lights (TEX_NORDICSKY)', ns15)
    # the mood board as a wall texture too (beside the cabin door) is drawn as a sprite instead (it can go crooked)


# ------------------------------------------------------------------------------------------------ captions
def build_narration():
    """Vran's narration for this level, caption only until recorded: appended to the mod's vrknarr.txt (the same
    table episode one's lines are in), timed at about two and a half words a second like build_pk3's."""
    spec = os.path.join(DEV, 'voice', 'narration.json')               # dev3 copy
    if not os.path.exists(spec): spec = os.path.join(B.ROOT, 'voice', 'narration_p3.json')   # after the merge
    lines = json.load(open(spec, encoding='utf-8'))['lines'] if os.path.exists(spec) else []
    p = os.path.join(MOD, 'vrknarr.txt')
    data = [l for l in open(p, encoding='utf-8').read().splitlines() if not l.startswith(('P3_', 'DU_'))]
    p3snd = []
    for ln in lines:
        lid, text = ln['id'], ln['text']
        nw = len(text.split())
        src = os.path.join(B.ROOT, 'voice', 'out', 'best', lid + '.ogg')     # b9: recorded now (PACKAGING_GAPS.md)
        if os.path.exists(src):
            import shutil
            dst = os.path.join(MOD, 'sounds', 'nar', lid + '.ogg')
            os.makedirs(os.path.dirname(dst), exist_ok=True); shutil.copyfile(src, dst)
            dur = B.ogg_seconds(src)
            tt = [0.1 + (dur * 0.9) * k / max(1, nw) for k in range(nw)]
            p3snd.append(f'vrk/nar/{lid} "sounds/nar/{lid}.ogg"')
            data.append(f'{lid}|{int(math.ceil(dur * 35))}|{",".join(str(int(round(t * 35))) for t in tt)}|1|{text}')
            continue
        dur = 0.8 + nw / 2.5
        tt = [0.3 + k / 2.5 for k in range(nw)]
        data.append(f'{lid}|{int(math.ceil(dur * 35))}|{",".join(str(int(round(t * 35))) for t in tt)}|0|{text}')
    with open(p, 'w', encoding='utf-8', newline='\n') as f: f.write('\n'.join(data) + '\n')
    if p3snd:
        with open(os.path.join(MOD, 'sndinfo.vrk'), 'a', encoding='utf-8') as f: f.write('\n'.join(p3snd) + '\n')
    return len(lines)


def build(bmod):
    global B, GAME, SPR, MOD, DEV
    B = bmod
    GAME = B.GAME; SPR = os.path.join(B.ROOT, 'art', 'sprites'); MOD = B.MOD; DEV = getattr(B, 'DEV', B.ROOT)
    TEXDEFS.clear(); made.clear()
    build_sprites(); build_graphics(); build_textures()
    n = build_narration()
    B.TEXDEFS.extend(TEXDEFS)        # so the reference check knows the faces (textures.vrk is already written)
    print(f'P3: sprites, faces, textures written; {n} narration captions; made: ' + ', '.join(made))
