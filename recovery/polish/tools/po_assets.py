"""The Passport Office (dev8, MAP10) assets for build_pk3.py: the queue, the guard, the clerk, the press, the aides,
the Prime Minister (his drawn PM_* sheets), the props, the mall and office textures, the four stills, the ticket,
and the caption-only narration (dev8/voice/narration.json). build_pk3.main() calls build(B) with itself as B after
Part 2's assets, so the same helpers (placeholder, png_bytes, anchors) and the same placeholder list are used.

Real art is used the moment it is cut into art/game/<ID>/ (names in dev8/ART_NEEDED.md). Until then people and
props are the usual labelled flat stand-ins. A few plain things are drawn here instead (PROCEDURAL_PO): the mall and
office surfaces, the glass, the two- and five-star cards, the NOW SERVING board, the plaque, the ticket, and the
framed photograph (which uses the drawn PM_FACES/smile)."""
import os, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import build_p2_assets as P2
import hires15 as HR        # dev26: 1.5x twins (only with build_pk3.py --hires-src)

QUEUERS = [('POQ1', 'PO_QUEUE1_STAND'), ('POQ2', 'PO_QUEUE2_STAND'), ('POQ3', 'PO_QUEUE3_STAND'),
           ('POQ4', 'PO_QUEUE4_STAND'), ('POQ5', 'PO_QUEUE5_STAND')]
ITEMS1 = ['ticketmachine', 'numberboard', 'planter', 'leaflets', 'plaque', 'photo', 'podium', 'ropes']      # POIT A..H
ITEMS2 = ['sign2', 'sign5', 'camera', 'mics', 'suv', 'cone', 'coffee', 'donut']                          # POI2 A..H
STILLS = [('CSPOQUE', 'CS_PO_QUEUE'), ('CSPOMOT', 'CS_PO_MOTORCADE'), ('CSPOPRS', 'CS_PO_PRESS'),
          ('CSPOCTR', 'CS_PO_COUNTER')]
TEX = [dict(lump='VPOMALL', src=('TEX_MALLWALL', 'tex'), size=(128, 128)),
       dict(lump='VPOWALL', src=('TEX_POWALL', 'tex'), size=(128, 128)),
       dict(lump='VPOFRNT', src=('TEX_POFRONT', 'tex'), size=(128, 128)),
       dict(lump='VPOSHOP', src=('TEX_SHOPFRONT', 'tex'), size=(128, 128)),
       dict(lump='VPOGLAS', src=('TEX_POGLASS', 'tex'), size=(64, 128))]
FLATS = [dict(lump='VPOFLR', src=('TEX_MALLFLOOR', 'tex'), size=(64, 64)),
         dict(lump='VPOCEIL', src=('TEX_PASSCEIL', 'tex'), size=(64, 64))]
PROC_TEX = ['VPODESK', 'VPOPLNT', 'VPOPLAQ', 'VPOBORD', 'VPOPHOT']
PROC_FLATS = ['VPOOFLR']
PROCEDURAL_PO = ['mall and office surfaces until TEX_* are drawn', 'VPOGLAS glass', 'VPOPLAQ plaque',
                 'VPOBORD NOW SERVING 12 board', 'VPOPHOT framed photograph (PM_FACES/smile in a gold frame)',
                 'POI2A/B two- and five-star cards', 'POTKA0 ticket 947', 'VPOAIM bar']


def texture_names():
    return {t['lump'] for t in TEX} | {t['lump'] for t in FLATS} | set(PROC_TEX) | set(PROC_FLATS)


def build(B):
    sprites(B)
    graphics(B)
    textures(B)
    B.procedural.append('PASSPORT OFFICE: ' + ', '.join(PROCEDURAL_PO))


# ---------------------------------------------------------------- sprites
def one(B, lump, sid, cell, kind, ph, fallback=None):
    p = os.path.join(B.GAME, sid, cell + '.png')
    if os.path.exists(p):
        im = Image.open(p).convert('RGBA'); ax, ay = B.anchor(kind, im)
    elif fallback is not None:
        im = fallback; ax, ay = im.width / 2, im.height
    else:
        im = B.placeholder(lump, (sid, cell), ph, kind); ax, ay = im.width / 2, im.height
    B.write(os.path.join(B.MOD, 'sprites', lump + '.png'), B.png_bytes(im, (ax, ay)))


