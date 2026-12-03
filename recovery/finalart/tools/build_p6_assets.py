"""Part 6 (dev6) assets: what MAP07 and MAP08 add to the shared manifest (tools/build_assets.py), plus the pictures
build_pk3.py does not know how to draw. Imported by build_pk3.py and build_map_p6.py.

On import this module APPENDS its sprites, stills, textures and flats to build_assets' lists, so build_pk3's own
cutting code handles the drawn art (and draws its labelled placeholders, which then appear in its placeholder list).
build(B) is called by build_pk3.main() after the shared textures are written: it adds the procedural pictures (the
slogan blocks, the keypad, the desk, the papers, the Canadian flag, the business card, the snow, the sky, the Hill's
walls and floors) and the high-resolution Prime Minister faces for the talking head.
Every lump here starts with P6.
"""
import os, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import build_assets as A
import hires15 as HR        # dev26: 1.5x twins (only with build_pk3.py --hires-src)

T = os.path.dirname(os.path.abspath(__file__)); DEV = os.path.dirname(T); SHARED = DEV   # live copy: the art is under the project root
GAME = os.path.join(SHARED, 'art', 'game'); HIRES = os.path.join(SHARED, 'art', 'sprites')
CELLS8, ROT = A.CELLS8, A.ROTATION

# ---------------------------------------------------------------- sprites (appended to A.SPRITES)
P6_SPRITES = []


def rot8(base, frame, sid, ph):
    for cell in CELLS8:
        P6_SPRITES.append(dict(lump=f'{base}{frame}{ROT[cell]}', src=(sid, cell), kind='actor8', ph=ph))


def one(base, frame, sid, cell, kind, ph):
    P6_SPRITES.append(dict(lump=f'{base}{frame}0', src=(sid, cell), kind=kind, ph=ph))


def have(sid):
    """a sheet that is cut into art/game"""
    return os.path.isdir(os.path.join(GAME, sid))


def pick(new, old):
    """dev13: the new picture as soon as it is cut, the stand-in until then"""
    return new if have(new) or not old else old


# the Archmage (player): same frame letters as VRNN, so the handler only swaps the sprite name
for fr, sid in zip('ABCDEFG', ['A_WALK_A', 'A_STAND', 'A_WALK_B', 'A_STAND', 'A_CAST', 'A_CAST', 'A_PAIN']):
    rot8('P6VA', fr, sid, (60, 112))
for fr, cell in zip('HIJKLM', ['die1', 'die2', 'die3', 'die4', 'die5', 'die6']):
    one('P6VA', fr, 'A_DOWN', cell, 'seq', (112, 112))
# the Prime Minister: A walk_a, B walk_b, C stand, D guard (box), E punch, F pain; G..L down
for fr, sid in zip('ABCDEF', ['PM_WALK_A', 'PM_WALK_B', 'PM_STAND', 'PM_BOX', 'PM_PUNCH', 'PM_PAIN']):
    rot8('P6PM', fr, sid, (56, 112))
for fr, cell in zip('GHIJKL', ['die1', 'die2', 'die3', 'die4', 'die5', 'die6']):
    one('P6PM', fr, 'PM_DOWN', cell, 'seq', (112, 112))
# Lexie (drawn): A stand, B walk_a, C walk_b
for fr, sid in zip('ABC', ['LEXIE_STAND', 'LEXIE_WALK_A', 'LEXIE_WALK_B']):
    rot8('P6LX', fr, sid, (44, 108))
one('P6SP', 'A', 'SPEAKER_SIT', 'front', 'npc', (72, 128))           # the Speaker in his chair
one('P6SP', 'B', 'SPEAKER_SIT', 'frontleft', 'npc', (72, 128))   # b6: the sheet has eight angles, no 'order'
for fr, sid in zip('ABCD', ['RIKKI_STAND', 'RIKKI_WALK_A', 'RIKKI_WALK_B', 'RIKKI_KNEEL']):      # Rikki (stand-in)
    one('P6RK', fr, 'RIKKI_HACK' if sid == 'RIKKI_KNEEL' else sid, 'front', 'npc', (56, 72) if sid == 'RIKKI_KNEEL' else (44, 104))   # b6: kneel = RIKKI_HACK
one('P6RC', 'A', 'NPC_RECEPTION', 'idle', 'npc', (52, 104))         # the Prime Minister's Office (front desk) (b6: NPC_RECEPTION)
one('P6RC', 'B', 'NPC_RECEPTION', 'talk', 'npc', (52, 104))
one('P6BL', 'A', 'STAFFER_BELL', 'idle', 'npc', (52, 108))            # the staffer with the desk bell (b6: cells idle, ring)
one('P6DC', 'A', 'ITEMS_OTTAWA', 'pm_desk', 'items', (128, 64))       # the Prime Minister's desk (b6: ITEMS_OTTAWA)
one('P6AD', 'A', 'ITEMS_OTTAWA', 'adviser_desk', 'items', (96, 56))   # the Adviser's desk (b6: ITEMS_OTTAWA)


