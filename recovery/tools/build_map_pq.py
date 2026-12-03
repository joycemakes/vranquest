"""Part Five remade (dev14): generate MAP05, the Ministry of Conformity in Quebec City, in UDMF as mod/maps/MAP05.wad.
Run:  python -I dev14/tools/build_map_pq.py

Uses tools/build_map.py as a library (as build_map_basement.py does): its sector model (rectangles; rooms that touch
share edges; walls are void gaps), its UDMF writer and every validation (no overlaps, closed sectors, known textures,
things inside sectors and clear of walls, solid doors lower-unpegged, no untextured steps), then its re-parse.

The floors are side by side in x (floor n starts at x = 3000 n); the lifts carry him between them (the handler puts
him on the next floor's lift-in at 3000 n + 704, 64). Coordinates marked SHARED are repeated in zscript/pq_handler.zs.
  floor 0: the plaza (snow, sky), the revolving-door vestibule, the lobby and waiting room (80 orange chairs), the
           counter with Jeff behind it and the NOW SERVING board on the wall, the gate (tag 801), the lift (to 1)
  floor 1: Inspections (cubicles), door 802, the Inspector General's hall, door 803, the lift (to 2)
  floor 2: the Archive (ledges both sides at 88 (within the arena watchdog's 96) for the archivists, four pneumatic tubes), door 804, the stamping
           hall (the Stamp runs on the ceiling), door 805, the lift (to 3)
  floor 3: the Translation Pool (dark, booths), door 806, the lift (to 4)
  floor 4: the corner office, the Deputy Minister behind the great desk
"""
import os, re, sys, struct

T = os.path.dirname(os.path.abspath(__file__)); DEV = os.path.dirname(T)
sys.path.insert(0, T)
import build_map as M          # noqa: E402
import build_assets as A       # noqa: E402
import build_dp_assets as DP   # noqa: E402
import build_pq_assets as PQ   # noqa: E402
try:
    import p5_art as P5        # noqa: E402  (the Part 5 sky)
    P5N = set(P5.TEXTURE_NAMES)
except Exception:
    P5N = set()

MOD = os.path.join(DEV, 'mod'); BUILD = os.path.join(DEV, 'build')
_base = A.all_texture_names
A.all_texture_names = lambda: _base() | DP.texture_names() | PQ.texture_names() | P5N | {'QSPRINK'}   # b12 QS: the sprinkler panel (tools/vrq_assets)
# b12 QS (Chris's ChatGPT handoff): six solid 80x80 columns in the waiting room, two with the red sprinkler panel on
# their south face ((480,860) and (1056,1460)); chairs within 57 of a column are left out. SHARED: pq_actors.zs
# VrqWallCourier.PickFace and pq_handler.zs (the panels at (480,814) and (1056,1414)).
COLUMNS = [(x, y) for y in (860, 1160, 1460) for x in (480, 1056)]
PANELS = {(480, 860), (1056, 1460)}
S, rect, door = M.S, M.rect, M.door
SKY = 'F_SKY1'
LOCK = 801


def doomednums():
    out = {}
    for fn in sorted(os.listdir(MOD)):
        if not fn.lower().startswith('mapinfo.'): continue
        for blk in re.findall(r'DoomEdNums\s*\{(.*?)\}', open(os.path.join(MOD, fn), encoding='utf-8-sig').read(), re.S | re.I):
            out.update({cls: int(num) for num, cls in re.findall(r'(\d+)\s*=\s*"?(\w+)"?', blk)})
    return out


M.doomednums = doomednums


def T_(cls, x, y, ang=90, h=0, **args):
    d = {f'arg{k[1:]}': v for k, v in args.items()}
    if h: d['height'] = h
    return (cls, x, y, ang, d) if d else (cls, x, y, ang)


def prop(fr, x, y, solid=0, pct=0):
    return T_('VrkPQSolidProp' if solid else 'VrkPQProp', x, y, 90, a0=fr, a1=solid, a2=pct)


def liftin(n):
    ox = 3000 * n
    S(f'F{n}_LIFTIN', rect(ox + 640, 0, ox + 768, 128), 0, 128, ftex='PQFLOOR', ctex='PQCEIL', light=176, wall='PQLIFT', header='PQLIFT')