def sprites(B):
    for base, sid in QUEUERS:
        P2.rot8(B, base, 'A', sid, (56, 112))
    P2.rot8(B, 'POGD', 'A', 'PO_GUARD_STAND', (56, 112))
    P2.rot8(B, 'POGD', 'B', 'PO_GUARD_WALK_A', (56, 112))
    P2.rot8(B, 'POGD', 'C', 'PO_GUARD_WALK_B', (56, 112))
    P2.rot8(B, 'POPR', 'A', 'PO_PRESS_STAND', (90, 112))
    P2.rot8(B, 'POPR', 'B', 'PO_PRESS_STAND_B', (90, 112))
    P2.rot8(B, 'POAD', 'A', 'PO_AIDE_STAND', (56, 112))
    P2.rot8(B, 'POSV', 'A', 'PO_SUV', (190, 100))
    # the Prime Minister: his drawn sheets
    P2.rot8(B, 'POPM', 'A', 'PM_STAND', (56, 112))
    P2.rot8(B, 'POPM', 'B', 'PM_WALK_A', (56, 112))
    P2.rot8(B, 'POPM', 'C', 'PM_WALK_B', (56, 112))
    # the clerk behind the glass: front only
    for fr, cell in zip('ABC', ['idle', 'talk', 'look']):
        one(B, f'POCK{fr}0', 'PO_CLERK', cell, 'npc', (64, 96))
    for fr, cell in zip('ABCDEFGH', ITEMS1):
        one(B, f'POIT{fr}0', 'ITEMS_PASSPORT', cell, 'items', (56, 72))
    cards = {'sign2': star_card(2), 'sign5': star_card(5)}
    for fr, cell in zip('ABCDEFGH', ITEMS2):
        one(B, f'POI2{fr}0', 'ITEMS_PASSPORT2', cell, 'items', (56, 56), fallback=cards.get(cell))
    # the ticket (inventory icon and its pickup look)
    B.write(os.path.join(B.MOD, 'sprites', 'POTKA0.png'), B.png_bytes(ticket(), (16, 30)))


def star_card(n):
    """The review card in the window: 2.0 (two gold stars of five) or 5.0 (five, with a bit of tinsel)."""
    w, h = 96, 72
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, h - 1], fill=(250, 250, 246, 255), outline=(60, 60, 70, 255), width=2)
    d.text((8, 6), f'{n}.0', fill=(30, 30, 40, 255))
    d.text((40, 6), 'REVIEWS', fill=(90, 90, 100, 255))
    for k in range(5):
        cx, cy, r = 12 + k * 18, 40, 8
        pts = []
        for j in range(10):
            a = math.radians(-90 + j * 36); rr = r if j % 2 == 0 else r * 0.45
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        d.polygon(pts, fill=(240, 180, 30, 255) if k < n else (200, 200, 205, 255), outline=(120, 90, 20, 255))
    if n == 5:
        for x in range(0, w, 6): d.line([(x, 62), (x + 3, 68)], fill=(220, 40, 40, 255), width=2)
        d.text((8, 54), 'SURREY CENTRAL', fill=(40, 120, 60, 255))
    else:
        d.text((8, 54), 'SURREY CENTRAL', fill=(140, 40, 40, 255))
    return im