# dev13: every enemy has A walk A, B walk B, C attack (8 angles), D pain, E-J dying (J dead)
def foe(base, key, old, ph):
    """key: the new picture id (KEY_WALK_A, _WALK_B, _ATTACK, _DEAD); old: the existing sheets to stand in"""
    new = (have(f'{key}_WALK_A') and have(f'{key}_WALK_B') and have(f'{key}_ATTACK')) or not old   # b7: all three cut, else the stand-in
    wa, wb, at = (f'{key}_WALK_A', f'{key}_WALK_B', f'{key}_ATTACK') if new else (f'{old}_WALK_A', f'{old}_WALK_B', f'{old}_ATTACK')
    for fr, sid in (('A', wa), ('B', wb), ('C', at)):
        rot8(base, fr, sid, ph)
    dead = f'{key}_DEAD' if (have(f'{key}_DEAD') or not old) else f'{old}_DOWN'
    cells = ['die1', 'die2', 'die3', 'die4', 'die5', 'die5']      # b8: the drawn death sheets are pain + die1..die5 (no die6)
    one(base, 'D', dead, 'pain', 'seq', ph)
    for fr, cell in zip('EFGHIJ', cells):
        one(base, fr, dead, cell, 'seq', (ph[0] * 2, ph[1] // 2) if fr >= 'H' else ph)


foe('P6SF', 'STAFFER', 'STAFFER', (52, 108))            # the Hill's staffers, lobbyists and press: now enemies
foe('P6LB', 'LOBBYIST', 'LOBBYIST', (56, 112))
foe('P6SC', 'SCRUM', 'SCRUM', (56, 108))
foe('P6TM', 'THRALLA', 'STAFFER', (54, 110))            # the thralls (stand-ins: staffer, lobbyist)
foe('P6TW', 'THRALLB', 'LOBBYIST', (54, 110))
foe('P6RO', 'RIOTCOP', None, (60, 112))                 # the riot line (labelled placeholders until drawn)
foe('P6WH', 'WHIP', 'LOBBYIST', (60, 120))              # the front bench
foe('P6FN', 'FINCRITIC', 'SCRUM', (72, 118))
foe('P6HL', 'HOUSELEADER', 'STAFFER', (56, 120))
# the dark wizard: A stand, B walk A, C walk B, D cast, E pain (8 angles), F-K dying; P6DG the giant of stage three
for fr, new, old in (('A', 'DARKOPP_STAND', 'OPP_STAND'), ('B', 'DARKOPP_WALK_A', 'OPP_WALK_A'), ('C', 'DARKOPP_WALK_B', 'OPP_WALK_B'),
                     ('D', 'DARKOPP_CAST', 'OPP_SHOUT'), ('E', 'DARKOPP_PAIN', 'OPP_STAND')):
    rot8('P6DW', fr, pick(new, old), (64, 120))
_dd = pick('DARKOPP_DEAD', 'OPP_DOWN')
for fr, cell in zip('FGHIJK', ['die1', 'die2', 'die3', 'die4', 'die5', 'die5']):
    one('P6DW', fr, _dd, cell, 'seq', (64, 120) if fr < 'I' else (120, 60))
if have('DARKOPP_GIANT'): one('P6DG', 'A', 'DARKOPP_GIANT', 'giant', 'npc', (96, 160))
else: one('P6DG', 'A', 'OPP_SHOUT', 'front', 'npc', (96, 160))
# effects: the dark bolt (stand-in: the hero's bolt, tinted red by the engine), fire and ice and sparks from SHOTS_HERO
_db = pick('FX_DARKBOLT', 'SHOTS_HERO')
for fr, cell in zip('ABCD', ['darkbolt1', 'darkbolt2', 'darkbolt3', 'darkbolt4'] if _db == 'FX_DARKBOLT' else ['bolt1', 'bolt2', 'bolt3', 'bolt4']):
    one('P6DB', fr, _db, cell, 'shots', (32, 32))
for fr, cell in zip('ABCD', ['fire1', 'fire2', 'fire3', 'fire4']): one('P6FB', fr, 'SHOTS_HERO', cell, 'shots', (32, 32))
for fr, cell in zip('ABCD', ['ice1', 'ice2', 'ice3', 'ice4']): one('P6IC', fr, 'SHOTS_HERO', cell, 'shots', (28, 28))
for fr, cell in zip('AB', ['spark1', 'spark2']): one('P6SK', fr, 'SHOTS_HERO', cell, 'shots', (16, 16))
if have('FX_LEDGER'):
    for fr, cell in zip('ABCDEFGH', ['ledger1', 'ledger2', 'ledger3', 'ledger4', 'ledgerboom1', 'ledgerboom2', 'ledgerboom3', 'ledgerboom4']):
        one('P6LG', fr, 'FX_LEDGER', cell, 'shots', (32, 32) if fr < 'E' else (72, 72))
    for fr, cell in zip('ABCD', ['cabinet1', 'cabinet2', 'cabinet3', 'cabinet4']):
        one('P6CB', fr, 'FX_LEDGER', cell, 'items', (36, 64))
if have('ITEMS_BENCHES'):
    for fr, cell in zip('ABC', ['whole', 'damaged', 'smashed']): one('P6BN', fr, 'ITEMS_BENCHES', cell, 'items', (96, 48))
if have('ITEMS_HILLWAR'):
    for fr, cell in zip('ABCD', ['barrier', 'tent', 'fireworks', 'crates']): one('P6HW', fr, 'ITEMS_HILLWAR', cell, 'items', (64, 44))
# the spells: the drawn staffs (first person)
for base, sid in (('P6SO', 'STAFF_OAK'), ('P6SI', 'STAFF_FROST'), ('P6SE', 'STAFF_EMBER'), ('P6SS', 'STAFF_STORM')):
    for fr, cell in zip('ABCD', ['idle', 'charge', 'fire', 'recoil']):
        one(base, fr, sid, cell, 'weapon', (200, 200))
A.SPRITES.extend(P6_SPRITES)
DEV13_DONE = {s['lump'][:4] for s in P6_SPRITES}

# Procedural sprites (drawn in build()): P6KP keypad, P6CD business card, P6SN snow, P6DF flag, P6LT laptop and
# microphone, P6TB the Table with the Mace, P6TV television; dev13 (build13): guns, ammunition, Focus, blood, the
# mortar shell and its burst, lightning, the ward, and whatever of the ledger, cabinet, bench and Hill props is not drawn
SLOGANS = ['LOWER.', 'FASTER.', 'LOUDER.', 'STOP.', 'THE.', 'THING.']

# ---------------------------------------------------------------- stills and graphics
P6_STILLS = [('P6CSOFF', 'CS_PMOFFICE'), ('P6LETTR', 'UI_LETTERHEAD'), ('P6CSHOM', 'CS_HOME'), ('P6CSBUS', 'CS_BUS'),
             ('P6CSARR', 'CS_ARRIVAL'), ('P6CSQP', 'CS_QP'), ('P6CSBOU', 'CS_BOUT'), ('P6CSROF', 'CS_BROADCAST'),
             ('P6CSPMW', 'CS_PMWRIGHT'), ('P6CSROB', pick('CS_ROBES', 'CS_QP')), ('P6CSAFT', pick('CS_AFTER', 'CS_QP'))]
A.STILLS.extend(P6_STILLS)

# ---------------------------------------------------------------- textures and flats
A.TEXTURES.append(dict(lump='P6PMOFF', src=('TEX_PMOFFICE', 'tex'), size=(128, 128)))
DRAWN_OVER = {'P6STONE': ('TEX_STONEHALL', 'tex.png'), 'P6BENCH': ('TEX_GREENBENCH', 'tex.png'),     # b7 (ART_RENAMES.md)
              'P6GCARP': ('TEX_GREENCARPET', 'tex.png'), 'P6DESK': ('UI_DESK', 'still.png')}
DRAWN_OVER.update({'P6PORTR': ('TEX_HILLPORTRAIT', 'tex.png'),
                   'P6DIVD': ('TEX_DIVDOOR', 'tex.png'),
                   'P6SNOWF': ('TEX_SNOW', 'tex.png'),
                   'P6COPRF': ('TEX_COPPERROOF', 'tex.png')})


DRAWN_PROPS = {
    'P6KPA0': ('ITEMS_HACK', 'keypad_red'),
    'P6KPB0': ('ITEMS_HACK', 'keypad_green'),
    'P6DFA0': ('ITEMS_HILL', 'flag'),
    'P6TBA0': ('ITEMS_HILL', 'mace'),
    'P6TVA0': ('ITEMS_TV', 'tv'),
    'P6FSA0': ('ITEMS_AMMO', 'focus'),
    'P6FSB0': ('ITEMS_AMMO', 'focus'),
}


def drawn_prop(name, fallback):
    """Fit existing drawings to the established sprite canvas and offsets."""
    if name not in DRAWN_PROPS and name != 'P6LTA0':
        return fallback
    out = Image.new('RGBA', fallback.size, (0, 0, 0, 0))
    def paste(sid, cell, box):
        source = os.path.join(HIRES, sid, cell + '.png')
        im = Image.open(source).convert('RGBA')
        im = im.crop(im.getchannel('A').getbbox())
        im.thumbnail((box[2] - box[0], box[3] - box[1]), Image.Resampling.LANCZOS)
        x = box[0] + (box[2] - box[0] - im.width) // 2
        if name == 'P6DFA0': x = box[0]
        out.alpha_composite(im, (x, box[3] - im.height))
    if name == 'P6LTA0':
        w, h = out.size
        paste('ITEMS_PODCAST', 'laptop', (0, 0, int(w * .72), h))
        paste('ITEMS_PODCAST', 'mic', (int(w * .72), 0, w, h))
    else:
        sid, cell = DRAWN_PROPS[name]
        paste(sid, cell, (0, 0, out.width, out.height))
    return out

PROC_TEXTURES = ['P6STONE', 'P6PORTR', 'P6OAKD', 'P6DIVD', 'P6BENCH', 'P6WINDW', 'P6PARAP', 'P6DESKF', 'P6SKY']
PROC_FLATS = ['P6SNOWF', 'P6STONF', 'P6GCARP', 'P6REDCF', 'P6COPRF']


def texture_names():
    return set(PROC_TEXTURES) | set(PROC_FLATS) | {'P6PMOFF'}


# ---------------------------------------------------------------- narration (caption only until recorded)
def narration_lines():
    p = os.path.join(DEV, 'voice', 'narration_p6.json')
    if not os.path.exists(p): return []
    return json.load(open(p, encoding='utf-8'))['lines']


# =====================================================================================================
def _font(size):
    for name in ('georgiab.ttf', 'georgia.ttf', 'timesbd.ttf', 'arialbd.ttf'):
        p = os.path.join(os.environ.get('WINDIR', r'C:\Windows'), 'Fonts', name)
        if os.path.exists(p): return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def build(B):
    """B is the build_pk3 module: its write(), png_bytes(), MOD, procedural list."""
    rng = np.random.default_rng(66)

    def save(folder, name, im, what, grab=None, rgb=True):
        drawn = DRAWN_OVER.get(name)                    # b7: a drawn picture replaces the procedural one when cut
        if drawn is not None:
            f = os.path.join(GAME, drawn[0], drawn[1])
            if os.path.exists(f):
                if HR.ON and folder in ('textures', 'flats'): HR.put(folder, name, HR.resized(f, im.size, Image.LANCZOS), 'cut ' + drawn[0])   # dev26
                B.write(os.path.join(B.MOD, folder, name + '.png'), B.png_bytes(Image.open(f).convert('RGB').resize(im.size, Image.LANCZOS), grab))
                return
        B.write(os.path.join(B.MOD, folder, name + '.png'), B.png_bytes(im.convert('RGB') if rgb else im, grab))
        B.procedural.append(f'{name} ({what})')

    def noise(w, h, base, amp):
        a = rng.integers(0, amp, (h, w, 1)) + np.array(base)
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    # ---- walls: Gothic sandstone (dressed blocks, a pointed panel)
    im = noise(128, 128, (150, 128, 96), 22); d = ImageDraw.Draw(im)
    for r, y in enumerate(range(0, 128, 24)):
        d.line([(0, y), (127, y)], fill=(96, 80, 58), width=2)
        for x in range(0 if r % 2 else 32, 128, 64): d.line([(x, y), (x, y + 23)], fill=(96, 80, 58), width=2)
    save('textures', 'P6STONE', im, 'Hill sandstone')
    # a portrait in a gilt frame on the stone (an invented 19th-century member)
    pt = im.copy(); d = ImageDraw.Draw(pt)
    d.rectangle([14, 16, 113, 112], fill=(150, 112, 40)); d.rectangle([20, 22, 107, 106], fill=(40, 34, 30))
    d.ellipse([46, 34, 82, 74], fill=(200, 160, 130)); d.rectangle([36, 74, 92, 106], fill=(20, 20, 30))
    d.polygon([(56, 74), (64, 90), (72, 74)], fill=(230, 230, 230)); d.ellipse([46, 30, 82, 46], fill=(90, 80, 70))
    save('textures', 'P6PORTR', pt, 'gilt-framed portrait')
    # heavy oak door
    im = noise(64, 128, (92, 58, 30), 16); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 127], outline=(50, 30, 14), width=3)
    for x in (16, 32, 48): d.line([(x, 4), (x, 123)], fill=(70, 44, 22))
    d.rectangle([6, 8, 57, 52], outline=(130, 90, 50)); d.rectangle([6, 66, 57, 118], outline=(130, 90, 50))
    d.ellipse([50, 60, 56, 66], fill=(210, 170, 80))
    save('textures', 'P6OAKD', im, 'oak door')
    # division door: oak with a brass keypad and its red light (Rikki's doors)
    dv = im.copy(); d = ImageDraw.Draw(dv)
    d.rectangle([40, 56, 58, 82], fill=(180, 150, 70), outline=(90, 70, 30))
    for yy in range(60, 78, 5):
        for xx in (43, 48, 53): d.rectangle([xx, yy, xx + 2, yy + 2], fill=(60, 50, 30))
    d.ellipse([46, 50, 52, 56], fill=(255, 40, 30))
    save('textures', 'P6DIVD', dv, 'division door with keypad')
    # green leather bench front
    im = noise(64, 32, (30, 92, 48), 18); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 4], fill=(110, 80, 40))
    for x in range(4, 64, 10):
        for y in (10, 20): d.point((x, y), fill=(200, 190, 120))
    save('textures', 'P6BENCH', im, 'green leather bench front')
    # Gothic window at night (snow outside)
    im = noise(64, 128, (120, 104, 78), 18); d = ImageDraw.Draw(im)
    d.polygon([(10, 120), (10, 36), (32, 10), (54, 36), (54, 120)], fill=(20, 26, 60))
    d.line([(32, 12), (32, 120)], fill=(110, 95, 70), width=3); d.line([(10, 70), (54, 70)], fill=(110, 95, 70), width=3)
    for _ in range(25):
        x, y = int(rng.integers(12, 52)), int(rng.integers(30, 118)); d.point((x, y), fill=(230, 235, 255))
    save('textures', 'P6WINDW', im, 'Gothic window, night')
    # parapet stone with snow on top
    im = noise(64, 64, (140, 132, 120), 20); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 8], fill=(235, 240, 250))
    for r, y in enumerate(range(8, 64, 16)):
        d.line([(0, y), (63, y)], fill=(90, 84, 76))
        for x in range(0 if r % 2 else 16, 64, 32): d.line([(x, y), (x, y + 15)], fill=(90, 84, 76))
    save('textures', 'P6PARAP', im, 'parapet with snow')
    # front of a desk or counter (40 high): panelled oak
    im = noise(64, 40, (96, 60, 30), 14); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 63, 3], fill=(140, 100, 50)); d.rectangle([6, 8, 30, 34], outline=(60, 36, 16)); d.rectangle([34, 8, 58, 34], outline=(60, 36, 16))
    save('textures', 'P6DESKF', im, 'panelled desk front')
    # the sky over Ottawa: night, snow clouds, the city glow low down
    sky = np.zeros((128, 256, 3), np.float32)
    for y in range(128): sky[y] = (12 + y * 0.35, 14 + y * 0.32, 34 + y * 0.45)
    sky[96:] += np.linspace(0, 40, 32)[:, None, None] * np.array([1.0, 0.7, 0.35])
    for _ in range(60):
        x, y = int(rng.integers(0, 256)), int(rng.integers(0, 70)); sky[y, x] = (190, 195, 220)
    save('textures', 'P6SKY', Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8)), 'Ottawa night sky')
    # ---- flats
    save('flats', 'P6SNOWF', noise(64, 64, (214, 220, 232), 26), 'snow')
    im = noise(64, 64, (128, 116, 96), 16); d = ImageDraw.Draw(im)
    for k in range(0, 64, 32): d.line([(k, 0), (k, 63)], fill=(90, 80, 64)); d.line([(0, k), (63, k)], fill=(90, 80, 64))
    save('flats', 'P6STONF', im, 'stone floor')
    im = noise(64, 64, (26, 88, 44), 14); d = ImageDraw.Draw(im)
    for k in range(0, 64, 16): d.line([(0, k), (63, k)], fill=(22, 76, 38))
    save('flats', 'P6GCARP', im, 'Commons green carpet')
    im = noise(64, 64, (110, 28, 34), 14); d = ImageDraw.Draw(im)
    for x in range(8, 64, 32):
        for y in range(8, 64, 32): d.polygon([(x, y - 5), (x + 5, y), (x, y + 5), (x - 5, y)], fill=(170, 130, 60))
    save('flats', 'P6REDCF', im, 'office carpet')
    im = noise(64, 64, (70, 130, 110), 18); d = ImageDraw.Draw(im)
    for x in range(0, 64, 16): d.line([(x, 0), (x, 63)], fill=(50, 100, 84), width=2)
    save('flats', 'P6COPRF', im, 'copper roof')

    # ---- procedural sprites
    def sprite(name, im, grab, what): save('sprites', name, drawn_prop(name, im), what, grab, rgb=False)
    # slogan blocks: a stone block with one word of the slogan on it
    f = _font(20)
    for k, word in enumerate(SLOGANS):
        w = max(80, int(f.getlength(word)) + 24)
        im = Image.new('RGBA', (w, 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.rectangle([0, 0, w - 1, 39], fill=(36, 54, 110, 255), outline=(230, 230, 240, 255), width=3)
        d.text((w // 2, 21), word, fill=(255, 255, 255, 255), font=f, anchor='mm')
        sprite(f'P6SB{chr(65 + k)}0', im, (w // 2, 40), f'slogan block {word}')
    # keypad: brass, red or green light
    for k, col in enumerate([(255, 40, 30), (40, 230, 70)]):
        im = Image.new('RGBA', (20, 30), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.rectangle([0, 0, 19, 29], fill=(180, 150, 70, 255), outline=(80, 60, 20, 255))
        d.ellipse([7, 2, 12, 7], fill=col + (255,))
        for yy in range(10, 27, 5):
            for xx in (3, 8, 13): d.rectangle([xx, yy, xx + 3, yy + 2], fill=(60, 50, 30, 255))
        sprite(f'P6KP{chr(65 + k)}0', im, (10, 50), 'keypad ' + ('red' if k == 0 else 'green'))
    # a lobbyist's glossy business card (spinning: two frames)
    for k in range(2):
        w = 24 if k == 0 else 8
        im = Image.new('RGBA', (24, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        x0 = (24 - w) // 2
        d.rectangle([x0, 1, x0 + w - 1, 14], fill=(245, 240, 225, 255), outline=(150, 120, 50, 255))
        if k == 0: d.line([(4, 6), (19, 6)], fill=(30, 30, 30, 255)); d.line([(4, 10), (14, 10)], fill=(120, 120, 120, 255))
        sprite(f'P6CD{chr(65 + k)}0', im, (12, 8), 'business card')
    # snowflake
    im = Image.new('RGBA', (4, 4), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.ellipse([0, 0, 3, 3], fill=(245, 248, 255, 230))
    sprite('P6SNA0', im, (2, 2), 'snowflake')
    # the Canadian flag on a pole (decor)
    im = Image.new('RGBA', (64, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([4, 0, 7, 127], fill=(200, 170, 80, 255))
    d.rectangle([8, 6, 62, 34], fill=(255, 255, 255, 255)); d.rectangle([8, 6, 21, 34], fill=(215, 30, 40, 255)); d.rectangle([49, 6, 62, 34], fill=(215, 30, 40, 255))
    d.polygon([(35, 10), (38, 16), (43, 14), (41, 21), (45, 21), (35, 30), (25, 21), (29, 21), (27, 14), (32, 16)], fill=(215, 30, 40, 255))
    sprite('P6DFA0', im, (6, 128), 'Canadian flag')
    # Lexie's rig on the roof: laptop, microphone, ON AIR light
    im = Image.new('RGBA', (64, 48), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([4, 30, 44, 47], fill=(60, 60, 70, 255)); d.polygon([(8, 30), (40, 30), (44, 8), (12, 8)], fill=(40, 40, 50, 255))
    d.rectangle([50, 10, 53, 47], fill=(30, 30, 30, 255)); d.ellipse([46, 2, 58, 14], fill=(80, 80, 90, 255))
    d.rectangle([14, 12, 38, 20], fill=(200, 30, 30, 255)); d.text((16, 12), 'ON AIR', fill=(255, 230, 230, 255))
    sprite('P6LTA0', im, (32, 48), 'laptop and microphone')
    # the Table with the Mace
    im = Image.new('RGBA', (96, 48), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([2, 20, 93, 47], fill=(100, 64, 30, 255), outline=(60, 36, 16, 255))
    d.line([(10, 16), (86, 12)], fill=(220, 180, 60, 255), width=5); d.ellipse([80, 6, 92, 18], fill=(230, 190, 70, 255))
    sprite('P6TBA0', im, (48, 48), 'the Table with the Mace')
    # the television on its stand (the evening news)
    im = Image.new('RGBA', (56, 72), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([2, 0, 53, 38], fill=(30, 30, 34, 255)); d.rectangle([6, 4, 49, 34], fill=(60, 110, 170, 255))
    d.ellipse([20, 10, 34, 26], fill=(220, 180, 150, 255)); d.rectangle([18, 26, 36, 34], fill=(40, 40, 80, 255))
    d.rectangle([24, 38, 31, 60], fill=(70, 60, 50, 255)); d.rectangle([10, 60, 45, 71], fill=(90, 70, 50, 255))
    sprite('P6TVA0', im, (28, 72), 'television')
    # the desk bell
    im = Image.new('RGBA', (16, 12), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.pieslice([1, 1, 14, 20], 180, 360, fill=(220, 190, 80, 255)); d.rectangle([0, 10, 15, 11], fill=(60, 40, 20, 255))
    sprite('P6BLB0', im, (8, 12), 'desk bell')

    # ---- the Prime Minister's faces for the talking head (high resolution where it exists)
    for k, cell in enumerate(['ring', 'smile', 'talk', 'sincere', 'puzzled', 'dazed']):
        p = os.path.join(HIRES, 'PM_FACES', cell + '.png')
        if not os.path.exists(p): p = os.path.join(GAME, 'PM_FACES', cell + '.png')
        if os.path.exists(p):
            im = Image.open(p).convert('RGBA'); im = im.resize((192, round(im.height * 192 / im.width)), Image.LANCZOS)
            save('graphics', f'P6PF{k}', im, f'PM_FACES {cell} (drawn)', rgb=False)
        else:
            save('graphics', f'P6PF{k}', B.placeholder(f'P6PF{k}', ('PM_FACES', cell), (192, 190), 'face'), 'placeholder', rgb=False)
    # Lexie's and Vran's faces for the roof and the desk
    for k, (sid, cell) in enumerate([('LEXIE_FACES', 'deadpan'), ('LEXIE_FACES', 'talk'), ('A_FACE_LOOK', 'look0_mid'),
                                     ('A_FACE_BEAM', 'think0'), ('A_FACE_REACT', 'grin0')]):
        p = os.path.join(HIRES, sid, cell + '.png')
        if not os.path.exists(p): p = os.path.join(GAME, sid, cell + '.png')
        im = Image.open(p).convert('RGBA') if os.path.exists(p) else B.placeholder(f'P6FC{k}', (sid, cell), (128, 128), 'face')
        im = im.resize((128, round(im.height * 128 / im.width)), Image.LANCZOS)
        save('graphics', f'P6FC{k}', im, f'{sid} {cell}', rgb=False)
    # the Correction's ripple (FX_CORRECTION r1..r4) as screen graphics; the Hold her hand? button
    for k in range(4):
        p = os.path.join(HIRES, 'FX_CORRECTION', f'r{k + 1}.png')
        if not os.path.exists(p): p = os.path.join(GAME, 'FX_CORRECTION', f'r{k + 1}.png')
        im = Image.open(p).convert('RGBA') if os.path.exists(p) else Image.new('RGBA', (64, 112))
        save('graphics', f'P6RP{k}', im.resize((256, round(im.height * 256 / im.width)), Image.LANCZOS), 'FX_CORRECTION', rgb=False)
    for k, cell in enumerate(['open', 'greyed']):
        p = os.path.join(HIRES, 'UI_HOLDHAND', cell + '.png')
        if not os.path.exists(p): p = os.path.join(GAME, 'UI_HOLDHAND', cell + '.png')
        im = Image.open(p).convert('RGBA')
        save('graphics', f'P6HH{k}', im.resize((256, round(im.height * 256 / im.width)), Image.LANCZOS), 'UI_HOLDHAND', rgb=False)
    # ---- the desk, seen from above (stand-in for CS_DESK): green leather in an oak frame, the four places
    W, H = 640, 400
    im = noise(W, H, (92, 58, 30), 14).convert('RGB'); d = ImageDraw.Draw(im)
    d.rectangle([40, 30, W - 41, H - 31], fill=(34, 86, 52), outline=(170, 130, 60), width=4)
    for y in range(36, H - 36, 6): d.line([(46, y), (W - 47, y)], fill=(30, 80, 48))
    save('graphics', 'P6DESK', im, 'the Adviser\'s desk from above (stand-in for CS_DESK)')
    # the papers: plain cream sheet with a header band; the stamp
    im = Image.new('RGBA', (200, 136), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([4, 4, 199, 135], fill=(0, 0, 0, 90)); d.rectangle([0, 0, 195, 131], fill=(246, 240, 222, 255), outline=(120, 100, 70, 255))
    for y in range(44, 126, 10): d.line([(12, y), (183, y)], fill=(200, 192, 170, 255))
    save('graphics', 'P6PAPR', im, 'paper', rgb=False)
    im = Image.new('RGBA', (200, 70), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle([4, 4, 195, 65], 10, outline=(210, 40, 60, 230), width=6)
    d.text((100, 36), 'RETURNED', fill=(210, 40, 60, 230), font=_font(34), anchor='mm')
    save('graphics', 'P6STMP', im.rotate(12, expand=True, resample=Image.BICUBIC), 'RETURNED stamp', rgb=False)
    # the four places on the desk (icons)
    icons = {'P6ISGN': 'sign', 'P6ISHR': 'shred', 'P6IBEM': 'beam', 'P6IHID': 'hide'}
    for name, what in icons.items():
        im = Image.new('RGBA', (96, 96), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        if what == 'sign':
            d.rectangle([10, 30, 86, 80], fill=(240, 232, 210, 255), outline=(100, 80, 50, 255))
            d.line([(20, 66), (40, 54), (52, 66), (70, 50)], fill=(20, 30, 110, 255), width=3)
            d.line([(62, 12), (84, 40)], fill=(30, 30, 30, 255), width=5); d.polygon([(84, 40), (88, 48), (80, 44)], fill=(200, 170, 60, 255))
        elif what == 'shred':
            d.rectangle([8, 20, 88, 50], fill=(60, 60, 66, 255), outline=(20, 20, 20, 255)); d.rectangle([14, 30, 82, 36], fill=(10, 10, 10, 255))
            for x in range(16, 82, 6): d.line([(x, 52), (x + 2, 90)], fill=(240, 232, 210, 255), width=3)
        elif what == 'beam':
            d.rectangle([8, 8, 88, 88], fill=(130, 180, 240, 255), outline=(120, 90, 50, 255), width=5)
            d.line([(48, 8), (48, 88)], fill=(120, 90, 50, 255), width=4); d.line([(8, 48), (88, 48)], fill=(120, 90, 50, 255), width=4)
            d.arc([20, 20, 120, 120], 180, 270, fill=(255, 255, 255, 255), width=4)
        else:
            d.rectangle([6, 30, 90, 80], fill=(110, 70, 34, 255), outline=(60, 36, 16, 255), width=3)
            d.rectangle([12, 22, 84, 34], fill=(70, 44, 20, 255)); d.ellipse([40, 50, 56, 60], fill=(210, 170, 80, 255))
        save('graphics', name, im, f'desk place: {what}', rgb=False)
    build13(B)                                                                    # dev13: the finale's pictures


# =====================================================================================================
# dev13: the finale's own pictures (DESIGN_FINALE.md). Drawn art is used as soon as it is cut; until then these are
# drawn here (pictures made by this script, never engine text).
# =====================================================================================================
def _bold(size):
    for name in ('ariblk.ttf', 'impact.ttf', 'arialbd.ttf', 'georgiab.ttf'):
        p = os.path.join(os.environ.get('WINDIR', r'C:\Windows'), 'Fonts', name)
        if os.path.exists(p): return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def _art(sid, cell):
    for root in (HIRES, GAME):
        p = os.path.join(root, sid, cell + '.png')
        if os.path.exists(p): return Image.open(p).convert('RGBA')
    return None


PAPER_WORDS = [('BURRITO', 'TAX'), ('ADVISER', 'PAY', 'RISE'), ('BAN', 'TOOTHPICKS'), ('MORE', 'HORNS'), ('FREE', 'BUS', 'PASS'),
               ('BEARD', 'POLICY')]
PAPER_CELLS = ['burrito', 'payrise', 'toothpicks', 'horns', 'buspass', 'beard']


def build13(B):
    rng = np.random.default_rng(13)

    def save(folder, name, im, what, grab=None, rgb=False):
        B.write(os.path.join(B.MOD, folder, name + '.png'), B.png_bytes(im.convert('RGB') if rgb else im, grab))
        B.procedural.append(f'{name} ({what})')

    def sprite(name, im, grab, what): save('sprites', name, drawn_prop(name, im), what, grab)

    # ---- the desk, drawn large: the backdrop (UI_DESKBIG, else the four-slot UI_DESK still)
    im = _art('UI_DESKBIG', 'still') or _art('UI_DESK', 'still')
    if im is None: im = Image.new('RGBA', (960, 640), (60, 40, 24, 255))
    save('graphics', 'P6DSKB', im.resize((960, 640), Image.LANCZOS), 'the desk from above (UI_DESKBIG or UI_DESK)', rgb=True)
    # the six papers (UI_PAPERSBIG, else a clean sheet with the words lettered big by this script)
    sheet = _art('UI_PAPERS', 'memo')
    for k, cell in enumerate(PAPER_CELLS):
        im = _art('UI_PAPERSBIG', cell)
        if im is None:
            W, H = 420, 520
            im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
            d.rectangle([10, 10, W - 1, H - 1], fill=(0, 0, 0, 90))
            d.rectangle([0, 0, W - 11, H - 11], fill=(250, 246, 234, 255), outline=(120, 100, 70, 255), width=4)
            words = PAPER_WORDS[k]
            size = 96 if max(len(w) for w in words) <= 7 else 64
            f = _bold(size)
            y = 40
            for w in words:
                while f.getlength(w) > W - 60 and size > 30: size -= 4; f = _bold(size)
                d.text(((W - 10) // 2, y), w, fill=(20, 20, 20, 255), font=f, anchor='ma'); y += int(size * 1.12)
            # a small picture under the words, from the drawn paper props where it fits
            icon = {'beard': 'beard', 'burrito': 'card', 'buspass': 'invite'}.get(cell)
            if icon and _art('UI_PAPERS', icon) is not None:
                ic = _art('UI_PAPERS', icon); ic.thumbnail((150, 150))
                im.alpha_composite(ic, ((W - 10 - ic.width) // 2, min(H - 170, y + 10)))
            else:
                d.line([(70, H - 90), (W - 80, H - 90)], fill=(60, 60, 60, 255), width=3)
                d.text((70, H - 130), 'X', fill=(40, 40, 120, 255), font=_bold(40))
        save('graphics', f'P6PB{k}', im, f'paper {cell} (UI_PAPERSBIG or lettered stand-in)')
    # the two buttons, the pen, the stamp, the fold and the line (UI_DESKBUTTONS, else drawn here)
    desk = _art('UI_DESK', 'still')
    for k, (cell, word, col) in enumerate((('sign', 'SIGN', (40, 130, 70)), ('beam', 'BEAM', (40, 80, 170)))):
        im = _art('UI_DESKBUTTONS', cell)
        if im is None:
            W, H = 420, 260
            im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
            d.rounded_rectangle([6, 10, W - 1, H - 1], 30, fill=(0, 0, 0, 120))
            d.rounded_rectangle([0, 0, W - 7, H - 11], 30, fill=col + (255,), outline=(20, 20, 20, 255), width=6)
            d.rounded_rectangle([12, 12, W - 19, 40], 14, fill=tuple(min(255, c + 50) for c in col) + (255,))
            d.text(((W - 7) // 2, 22), word, fill=(255, 255, 255, 255), font=_bold(110), anchor='ma')
            if desk is not None:
                # the pen box and the window-and-beam box from the right-hand column of the four-slot desk
                box = (1262, 98, 1452, 258) if k == 0 else (1262, 486, 1452, 646)
                ic = desk.crop(box); ic.thumbnail((90, 76))
                im.alpha_composite(ic, ((W - 7 - ic.width) // 2, H - 11 - ic.height - 8))
        save('graphics', f'P6BT{k}', im, f'{word} button')
    pen = _art('UI_DESKBUTTONS', 'pen')
    if pen is None and desk is not None:
        pen = desk.crop((1282, 110, 1432, 246)).convert('RGBA')
        a = np.array(pen); bg = a[..., :3].astype(int).sum(axis=2) < 200; a[bg, 3] = 0; pen = Image.fromarray(a)
    save('graphics', 'P6BT2', pen if pen is not None else Image.new('RGBA', (64, 64)), 'pen')
    st = _art('UI_DESKBUTTONS', 'stamp')
    if st is None:
        st = Image.new('RGBA', (260, 120), (0, 0, 0, 0)); d = ImageDraw.Draw(st)
        d.rounded_rectangle([6, 6, 253, 113], 16, outline=(30, 110, 50, 230), width=8)
        d.text((130, 62), 'SIGNED', fill=(30, 110, 50, 230), font=_bold(56), anchor='mm')
        st = st.rotate(-10, expand=True, resample=Image.BICUBIC)
    save('graphics', 'P6BT3', st, 'signed mark')
    fold = _art('UI_DESKBUTTONS', 'fold') or _art('UI_PAPERS', 'fold1')
    save('graphics', 'P6BT4', fold if fold is not None else Image.new('RGBA', (64, 64)), 'paper folding into a beam')
    line = _art('UI_DESKBUTTONS', 'line')
    if line is None:
        line = Image.new('RGBA', (400, 60), (0, 0, 0, 0)); d = ImageDraw.Draw(line)
        d.line([(10, 50), (390, 10)], fill=(184, 220, 255, 255), width=8); d.line([(14, 48), (386, 12)], fill=(255, 255, 255, 255), width=3)
    save('graphics', 'P6BT5', line, 'the beam leaving')
    # the unmaking (FX_CLASH unmade1-4, else the Correction's rings in dark red)
    for k in range(4):
        im = _art('FX_CLASH', f'unmade{k + 1}')
        if im is None:
            im = _art('FX_CORRECTION', f'r{k + 1}') or Image.new('RGBA', (64, 64))
            a = np.array(im.convert('RGBA')).astype(np.float32)
            a[..., 0] = np.clip(a[..., 0] * 1.2 + 40, 0, 255); a[..., 1] *= 0.25; a[..., 2] *= 0.2
            im = Image.fromarray(a.astype(np.uint8))
        save('graphics', f'P6UN{k}', im.resize((256, 256), Image.LANCZOS), 'the unmaking')

    # ---- procedural sprites the finale needs
    def blank(w, h): return Image.new('RGBA', (w, h), (0, 0, 0, 0))
    # sparks: C ice blue, D dark red (A and B are SHOTS_HERO spark1-2)
    for fr, col in (('C', (190, 230, 255)), ('D', (220, 40, 20))):
        im = blank(12, 12); d = ImageDraw.Draw(im); d.ellipse([1, 1, 10, 10], fill=col + (255,)); d.ellipse([4, 4, 7, 7], fill=(255, 255, 255, 255))
        sprite(f'P6SK{fr}0', im, (6, 6), 'spark')
    # lightning specks: A pale blue-white, B red
    for fr, col in (('A', (200, 230, 255)), ('B', (255, 70, 40))):
        im = blank(10, 10); d = ImageDraw.Draw(im); d.ellipse([0, 0, 9, 9], fill=col + (200,)); d.ellipse([3, 3, 6, 6], fill=(255, 255, 255, 255))
        sprite(f'P6LN{fr}0', im, (5, 5), 'lightning')
    # blood: A, B bits in the air, C a splat, D a pool on the floor
    for fr, r in (('A', 3), ('B', 4)):
        im = blank(10, 10); d = ImageDraw.Draw(im); d.ellipse([5 - r, 5 - r, 4 + r, 4 + r], fill=(140, 8, 8, 255)); sprite(f'P6BD{fr}0', im, (5, 5), 'blood')
    im = blank(16, 6); d = ImageDraw.Draw(im); d.ellipse([0, 0, 15, 5], fill=(120, 6, 6, 255)); sprite('P6BDC0', im, (8, 6), 'blood splat')
    im = blank(96, 96); d = ImageDraw.Draw(im)
    for _ in range(9):
        x, y, r = int(rng.integers(20, 76)), int(rng.integers(20, 76)), int(rng.integers(10, 24))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(110, 4, 4, 235))
    sprite('P6BDD0', im, (48, 48), 'blood pool')
    # Focus shard: a pale blue crystal, two frames
    for fr, glow in (('A', 255), ('B', 190)):
        im = blank(16, 24); d = ImageDraw.Draw(im)
        d.polygon([(8, 0), (15, 9), (8, 23), (1, 9)], fill=(90, 160, 255, 255), outline=(220, 240, 255, glow)); d.line([(8, 2), (8, 20)], fill=(230, 245, 255, glow))
        sprite(f'P6FS{fr}0', im, (8, 24), 'Focus shard')
    # ammunition: a box of bullets, a box of shells, a crate of fireworks
    for name, col, lab in (('P6ABA0', (150, 120, 40), 'bullets'), ('P6ASA0', (170, 40, 30), 'shells'), ('P6AFA0', (200, 30, 40), 'fireworks')):
        im = blank(28, 20); d = ImageDraw.Draw(im); d.rectangle([0, 4, 27, 19], fill=col + (255,), outline=(30, 20, 10, 255))
        if lab == 'fireworks':
            for x in (5, 13, 21): d.rectangle([x, 0, x + 4, 6], fill=(240, 240, 240, 255))
        else: d.rectangle([4, 8, 23, 12], fill=(230, 210, 150, 255))
        sprite(name, im, (14, 20), lab)
    # the mortar shell and its burst
    for fr, c in (('A', (220, 40, 40)), ('B', (255, 200, 60))):
        im = blank(12, 12); d = ImageDraw.Draw(im); d.ellipse([1, 1, 10, 10], fill=c + (255,)); sprite(f'P6MT{fr}0', im, (6, 6), 'fireworks shell')
    for k, fr in enumerate('ABCD'):
        s = 40 + k * 20; im = blank(s, s); d = ImageDraw.Draw(im)
        for _ in range(26 - k * 4):
            a = rng.uniform(0, 6.283); r = rng.uniform(0, s / 2 - 2); x, y = s / 2 + r * math.cos(a), s / 2 + r * math.sin(a)
            col = [(255, 240, 120), (255, 120, 40), (120, 220, 255), (255, 80, 200)][int(rng.integers(0, 4))]
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=col + (255 - k * 50,))
        sprite(f'P6EX{fr}0', im, (s // 2, s // 2), 'fireworks burst')
    # the ward: a red ring
    im = blank(48, 48); d = ImageDraw.Draw(im); d.ellipse([2, 2, 45, 45], outline=(230, 40, 30, 255), width=4); d.ellipse([10, 10, 37, 37], outline=(255, 140, 60, 200), width=2)
    sprite('P6WRA0', im, (24, 24), 'ward')
    # guns in hand (stand-ins until the core's hands): A ready, B firing, C on the floor
    def gun(name, body, barrel, extra=None):
        for fr in 'ABC':
            if fr == 'C':
                im = blank(48, 20); d = ImageDraw.Draw(im); d.rectangle([2, 6, 30, 14], fill=body); d.rectangle([30, 8, 46, 11], fill=barrel)
                sprite(f'{name}C0', im, (24, 20), 'gun on the floor'); continue
            im = blank(200, 190); d = ImageDraw.Draw(im)
            d.polygon([(80, 190), (120, 190), (118, 110), (82, 110)], fill=(214, 176, 140, 255))   # the hand and forearm
            d.rectangle([84, 80, 116, 136], fill=body); d.rectangle([92, 40 if extra else 50, 108, 84], fill=barrel)
            if extra: d.rectangle([70, 100, 84, 124], fill=extra)
            if fr == 'B': d.polygon([(100, 40), (86, 38), (100, 6), (114, 38)], fill=(255, 230, 120, 255)); d.ellipse([88, 28, 112, 52], fill=(255, 220, 90, 230))
            sprite(f'{name}{fr}0', im, (100, 190), 'gun (stand-in)')
    gun('P6GP', (50, 50, 56, 255), (30, 30, 34, 255))
    gun('P6GS', (110, 70, 34, 255), (60, 60, 64, 255), (90, 56, 28, 255))
    gun('P6GM', (40, 40, 44, 255), (24, 24, 28, 255), (40, 40, 44, 255))
    gun('P6GR', (190, 30, 40, 255), (210, 40, 50, 255), (230, 200, 60, 255))
    # the Critic's ledgers and cabinets, the benches, the Hill props: only where not drawn yet
    have_ = lambda sid: os.path.isdir(os.path.join(GAME, sid))
    if not have_('FX_LEDGER'):
        for k, fr in enumerate('ABCD'):
            im = blank(24, 20); d = ImageDraw.Draw(im); d.rectangle([2, 4 + k % 2, 21, 17 - k % 2], fill=(90, 50, 26, 255), outline=(40, 20, 10, 255)); d.line([(11, 4), (11, 17)], fill=(240, 230, 200, 255))
            sprite(f'P6LG{fr}0', im, (12, 10), 'ledger')
        for k, fr in enumerate('EFGH'):
            s = 40 + k * 16; im = blank(s, s); d = ImageDraw.Draw(im)
            d.ellipse([k * 3, k * 3, s - 1 - k * 3, s - 1 - k * 3], fill=(255, 150 - k * 30, 40, 230 - k * 50))
            for _ in range(6): x, y = int(rng.integers(0, s - 8)), int(rng.integers(0, s - 8)); d.rectangle([x, y, x + 6, y + 8], fill=(240, 230, 200, 200))
            sprite(f'P6LG{fr}0', im, (s // 2, s // 2), 'ledger burst')
        for k, fr in enumerate('ABCD'):
            im = blank(36, 64); d = ImageDraw.Draw(im)
            a = 120 + k * 45 if k < 3 else 255
            d.rectangle([2, 2, 33, 63], fill=(130, 134, 140, min(255, a)), outline=(200, 40, 30, 255), width=2)
            for y in (8, 23, 38, 53): d.rectangle([12, y, 24, y + 4], fill=(60, 60, 66, 255))
            sprite(f'P6CB{fr}0', im, (18, 64), 'filing cabinet')
    if not have_('ITEMS_BENCHES'):
        for k, fr in enumerate('ABC'):
            im = blank(96, 48); d = ImageDraw.Draw(im)
            if k < 2:
                d.rectangle([2, 4, 93, 30], fill=(30, 96, 50, 255), outline=(20, 50, 26, 255)); d.rectangle([4, 30, 91, 40], fill=(26, 80, 42, 255))
                for x in (6, 86): d.rectangle([x, 36, x + 4, 47], fill=(80, 50, 24, 255))
                if k == 1:
                    for _ in range(5): x = int(rng.integers(8, 86)); d.line([(x, 6), (x + 6, 28)], fill=(220, 210, 170, 255), width=2)
            else:
                d.polygon([(2, 47), (30, 30), (46, 47)], fill=(30, 96, 50, 255)); d.polygon([(50, 47), (70, 26), (94, 47)], fill=(26, 80, 42, 255))
                for _ in range(8): x = int(rng.integers(4, 90)); d.line([(x, 44), (x + 4, 36)], fill=(110, 70, 34, 255), width=2)
            sprite(f'P6BN{fr}0', im, (48, 48), 'bench')
    if not have_('ITEMS_HILLWAR'):
        im = blank(64, 40); d = ImageDraw.Draw(im)
        d.rectangle([2, 4, 61, 7], fill=(150, 150, 156, 255)); d.rectangle([2, 26, 61, 29], fill=(150, 150, 156, 255))
        for x in range(4, 62, 8): d.line([(x, 4), (x, 29)], fill=(130, 130, 136, 255), width=2)
        for x in (6, 54): d.polygon([(x - 6, 39), (x + 6, 39), (x, 29)], fill=(110, 110, 116, 255))
        sprite('P6HWA0', im, (32, 40), 'riot barrier')
        im = blank(120, 90); d = ImageDraw.Draw(im)
        d.polygon([(4, 30), (60, 2), (116, 30)], fill=(245, 245, 245, 255)); d.rectangle([8, 30, 112, 89], fill=(232, 232, 236, 255)); d.rectangle([40, 44, 80, 89], fill=(60, 60, 70, 255))
        for x in range(6, 116, 12): d.polygon([(x, 30), (x + 12, 30), (x + 6, 38)], fill=(210, 30, 40, 255) if (x // 12) % 2 else (255, 255, 255, 255))
        sprite('P6HWB0', im, (60, 90), 'Canada Day tent')
        im = blank(40, 30); d = ImageDraw.Draw(im); d.rectangle([2, 8, 37, 29], fill=(150, 110, 60, 255), outline=(80, 50, 20, 255))
        for x in (8, 18, 28): d.ellipse([x - 5, 0, x + 5, 12], fill=(200, 40, 40, 255))
        sprite('P6HWC0', im, (20, 30), 'crate of fireworks')
        im = blank(48, 48); d = ImageDraw.Draw(im)
        for (x0, y0) in ((2, 24), (24, 24), (13, 2)): d.rectangle([x0, y0, x0 + 21, y0 + 21], fill=(160, 120, 70, 255), outline=(90, 60, 30, 255))
        sprite('P6HWD0', im, (24, 48), 'crates')