def ministry():
    for lst in (M.SECTORS, M.TEXRULES, M.LINERULES, M.SPLITS, M.THINGS): lst.clear()
    M.AUTO_TAG = 820
    M.RADIUS.update({'VrkPQSolidProp': 24, 'VrkPQCooler': 12, 'VrkPQJeff': 16, 'VrkPQMinister': 26})
    COLD = 0xC8D4FF; WARM = 0xFFF0E0
    # ---------------------------------------------------------------- floor 0 (SHARED: arena box (16,528)-(1520,1776))
    S('PLAZA', rect(256, 0, 1280, 448), 0, 640, ftex='PQSNOWF', ctex=SKY, light=176, wall='PQCONC', color=COLD)
    S('VEST', rect(704, 448, 832, 512), 0, 128, ftex='PQFLOOR', ctex='PQCEIL', light=160, wall='PQGLASS', header='PQCONC')
    S('LOBBY', rect(0, 512, 1536, 1792), 0, 256, ftex='PQFLOOR', ctex='PQCEIL', light=184, wall='PQLOBBY', header='PQLOBBY', color=WARM)
    S('COUNTER_W', rect(0, 1792, 1280, 1824), 40, 256, ftex='PQWOODF', ctex='PQCEIL', light=184, wall='PQLOBBY', riser='PQCOUNT', color=WARM)
    door('GATE', (1280, 1792, 1408, 1824), 0, face='PQDOOR', tag=801, lock=LOCK)
    S('COUNTER_E', rect(1408, 1792, 1536, 1824), 40, 256, ftex='PQWOODF', ctex='PQCEIL', light=184, wall='PQLOBBY', riser='PQCOUNT', color=WARM)
    S('BEHIND', rect(0, 1824, 1536, 2048), 0, 256, ftex='PQFLOOR', ctex='PQCEIL', light=176, wall='PQLOBBY', header='PQLOBBY', color=WARM)
    S('LIFT0', rect(704, 2048, 832, 2176), 0, 128, ftex='PQFLOOR', ctex='PQCEIL', light=176, wall='PQLIFT', header='PQLIFT')
    M.THINGS += [('PLAYER1', 768, 120, 90), T_('VrkPQJeff', 768, 1900, 270), T_('VrkPQBoard', 768, 2030, 270, h=110),
                 prop(0, 300, 700, solid=16, pct=70), T_('VrkPQCooler', 64, 1700, 0), T_('VrkPQCooler', 1472, 1700, 180),
                 T_('VrkPQLift', 768, 2160, 270, h=32, a0=1)]
    M.THINGS += [prop(2, x, y, pct=55) for x in range(300, 1300, 104) for y in range(900, 1600, 150)
                 if not any(abs(x - cx) < 57 and abs(y - cy) < 57 for cx, cy in COLUMNS)]           # 50 chairs (b12: less those at the columns)
    M.THINGS += [prop(9, x, 1860, pct=80) for x in (420, 1116)]                                         # desks behind the counter
    # ---------------------------------------------------------------- floor 1: Inspections
    liftin(1)
    S('F1_ROOM', rect(3000, 128, 4408, 1408), 0, 256, ftex='PQCARP', ctex='PQCEIL', light=184, wall='PQCUBE', header='PQCONC')
    door('F1_DOOR', (3640, 1408, 3768, 1440), 0, face='PQDOOR', tag=802, lock=LOCK)
    S('F1_IG', rect(3000, 1440, 4408, 2496), 0, 320, ftex='PQCARP', ctex='PQCEIL', light=176, wall='PQCONC', header='PQCONC')
    door('F1_EXIT', (3640, 2496, 3768, 2528), 0, face='PQDOOR', tag=803, lock=LOCK)
    S('F1_LIFTUP', rect(3640, 2528, 3768, 2656), 0, 128, ftex='PQFLOOR', ctex='PQCEIL', light=176, wall='PQLIFT', header='PQLIFT')
    M.THINGS += [prop(4, x, y, solid=28, pct=80) for x in (3200, 3400, 4008, 4208) for y in (400, 720, 1040)]
    M.THINGS += [prop(5, x, y, solid=20, pct=80) for x in (3100, 4308) for y in (1700, 2000, 2300)]
    M.THINGS += [T_('VrkPQCooler', 3060, 1340, 0), T_('VrkPQCooler', 4348, 1340, 180), T_('VrkPQCooler', 3060, 2440, 0),
                 T_('VrkPQLift', 3704, 2636, 270, h=32, a0=2)]
    # ---------------------------------------------------------------- floor 2: the Archive and the stamping hall
    liftin(2)
    S('F2_HALL', rect(6128, 128, 7280, 1408), 0, 320, ftex='PQWOODF', ctex='PQCEIL', light=160, wall='PQSHELF', header='PQSHELF')
    S('F2_LEDGE_W', rect(6000, 128, 6128, 1408), 88, 320, ftex='PQWOODF', ctex='PQCEIL', light=150, wall='PQSHELF', riser='PQSHELF')
    S('F2_LEDGE_E', rect(7280, 128, 7408, 1408), 88, 320, ftex='PQWOODF', ctex='PQCEIL', light=150, wall='PQSHELF', riser='PQSHELF')
    door('F2_DOOR', (6640, 1408, 6768, 1440), 0, face='PQDOOR', tag=804, lock=LOCK)
    S('F2_STAMP', rect(6000, 1440, 7408, 2752), 0, 384, ftex='PQFLOOR', ctex='PQCEIL', light=168, wall='PQSHELF', header='PQCONC')
    door('F2_EXIT', (6640, 2752, 6768, 2784), 0, face='PQDOOR', tag=805, lock=LOCK)
    S('F2_LIFTUP', rect(6640, 2784, 6768, 2912), 0, 128, ftex='PQFLOOR', ctex='PQCEIL', light=176, wall='PQLIFT', header='PQLIFT')
    M.THINGS += [prop(5, x, y, solid=20, pct=110) for x in (6400, 6560, 6848, 7008) for y in (480, 900)]
    M.THINGS += [prop(6, x, y, pct=90) for x in (6150, 7258) for y in (420, 820, 1220)]
    M.THINGS += [T_('VrkPQTube', x, 1380, 270, h=96) for x in (6300, 6540, 6870, 7110)]
    M.THINGS += [T_('VrkPQCooler', 6200, 200, 90), T_('VrkPQCooler', 7208, 200, 90), T_('VrkPQCooler', 6060, 1500, 0),
                 T_('VrkPQLift', 6704, 2892, 270, h=32, a0=3)]
    # ---------------------------------------------------------------- floor 3: the Translation Pool
    liftin(3)
    S('F3_POOL', rect(9000, 128, 10408, 1664), 0, 256, ftex='PQOFFLR', ctex='PQCEIL', light=112, wall='PQGLASS', header='PQCONC', color=0xC0C8FF)
    door('F3_EXIT', (9640, 1664, 9768, 1696), 0, face='PQDOOR', tag=806, lock=LOCK)
    S('F3_LIFTUP', rect(9640, 1696, 9768, 1824), 0, 128, ftex='PQFLOOR', ctex='PQCEIL', light=176, wall='PQLIFT', header='PQLIFT')
    M.THINGS += [prop(8, x, y, solid=24, pct=80) for x in range(9150, 10300, 220) for y in (300, 1480)]
    M.THINGS += [T_('VrkPQCooler', 9050, 200, 0), T_('VrkPQCooler', 10358, 200, 180), T_('VrkPQLift', 9704, 1804, 270, h=32, a0=4)]
    # ---------------------------------------------------------------- floor 4: the corner office (SHARED: her desk)
    liftin(4)
    S('F4_OFFICE', rect(12000, 128, 13408, 1536), 0, 320, ftex='PQOFFLR', ctex='PQCEIL', light=176, wall='PQOFFIC', header='PQOFFIC', color=0xFFE8D0)
    M.THINGS += [T_('VrkPQMinister', 12704, 1400, 270), prop(9, 12704, 1340, pct=170)]
    M.THINGS += [prop(5, x, y, solid=20, pct=80) for x in (12100, 13308) for y in (500, 900, 1300)]
    M.THINGS += [T_('VrkPQCooler', x, y, 90) for x in (12050, 13358) for y in (200, 1480)]
    from secret_room_layout import add_rooms
    add_rooms(M, 'MAP05')
    return 'MAP05'