def ticket():
    im = Image.new('RGBA', (32, 30), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([1, 2, 30, 29], fill=(246, 240, 220, 255), outline=(160, 40, 40, 255))
    d.line([(1, 9), (30, 9)], fill=(160, 40, 40, 255))
    d.text((5, 12), '947', fill=(20, 20, 20, 255))
    return im


# ---------------------------------------------------------------- graphics: stills
def graphics(B):
    G = os.path.join(B.MOD, 'graphics')
    for lump, sid in STILLS:
        im = B.load_game(sid, 'still')
        if im is None: im = stand_in_still(B, lump, sid)
        if im.size != (640, 427): im = im.resize((640, 427), Image.LANCZOS)
        B.write(os.path.join(G, lump + '.png'), B.png_bytes(im))


def _paste_sprite(base, path, h, cx, bottom):
    if not os.path.exists(path): return False
    s = Image.open(path).convert('RGBA')
    bb = s.getbbox()
    if bb: s = s.crop(bb)
    sc = h / s.height
    s = s.resize((max(1, round(s.width * sc)), max(1, round(h))), Image.LANCZOS)
    base.alpha_composite(s, (int(cx - s.width / 2), int(bottom - s.height)))
    return True


def stand_in_still(B, lump, sid):
    """A labelled stand-in still: the placeholder backdrop, with whatever drawn people exist placed on it (the Prime
    Minister from PM_STAND, Vran from VRANAK_STAND) so the scene reads, and the card in the window."""
    im = B.still_placeholder(lump, sid).convert('RGBA')
    d = ImageDraw.Draw(im)
    G = B.GAME
    if sid == 'CS_PO_QUEUE':
        d.rectangle([60, 150, 580, 400], fill=(150, 150, 156, 255))                       # the office front
        d.rectangle([250, 220, 360, 400], fill=(60, 64, 70, 255))                          # the door
        im.alpha_composite(star_card(2).resize((96, 72)), (400, 230))
        for k in range(9): d.rectangle([90 + k * 52, 330 - (k % 2) * 6, 118 + k * 52, 400], fill=(90, 60 + k * 12, 70, 255))
        d.text((70, 110), 'PASSPORT OFFICE  SURREY CENTRAL', fill=(255, 255, 255, 255))
    elif sid == 'CS_PO_MOTORCADE':
        for k in range(3): d.rounded_rectangle([40 + k * 200, 250, 210 + k * 200, 350], radius=14, fill=(16, 16, 20, 255))
        for k in range(3): d.rectangle([60 + k * 200, 236, 64 + k * 200, 252], fill=(230, 30, 30, 255))
        d.text((40, 380), 'THE MOTORCADE (stand-in)', fill=(255, 255, 255, 255))
    elif sid == 'CS_PO_PRESS':
        d.rectangle([40, 120, 600, 330], fill=(150, 150, 156, 255))
        im.alpha_composite(star_card(5).resize((120, 90)), (460, 150))
        # the podium beside him, not in front: the socks are the point
        d.polygon([(330, 300), (420, 300), (410, 410), (340, 410)], fill=(200, 30, 40, 255))
        d.rectangle([355, 330, 395, 360], fill=(250, 250, 250, 255))
        _paste_sprite(im, os.path.join(G, 'PM_STAND', 'front.png'), 260, 250, 412)
        d = ImageDraw.Draw(im)
        for k in range(5): d.ellipse([20 + k * 30, 330 - k * 8, 60 + k * 30, 420], fill=(40, 40, 48, 255))   # press, left
        for k in range(5): d.ellipse([460 + k * 30, 300 + k * 8, 500 + k * 30, 420], fill=(40, 40, 48, 255))
    elif sid == 'CS_PO_COUNTER':
        d.rectangle([0, 260, 640, 427], fill=(120, 90, 60, 255))
        d.rectangle([0, 100, 640, 260], fill=(170, 190, 200, 120))
        d.ellipse([260, 90, 380, 230], fill=(200, 170, 150, 255))
        d.rectangle([400, 180, 440, 230], fill=(250, 250, 250, 255))                         # the photo in her fingers
        d.text((200, 380), 'THE CLERK LOOKS UP (stand-in)', fill=(255, 255, 255, 255))
    return im.convert('RGB')


# ---------------------------------------------------------------- textures
def textures(B):
    for group, folder, kind in ((TEX, 'textures', 'texture'), (FLATS, 'flats', 'flat')):
        for t in group:
            p = B.tex_source(t['src'][0], t['src'][1], t['size'])
            im = Image.open(p).convert('RGB').resize(t['size'], Image.BOX) if p else proc_surface(B, t['lump'], t['size'])
            if not p: B.placeholders.append((t['lump'], f"{t['src'][0]}/{t['src'][1]} (procedural meanwhile)"))
            elif HR.ON: HR.put(folder, t['lump'], HR.resized(p, t['size']), 'cut ' + t['src'][0])         # dev26: 1.5x twin
            B.write(os.path.join(B.MOD, folder, t['lump'] + '.png'), B.png_bytes(im.convert('RGB')))
    Tw = lambda n, im: B.write(os.path.join(B.MOD, 'textures', n + '.png'), B.png_bytes(im.convert('RGB')))
    Fw = lambda n, im: B.write(os.path.join(B.MOD, 'flats', n + '.png'), B.png_bytes(im.convert('RGB')))
    rng = np.random.default_rng(10)
    a = rng.integers(0, 14, (64, 64, 1)) + np.array([96, 100, 108]); a[::32, :] -= 18; a[:, ::32] -= 18
    Fw('VPOOFLR', Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))
    # The front stone panel of the drawn planter, repeated around the raised bed.
    source = Image.open(os.path.join(B.ROOT, 'art', 'sprites', 'ITEMS_PASSPORT', 'planter.png')).convert('RGB')
    w, h = source.size
    im = source.crop((int(w * 0.18), int(h * 0.68), int(w * 0.82), int(h * 0.91))).resize((128, 32), Image.Resampling.BOX)
    Tw('VPOPLNT', im)
    # the counter's front: grey laminate desk with a kick strip
    im = Image.new('RGB', (128, 64), (128, 130, 136)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 127, 3], fill=(90, 92, 98)); d.rectangle([0, 52, 127, 63], fill=(60, 62, 66))
    for x in range(0, 128, 32): d.line([(x, 4), (x, 51)], fill=(110, 112, 118))
    Tw('VPODESK', im)
    wall = proc_surface(B, 'VPOMALL', (128, 128))
    # the plaque by the door (32 wide)
    im = wall.crop((0, 0, 32, 128)).copy(); d = ImageDraw.Draw(im)
    # dev34: the drawn brass plaque (ITEMS_PLAQUE, 3 Dec; full-size cut in art/sprites) on the wall, 28 wide; the words
    # come up on E, as before. Until it is cut, the old flat brass rectangle.
    pq = os.path.join(B.ROOT, 'art', 'sprites', 'ITEMS_PLAQUE', 'plaque.png')
    if os.path.exists(pq):
        pl = Image.open(pq).convert('RGBA')
        pl = B.hard_resize(pl, (28, max(1, round(pl.height * 28 / pl.width))))
        im = im.convert('RGBA'); im.alpha_composite(pl, (2, 58 - pl.height // 2)); im = im.convert('RGB')
    else:
        d.rectangle([3, 40, 28, 76], fill=(180, 140, 60), outline=(110, 80, 30))
        for y in (46, 52, 58, 64, 70): d.line([(7, y), (24, y)], fill=(90, 60, 20))
    Tw('VPOPLAQ', im)
    owall = proc_surface(B, 'VPOWALL', (128, 128))
    # NOW SERVING 12 (64 wide): an LED board on the office wall
    im = owall.crop((0, 0, 64, 128)).copy(); d = ImageDraw.Draw(im)
    d.rectangle([2, 14, 61, 62], fill=(16, 16, 18), outline=(70, 70, 76))
    d.text((6, 18), 'NOW', fill=(240, 60, 40)); d.text((6, 28), 'SERVING', fill=(240, 60, 40))
    big = Image.new('RGBA', (24, 12), (0, 0, 0, 0)); ImageDraw.Draw(big).text((2, 0), '12', fill=(255, 70, 40, 255))
    big = big.resize((48, 24), Image.NEAREST); im.paste(big, (8, 38), big)
    Tw('VPOBORD', im)
    # the framed photograph of the Prime Minister (64 wide): his drawn smile in a gold frame
    im = owall.crop((0, 0, 64, 128)).copy(); d = ImageDraw.Draw(im)
    d.rectangle([6, 12, 57, 76], fill=(200, 160, 60), outline=(120, 90, 30), width=2)
    d.rectangle([11, 17, 52, 71], fill=(70, 90, 140))
    face = None
    for root in (os.path.join(getattr(B, 'SHARED', B.ROOT), 'art', 'sprites'), B.GAME):
        p = os.path.join(root, 'PM_FACES', 'smile.png')
        if os.path.exists(p): face = Image.open(p).convert('RGBA'); break
    if face is not None:
        full = face
        face = face.resize((42, max(1, round(face.height * 42 / face.width))), Image.LANCZOS).crop((0, 0, 42, 54))
        if HR.ON and os.path.dirname(os.path.dirname(p)).endswith('sprites'):
            # dev26: the code-drawn wall and frame at 1.5x (nearest), the full-size smile mapped over the same area
            hh = max(1, round(full.height * 42 / full.width))
            ph15 = HR.paste_mapped(HR.up(im), full, (0, 0, full.width, 54 * full.height / hh), (16.5, 25.5, 79.5, 106.5), Image.LANCZOS)
        im.paste(face, (11, 17), face)
        if HR.ON and os.path.dirname(os.path.dirname(p)).endswith('sprites'): HR.put('textures', 'VPOPHOT', ph15, 'drawn wall + PM_FACES smile')
    else:
        B.placeholders.append(('VPOPHOT', 'PM_FACES/smile'))
    Tw('VPOPHOT', im)


def proc_surface(B, lump, size):
    w, h = size
    rng = np.random.default_rng(sum(map(ord, lump)))
    if lump == 'VPOMALL':
        a = np.zeros((h, w, 3), np.float32) + np.array([214, 210, 200])
        a[:, ::64] = (180, 176, 168); a[100:106, :] = (130, 132, 140)
    elif lump == 'VPOWALL':
        a = np.zeros((h, w, 3), np.float32) + np.array([150, 154, 160])
        a[90:94, :] = (110, 112, 118)
        a[30:60, 70:100] = (236, 236, 228); a[34:36, 74:96] = (60, 60, 60); a[40:42, 74:90] = (60, 60, 60)
    elif lump == 'VPOFRNT':
        a = np.zeros((h, w, 3), np.float32) + np.array([120, 124, 132])
        a[0:22, :] = (40, 70, 140)
        a[30:128, 8:120] = (150, 170, 180)
    elif lump == 'VPOSHOP':
        a = np.zeros((h, w, 3), np.float32) + np.array([200, 196, 188])
        a[0:20, :] = (90, 40, 40) if rng.integers(0, 2) else (40, 90, 60)
        a[24:128, 6:122] = (150, 150, 154); a[24:128:6, 6:122] = (118, 118, 122)
    elif lump == 'VPOGLAS':
        a = np.zeros((h, w, 3), np.float32) + np.array([170, 200, 215])
        for k in range(-h, w, 24):
            for y in range(h):
                x = k + y // 2
                if 0 <= x < w: a[y, x] = (230, 245, 250)
        a[56:72, 24:40] = (90, 100, 110)                                            # the speaking grille
    elif lump == 'VPOFLR':
        a = rng.integers(0, 10, (h, w, 1)) + np.array([206, 196, 176]); a = a.astype(np.float32)
        a[::32, :] -= 30; a[:, ::32] -= 30
    else:
        a = np.zeros((h, w, 3), np.float32) + 128
    a = a + rng.normal(0, 3, a.shape)
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    if lump == 'VPOFRNT':
        d = ImageDraw.Draw(im); d.text((6, 5), 'PASSPORT OFFICE', fill=(255, 255, 255))
    return im


# ---------------------------------------------------------------- narration: caption only (no recordings yet)
def narration_lines(DEV):
    p = os.path.join(DEV, 'voice', 'narration_po.json')                  # live copy: voice/narration_po.json
    return json.load(open(p, encoding='utf-8'))['lines'] if os.path.exists(p) else []
