"""dev21 (2 December 2026): the pictures the one-house work needs, made from the cut art in the SHARED art\\game (read
only) into dev21\\mod (sprites/, graphics/). build_pk3.py's helpers are used for anchors and PNG offsets, so the lumps
come out exactly as a full build would make them.

  P4RA..P4RF  the six relatives (RELA..RELF): A walk_a, B walk_b, C attack in 8 angles; D pain, E..I dying, made here
              from their own walk frame falling flat with blood (as tools/inbuild_art.py does for the guests), so every
              frame of one relative is that relative (playtest five F2)
  P4CR A..E   ITEMS_CARS2: sedan, minivan, pickup, hatch, suv (the Canadian cars, F7)
  D21F A..E   the Son's room: desk and monitor, gaming chair, controller, can (ITEMS_SON); the router (drawn: not in
              ITEMS_SON; see ART_NEEDED.md)
  D21P A      Shalom's postcard: ITEMS_POSTCARD when it has been cut, else a drawn stand-in
  TELE A..F   the living-room TV showing TV_PM_SOCKS / SIT / BEARD, before (A-C) and after (D-F) the letter (C5)
  BUSSA0      the bus stop: the drawn SIGN_BUSSTOP (playtest five B4)
  graphics: CSNEWS (the drawn CS_NEWS still: dev17 fix 7), D21NWA / D21NWB (the three TV pictures before / after)

Run: python -I dev21/tools/build_d21_assets.py   (writes only inside dev21\\mod)
"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter

T = os.path.dirname(os.path.abspath(__file__)); DEV = os.path.dirname(T)
SHARED = DEV if os.path.isdir(os.path.join(DEV, 'art', 'game')) else os.path.dirname(DEV)   # live copy: its own art; dev21: the parent's
sys.path.insert(0, T)
import build_pk3 as B          # noqa: E402
import build_p4_assets as P4   # noqa: E402
import inbuild_art as IA       # noqa: E402

B.GAME = os.path.join(SHARED, 'art', 'game')          # read the shared art; write into dev21\mod (B.MOD)
IA.GAME = B.GAME
MADE = []


def put(lump, im, grab):
    B.write(os.path.join(B.MOD, 'sprites', lump + '.png'), B.png_bytes(im, grab)); MADE.append('sprites/' + lump + '.png')


def gfx(lump, im):
    B.write(os.path.join(B.MOD, 'graphics', lump + '.png'), B.png_bytes(im.convert('RGB'))); MADE.append('graphics/' + lump + '.png')


def cell(sid, c):
    p = os.path.join(B.GAME, sid, c + '.png')
    return Image.open(p).convert('RGBA') if os.path.exists(p) else None


def relatives():
    for k, who in enumerate('ABCDEF'):
        base, key = 'P4R' + who, 'REL' + who
        n0 = len(B.placeholders)
        P4.rot8(B, base, 'A', key + '_WALK_A')
        P4.rot8(B, base, 'B', key + '_WALK_B')
        P4.rot8(B, base, 'C', key + '_ATTACK')
        for fr in 'ABC':
            for r in range(1, 9): MADE.append(f'sprites/{base}{fr}{r}.png')
        front = cell(key + '_WALK_A', 'front')
        degs = [8, 22, 48, 72, 90, 90]
        frames = [IA.fall(front, d, 124, 112) for d in degs]
        cells = [IA.blood_on(frames[0], 'blood1'), IA.blood_on(frames[1], 'blood2'),
                 IA.blood_on(frames[2], 'blood2', (0.5, 0.45)), IA.pool_under(IA.blood_on(frames[3], 'blood4', (0.45, 0.5)), 0.6),
                 IA.pool_under(IA.blood_on(frames[4], 'blood3', (0.4, 0.5)), 0.8),
                 IA.pool_under(IA.blood_on(frames[5], 'blood3', (0.4, 0.5)), 1.0)]
        for fr, im in zip('DEFGHI', cells):
            put(f'{base}{fr}0', im, B.anchor('seq', im))
        if len(B.placeholders) > n0: print('placeholders for', key, B.placeholders[n0:])


def cars():
    for fr, c in zip('ABCDE', ('sedan', 'minivan', 'pickup', 'hatch', 'suv')):
        im = cell('ITEMS_CARS2', c)
        put(f'P4CR{fr}0', im, B.anchor('items', im))


def son_room():
    for fr, c in zip('ABCD', ('monitor', 'chair', 'controller', 'can')):
        im = cell('ITEMS_SON', c)
        put(f'D21F{fr}0', im, B.anchor('items', im))
    # The drawn router from the Son's second prop sheet.
    im = cell('ITEMS_SON2', 'router')
    if im is None:
        raise FileNotFoundError('art/game/ITEMS_SON2/router.png')
    im = im.crop(im.getchannel('A').getbbox())
    im.thumbnail((60, 44), Image.Resampling.LANCZOS)
    put('D21FE0', im, (im.width / 2, im.height))


def postcard():
    im = cell('ITEMS_POSTCARD', 'card') or cell('ITEMS_POSTCARD', 'postcard') or cell('ITEMS_POSTCARD', 'item') or cell('ITEMS_POSTCARD', 'still')   # b11: the drawn sheet's cells are card, pinned
    if im is None:
        # stand-in: a worn picture postcard of Taipei at night (a tall tower, lights), a pencilled heart, no words
        im = Image.new('RGBA', (96, 64), (236, 228, 208, 255)); d = ImageDraw.Draw(im)
        d.rectangle([4, 4, 91, 59], fill=(18, 26, 60, 255))
        for i in range(40): d.point((6 + (i * 37) % 84, 40 + (i * 13) % 16), fill=(250, 210, 120, 255))
        d.polygon([(46, 8), (50, 8), (53, 50), (43, 50)], fill=(120, 170, 160, 255))
        for y in range(14, 48, 6): d.rectangle([43, y, 53, y + 2], fill=(150, 200, 190, 255))
        d.rectangle([4, 50, 91, 59], fill=(30, 30, 40, 255))
        d.line([(78, 10), (82, 14), (86, 10)], fill=(200, 200, 200, 255)); d.line([(78, 10), (82, 6)], fill=(200, 200, 200, 255))
        im = im.filter(ImageFilter.SMOOTH)
        print('D21PA0: ITEMS_POSTCARD not cut yet: drawn stand-in')
    put('D21PA0', im, (im.width / 2, im.height / 2))


def tv():
    pics = [cell(f'TV_PM_{k}', c) for c in ('before', 'after') for k in ('SOCKS', 'SIT', 'BEARD')]
    for fr, im in zip('ABCDEF', pics):
        put(f'TELE{fr}0', im, (im.width / 2, im.height))
    # the news stills: the drawn CS_NEWS (dev17 fix 7), and the three pictures side by side, before and after
    st = cell('CS_NEWS', 'still')
    gfx('CSNEWS', st.convert('RGB').resize((640, 427), Image.LANCZOS))
    for lump, row in (('D21NWA', pics[:3]), ('D21NWB', pics[3:])):
        bg = st.convert('RGB').resize((640, 427)).filter(ImageFilter.GaussianBlur(6))
        bg = Image.eval(bg, lambda v: int(v * 0.35)).convert('RGBA')
        x = 14
        for im in row:
            s = 190 / im.height
            r = im.resize((int(im.width * s), 190), Image.LANCZOS)
            bg.alpha_composite(r, (x, 118)); x += r.width + 10
        gfx(lump, bg)


def busstop():
    im = cell('SIGN_BUSSTOP', 'sign')
    im = im.resize((im.width * 8 // 5, im.height * 8 // 5), Image.LANCZOS)
    put('BUSSA0', im, (im.width / 2, im.height))


def main():
    relatives(); cars(); son_room(); postcard(); tv(); busstop()
    os.makedirs(os.path.join(DEV, 'build'), exist_ok=True)
    with open(os.path.join(DEV, 'build', 'd21_lumps.txt'), 'w', encoding='utf-8') as f: f.write('\n'.join(MADE) + '\n')
    print(len(MADE), 'lumps written into dev21/mod; list: dev21/build/d21_lumps.txt')


if __name__ == '__main__':
    main()