def checks(used_tex):
    errs = []
    have = A.all_texture_names()
    for t in sorted(used_tex):
        if t not in have: errs.append(f'texture {t} is not made by any asset script')
    zs = ''
    for f in sorted(os.listdir(os.path.join(MOD, 'zscript'))):
        zs += open(os.path.join(MOD, 'zscript', f), encoding='utf-8-sig').read() + '\n'
    classes = set(re.findall(r'^\s*class\s+(\w+)', zs, re.M))
    ed = doomednums()
    for t in M.THINGS:
        if t[0] == 'PLAYER1': continue
        if t[0] not in ed: errs.append(f'thing class {t[0]} has no DoomEdNum')
        elif t[0] not in classes: errs.append(f'thing class {t[0]} not defined in ZScript')
    locks = set()
    for fn in os.listdir(MOD):
        if fn.lower().startswith('lockdefs.'):
            locks |= set(int(x) for x in re.findall(r'^\s*Lock\s+(\d+)', open(os.path.join(MOD, fn), encoding='utf-8-sig').read(), re.M))
    for s in M.SECTORS:
        if s.door and s.door['lock'] is not None and s.door['lock'] not in locks: errs.append(f'{s.name}: lock {s.door["lock"]} undefined')
    tags = {s.tag for s in M.SECTORS}
    for t in (801, 802, 803, 804, 805, 806):
        if t not in tags: errs.append(f'the handler opens tag {t}, which no sector has')
    return errs


def add_columns(vertices, linedefs, sidedefs):
    """b12 QS: each column is a void inside the lobby: four one-sided blocking lines facing out into the lobby."""
    lobby = next(i for i, s in enumerate(M.SECTORS) if s.name == 'LOBBY')
    for cx, cy in COLUMNS:
        v0 = len(vertices)
        for dx, dy in ((-40, -40), (40, -40), (40, 40), (-40, 40)):
            vertices.append(dict(x=float(cx + dx), y=float(cy + dy)))
        for k in range(4):
            tex = 'QSPRINK' if (cx, cy) in PANELS and k == 0 else 'PQCONC'
            linedefs.append(dict(v1=v0 + k, v2=v0 + (k + 1) % 4, blocking=True, sidefront=len(sidedefs)))
            sidedefs.append(dict(sector=lobby, texturemiddle=tex))


def write_wad(path, textmap, name):
    lumps = [(name, b''), ('TEXTMAP', textmap.encode('ascii')), ('ENDMAP', b'')]
    data = b''; dirs = []; off = 12
    for n, body in lumps:
        dirs.append((off, len(body), n)); data += body; off += len(body)
    head = b'PWAD' + struct.pack('<ii', len(lumps), off)
    dirb = b''.join(struct.pack('<ii8s', o, s, n.encode('ascii')) for o, s, n in dirs)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f: f.write(head + data + dirb)


def main():
    name = ministry()
    try:
        allpts, vid, lines, _ = M.build()
        vertices, linedefs, sidedefs, sectors, things = M.make_udmf(allpts, vid, lines)
        add_columns(vertices, linedefs, sidedefs)
        text = M.write_textmap(vertices, linedefs, sidedefs, sectors, things)
        errs, counts, used_tex = M.verify_textmap(text)
        errs += checks(used_tex)
        e3, w3 = M.thing_checks(linedefs, vertices, sidedefs)
        errs += e3 + M.step_texture_checks(linedefs, sidedefs, sectors)
        for w in w3: print('warning:', w)
        if errs:
            for e in errs: print('ERROR:', e)
            raise M.MapError(f'{len(errs)} errors: {name}.wad not written')
    except M.MapError as e:
        print('MAP BUILD FAILED:', e); sys.exit(1)
    out = os.path.join(MOD, 'maps', name + '.wad')
    write_wad(out, text, name)
    os.makedirs(BUILD, exist_ok=True)
    M.preview(vertices, linedefs, sidedefs, sectors, os.path.join(BUILD, name + '_preview.png'))
    print(f'{name}: {counts} -> {out} ({os.path.getsize(out):,} bytes); textures: {" ".join(sorted(used_tex))}')


if __name__ == '__main__':
    main()
