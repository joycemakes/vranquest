"""Generate MAP03 "Undisclosed Location: Scandinavia" (Part 3, the Jake level) in UDMF: dev3/mod/maps/MAP03.wad.
Run:  python -I dev3/tools/build_map_scandi.py

THE PLACE (the owner, 1 December 2026): a wide open forest, bigger than the other levels: a red cabin and its
things in the middle of sparse tundra forest. So the map is one open snowfield 8704 x 6656 with single trees, a
thicker stand of old pines in the west (where he meets himself at night), a frozen stream down the east side, a
frozen lake in the north-west, and the wall of the real forest far off all round.

It reuses tools/build_map.py (the MAP01 generator) for the sector rules (rectangles, shared edges split
automatically, no holes) and all of its validation. Because a sector cannot have a hole, the open ground is tiled
round the features by tile_open() below: a grid through every feature edge, merged back into long strips.

Layout (y grows north; the cabin is at the origin):
  - the way in: a trodden path from the south edge to the cabin's front yard (the door and the mood board are on the
    cabin's south face); the cabin's inside is a separate room off the map, reached through the door by script
  - the snow ring behind the cabin (north)
  - Jake's course east of the ring, run from its east end back west: the start, four stumps over a pool of the
    frozen stream, a strip of bank, a log over a pond, the run-up, the gorge (a running jump), the rope net (three
    jumps up) and the top, which drops into the ring. Jake keeps pace along the lane north of it.
  - the old pines in the west: the inner demon, at night
Sector tag 300: every outdoor sector (night and morning change their light).
"""
import os, re, sys, math, random

T = os.path.dirname(os.path.abspath(__file__)); DEV = os.path.dirname(T)
sys.path.insert(0, T)
import build_map as M  # noqa: E402  (dev3 copy; importing it defines MAP01, which is cleared below)

M.SECTORS.clear(); M.TEXRULES.clear(); M.LINERULES.clear(); M.SPLITS.clear(); M.THINGS.clear()
S, rect = M.S, M.rect
TR, SPLITS, THINGS = M.TEXRULES, M.SPLITS, M.THINGS

SKY = 320
OUT = 300               # tag: every outdoor sector
DAY = 0xF4F8FF; INSIDE = 0xFFD6A0
X0, X1, Y0, Y1 = -4096, 4608, -3072, 3584          # the snowfield
FEATURES = []           # (x0, y0, x1, y1): rectangles the open ground is tiled round
FLAT = []               # rectangles the ground stays level near


def out(name, r, floor=0, ftex='P3SNOW', wall='P3PINES', riser='P3ROCK', light=192, flat=True, **k):
    """An outdoor sector that is a feature of the place (its own rectangle)."""
    FEATURES.append(tuple(r))
    if flat: FLAT.append(tuple(r))
    return S(name, rect(*r), floor, SKY, ftex=ftex, ctex='F_SKY1', light=light, wall=wall, riser=riser, tag=OUT,
             color=DAY, **k)


# ---------------------------------------------------------------- the cabin, its yard, the way in, the ring
CAB = (-224, -112, 224, 112)
FEATURES.append(CAB); FLAT.append(CAB)
S('CABIN', rect(*CAB), 128, SKY, ftex='P3ROOF', ctex='F_SKY1', light=192, wall='P3PINES', riser='P3REDCB', tag=0,
  color=DAY)
out('YARD', (-512, -512, 512, -112), ftex='P3TROD')
SPLITS += [(-32, -112), (32, -112)]
TR += [('YARD', (-32, -112), (32, -112), 'lower', 'P3DOOR')]
out('PATH_IN', (-64, -2816, 64, -512), ftex='P3TROD')
out('RING', (-448, 240, 448, 1040), ftex='P3TROD')
RC = (0, 640)

# ---------------------------------------------------------------- the course (run east to west)
BY0, BY1 = 512, 768     # the band the course runs along
BED = -48
out('C_START', (2368, BY0, 2496, BY1), ftex='P3TROD')
# the pool of the stream, four stumps across it: 72 x 72, 48 apart (too far to step: a jump each), zigzagging
SW = 72
STUMPS = [(2248, 596), (2128, 636), (2008, 580), (1888, 624)]            # in the order he takes them
xs = [1840]
for x, y in sorted(STUMPS): xs += [x, x + SW]
xs.append(2368)
for i in range(len(xs) - 1):
    x0, x1 = xs[i], xs[i + 1]
    st = next(((sx, sy) for sx, sy in STUMPS if sx == x0), None)
    if st is None:
        out(f'POOL_{i}', (x0, BY0, x1, BY1), BED, ftex='P3ICE')
    else:
        sx, sy = st
        out(f'POOL_{i}S', (x0, BY0, x1, sy), BED, ftex='P3ICE')
        out(f'STUMP{STUMPS.index(st) + 1}', (x0, sy, x1, sy + SW), 0, ftex='P3STMPF', riser='P3BARK')
        out(f'POOL_{i}N', (x0, sy + SW, x1, BY1), BED, ftex='P3ICE')
# the stream itself, shallow, running the whole way down the east side (the pool is where it is deep)
out('STREAM_N', (1968, BY1, 2224, Y1), -16, ftex='P3ICE', flat=False)
out('STREAM_S', (1968, Y0, 2224, BY0), -16, ftex='P3ICE', flat=False)
out('L1', (1792, BY0, 1840, BY1))
# the pond, and the log across it (24 wide, 320 long)
out('POND_S', (1472, 448, 1792, 628), BED, ftex='P3ICE')
out('LOG', (1472, 628, 1792, 652), 0, ftex='P3LOGF', riser='P3BARK')
out('POND_N', (1472, 652, 1792, 832), BED, ftex='P3ICE')
# the run-up and the gorge (192 across, 320 deep: a run alone does not carry him over, a running jump does): it runs south out of the course into the open
out('L2', (1216, BY0, 1472, BY1), ftex='P3TROD')
out('GORGE', (1024, 128, 1216, 832), -320, wall='P3ROCK', light=150)
out('L3', (960, BY0, 1024, BY1), ftex='P3TROD')
# the rope net: three jumps up (32 each), and the top, which drops into the ring on its west side
out('NET1', (896, BY0, 960, BY1), 32, ftex='P3LOGF', riser='P3NET')
out('NET2', (832, BY0, 896, BY1), 64, ftex='P3LOGF', riser='P3NET')
out('TOP', (640, BY0, 832, BY1), 96, riser='P3ROCK')
TR += [('NET2', (832, BY0), (832, BY1), 'lower', 'P3NET')]
for a, b in (((1024, 128), (1024, 832)), ((1216, 128), (1216, 832)), ((1024, 128), (1216, 128)), ((1024, 832), (1216, 832))):
    TR.append(('GORGE', a, b, 'lower', 'P3ROCK'))
# Jake's lane along the north side, trodden: from the ring out to the start
out('LANE_W', (448, 864, 1968, 928), ftex='P3TROD')
out('LANE_E', (2224, 864, 2496, 928), ftex='P3TROD')

# ---------------------------------------------------------------- the old pines (west) and the lake (north-west)
out('WOODS', (-3328, 128, -1920, 1536), light=176)
out('LAKE', (-3072, 2176, -1792, 3072), -8, ftex='P3ICE', flat=False)


# ---------------------------------------------------------------- the open ground, tiled round all of that
def near_flat(cx, cy, pad=560):
    return any(x0 - pad < cx < x1 + pad and y0 - pad < cy < y1 + pad for x0, y0, x1, y1 in FLAT)


def ground(cx, cy):
    """(floor, light) of the open ground at a point: level near anything that matters, low drifts further out."""
    if near_flat(cx, cy): return 0, 192
    k = (int(cx // 768) * 7349 + int(cy // 768) * 9151) & 0xffff
    r = random.Random(k)
    return r.choice([0, 0, 0, 8, 8, 16, 0, 24]), r.choice([184, 188, 192, 192, 196, 200])


def tile_open():
    gx = sorted({X0, X1} | {v for f in FEATURES for v in (f[0], f[2])} | set(range(X0, X1 + 1, 768)))
    gy = sorted({Y0, Y1} | {v for f in FEATURES for v in (f[1], f[3])} | set(range(Y0, Y1 + 1, 768)))
    def taken(cx, cy): return any(f[0] < cx < f[2] and f[1] < cy < f[3] for f in FEATURES)
    # runs along x in each band, then stacked up while the run and its ground are the same
    open_runs = {}       # (x0, x1, ground) -> y1 of the strip being grown, and its y0
    n = 0
    prev = {}
    for j in range(len(gy) - 1):
        y0, y1 = gy[j], gy[j + 1]; cy = (y0 + y1) / 2
        runs = []
        i = 0
        while i < len(gx) - 1:
            cx = (gx[i] + gx[i + 1]) / 2
            if taken(cx, cy): i += 1; continue
            g = ground(cx, cy); k = i
            while k + 1 < len(gx) - 1 and not taken((gx[k + 1] + gx[k + 2]) / 2, cy) and ground((gx[k + 1] + gx[k + 2]) / 2, cy) == g:
                k += 1
            runs.append((gx[i], gx[k + 1], g)); i = k + 1
        cur = {}
        for r in runs:
            if r in prev: cur[r] = prev.pop(r)       # the strip grows north
            else: cur[r] = y0
        for (x0, x1, g), ys in prev.items():
            n += 1; emit(n, x0, ys, x1, y0, g)
        prev = cur
    for (x0, x1, g), ys in prev.items():
        n += 1; emit(n, x0, ys, x1, gy[-1], g)
    return n


def emit(n, x0, y0, x1, y1, g):
    S(f'SNOW{n}', rect(x0, y0, x1, y1), g[0], SKY, ftex='P3SNOW', ctex='F_SKY1', light=g[1], wall='P3PINES',
      riser='P3DRIFT', tag=OUT, color=DAY)


N_OPEN = tile_open()

# ---------------------------------------------------------------- inside the cabin (its own room, reached by the door)
IN = (-256, -3712, 256, -3328)
S('INSIDE', rect(*IN), 0, 128, ftex='P3WOODF', ctex='P3CEIL', light=176, wall='P3CABIN', color=INSIDE)
SPLITS += [(-32, -3712), (32, -3712)]
TR += [('INSIDE', (-32, -3712), (32, -3712), 'mid', 'P3DOOR')]

# ---------------------------------------------------------------- things
SPOT = 'VrkSpot'
def spot(kind, x, y, ang=0): return (SPOT, x, y, ang, {'arg0': kind})
# VrkP3Chapter SP_* (301 and up: nothing else on this map uses VrkSpot)
(SP_JAKE, SP_COURSE0, SP_COURSE1, SP_COURSE2, SP_COURSE3, SP_LANE0, SP_LANE1, SP_RING, SP_DOOR_OUT, SP_DOOR_IN,
 SP_BLOCK, SP_IN_JAKE, SP_IN_VRAN, SP_DEMON, SP_HIDE, SP_MORN_VRAN, SP_MORN_JAKE, SP_BEAR, SP_WOLV, SP_LEAVE,
 SP_DOME, SP_TOP, SP_START, SP_LOGPILE, SP_WOODS) = range(301, 326)

THINGS += [('PLAYER1', 0, -2600, 90)]
# 1. Jake outside his door, arms folded; a bear asleep beside him; the mood board nailed to the wall
THINGS += [('VrkPJJake', -110, -200, 270), ('VrkP3SleepBear', -330, -190, 0), ('VrkP3Board', 140, -113, 270),
           spot(SP_JAKE, -110, -200, 270), spot(SP_DOOR_OUT, 0, -160, 90), spot(SP_DOME, 140, -200, 270)]
# the ring: stones round it, a training dummy, his log pile, food at the edge
THINGS += [spot(SP_RING, RC[0], RC[1], 0)]
for k in range(12):
    a = math.radians(k * 30 + 15)
    THINGS.append(('VrkP3Stone', int(RC[0] + 300 * math.cos(a)), int(RC[1] + 300 * math.sin(a)), 0))
THINGS += [('VrkP3Dummy', 400, 300, 90), ('VrkP3LogPile', -400, 980, 0), spot(SP_LOGPILE, -360, 940, 0),
           ('VrkP3ThrowLog', -340, 930, 0), ('VrkP3Tea', -400, 300, 0), ('VrkP3Tea', 400, 990, 0),
           ('VrkP3HotChoc', -410, 640, 0), ('VrkP3HotChoc', 410, 760, 0), ('VrkP3Campfire', 560, 180, 0),
           ('VrkP3Coffee', 600, 230, 0), ('VrkP3Runestone', -640, -300, 0)]
# 2. the course: where he is put back after a fall, Jake's lane, food at each bank
THINGS += [spot(SP_START, 2432, 640, 180), spot(SP_COURSE0, 2420, 640, 180), spot(SP_COURSE1, 1816, 640, 180),
           spot(SP_COURSE2, 1440, 640, 180), spot(SP_COURSE3, 994, 640, 180), spot(SP_TOP, 736, 640, 180),
           spot(SP_LANE0, 2440, 896, 180), spot(SP_LANE1, 520, 896, 180),
           ('VrkP3Dill', 1816, 720, 0), ('VrkP3Tea', 1340, 730, 0), ('VrkP3Coffee', 990, 560, 0),
           ('VrkP3HotChoc', 2440, 560, 0), ('VrkP3CoursePole', 2500, 500, 0), ('VrkP3CoursePole', 2500, 780, 0)]
# 4. inside the cabin: the fire on the west wall, the chopping block and logs by it, the table with the beef
THINGS += [spot(SP_DOOR_IN, 0, -3664, 270), spot(SP_IN_JAKE, -150, -3480, 0), spot(SP_IN_VRAN, 0, -3610, 90),
           spot(SP_BLOCK, 150, -3420, 0), ('VrkP3Block', 150, -3420, 0), ('VrkP3LogPile', 216, -3370, 0),
           ('VrkP3Campfire', -220, -3520, 0), ('VrkP3Beef', 60, -3540, 0), ('VrkP3Coffee', 200, -3640, 0)]
# 6. the old pines: the big pine the demon hides behind, food to heal with
THINGS += [spot(SP_WOODS, -2000, 760, 180), spot(SP_DEMON, -2560, 760, 0), spot(SP_HIDE, -2900, 1040, 0),
           ('VrkP3BigPine', -2900, 1040, 0), ('VrkP3HotChoc', -2300, 420, 0), ('VrkP3HotChoc', -3000, 620, 0),
           ('VrkP3Tea', -2380, 1300, 0), ('VrkP3Tea', -2760, 300, 0), ('VrkP3Runestone', -2620, 1420, 0)]
# 7. morning, the bears and the wolverine
THINGS += [spot(SP_MORN_VRAN, -1800, 720, 0), spot(SP_MORN_JAKE, -120, 560, 180),
           spot(SP_BEAR, -360, 1900, 270), spot(SP_BEAR, 0, 1980, 270), spot(SP_BEAR, 360, 1900, 270),
           spot(SP_WOLV, 1000, 1500, 225), spot(SP_LEAVE, -900, 2400, 135)]
# things to find in the open: runestones, fires gone cold with something to drink, boulders
THINGS += [('VrkP3Runestone', 1480, -1100, 0), ('VrkP3Runestone', -1300, 2000, 0), ('VrkP3Runestone', 3300, 1500, 0),
           ('VrkP3Coffee', 110, -1500, 0), ('VrkP3Tea', 1520, -1040, 0), ('VrkP3HotChoc', -1340, 2060, 0),
           ('VrkP3Tea', 3260, 1440, 0), ('VrkP3Campfire', 2900, -600, 0), ('VrkP3HotChoc', 2950, -560, 0),
           ('VrkP3Dill', -1000, -900, 0), ('VrkP3Dill', 700, 2300, 0)]

# ---- the trees: sparse over the open ground, thicker in the old pines and along the edge of the real forest
RADIUS = {'VrkPJJake': 16, 'VrkP3Tree': 14, 'VrkP3Birch': 10, 'VrkP3BigPine': 20, 'VrkP3Block': 14,
          'VrkP3Dummy': 12, 'VrkP3LogPile': 18, 'VrkP3Campfire': 14, 'VrkP3Runestone': 12, 'VrkP3Boulder': 22,
          'PLAYER1': 16}
KEEP_CLEAR = [(-640, -640, 640, 1200),            # the cabin, the yard, the ring
              (-200, -2900, 200, -512),           # the way in
              (448, 400, 2640, 1010),             # the course and Jake's lane
              (1900, Y0, 2290, Y1),               # the stream
              (976, 80, 1264, 880),               # the gorge
              (-3100, 2140, -1760, 3110),         # the lake
              (-2700, 620, -2360, 900),           # where the demon first stands
              (-600, 1200, 600, 2100),            # the way the bears come in
              IN]
WOODS = (-3328, 128, -1920, 1536)


def place_trees():
    rng = random.Random(1201)
    placed = [(t[1], t[2], RADIUS.get(t[0], 0)) for t in THINGS]
    def clear(x, y, gap):
        if any(a - 24 < x < c + 24 and b - 24 < y < d + 24 for a, b, c, d in KEEP_CLEAR): return False
        if not (X0 + 40 < x < X1 - 40 and Y0 + 40 < y < Y1 - 40): return False
        return all((x - px) ** 2 + (y - py) ** 2 > (gap + pr) ** 2 for px, py, pr in placed)
    def add(cls, x, y):
        x += 3; y += 5                                # never on a sector line (they are all on even coordinates)
        THINGS.append((cls, x, y, 0)); placed.append((x, y, RADIUS[cls]))
    n = 0
    # the open tundra: single trees, a long way apart
    for _ in range(900):
        x, y = rng.randrange(X0 + 64, X1 - 64, 8), rng.randrange(Y0 + 64, Y1 - 64, 8)
        if clear(x, y, 330):
            add(rng.choice(['VrkP3Tree', 'VrkP3Tree', 'VrkP3Birch', 'VrkP3Birch', 'VrkP3Boulder']), x, y); n += 1
    # the old pines
    for _ in range(500):
        x, y = rng.randrange(WOODS[0] + 40, WOODS[2] - 40, 8), rng.randrange(WOODS[1] + 40, WOODS[3] - 40, 8)
        if clear(x, y, 120):
            add('VrkP3Tree' if rng.random() < 0.85 else 'VrkP3BigPine', x, y); n += 1
    # the edge of the real forest: a belt of pines in front of the far wall
    for _ in range(2600):
        side = rng.randrange(4); d = rng.randrange(60, 460, 4)
        if side == 0: x, y = rng.randrange(X0 + 60, X1 - 60, 8), Y0 + d
        elif side == 1: x, y = rng.randrange(X0 + 60, X1 - 60, 8), Y1 - d
        elif side == 2: x, y = X0 + d, rng.randrange(Y0 + 60, Y1 - 60, 8)
        else: x, y = X1 - d, rng.randrange(Y0 + 60, Y1 - 60, 8)
        if clear(x, y, 90 + d * 0.25):
            add('VrkP3Tree', x, y); n += 1
    return n


N_TREES = place_trees()
M.RADIUS.clear(); M.RADIUS.update(RADIUS)

# ---------------------------------------------------------------- reuse build_map's checks with Part 3's names
P3_TEXTURES = {'P3SNOW', 'P3TROD', 'P3DRIFT', 'P3ICE', 'P3PINES', 'P3REDCB', 'P3CABIN', 'P3BARK', 'P3STMPF',
               'P3ROCK', 'P3NET', 'P3ROOF', 'P3WOODF', 'P3DSKY', 'P3NSKY', 'P3DOOR', 'P3CEIL', 'P3LOGF'}
_all = M.A.all_texture_names
M.A.all_texture_names = lambda: _all() | P3_TEXTURES


def doomednums():
    """Every DoomEdNums block in every MAPINFO lump of the mod (mapinfo.txt, mapinfo.p3, mapinfo.pj ...)."""
    ed = {}
    for f in sorted(os.listdir(M.MOD)):
        if not f.lower().startswith('mapinfo.'): continue
        txt = open(os.path.join(M.MOD, f), encoding='utf-8').read()
        for m in re.finditer(r'DoomEdNums\s*\{(.*?)\}', txt, re.S | re.I):
            ed.update({cls: int(num) for num, cls in re.findall(r'(\d+)\s*=\s*"?(\w+)"?', m.group(1))})
    if not ed: raise M.MapError('no DoomEdNums')
    return ed


M.doomednums = doomednums


def zscript_tags():
    zs = M.zscript_text()
    errs = []
    m = re.search(r'const\s+P3_OUT_TAG\s*=\s*(\d+)\s*;', zs)
    if not m or int(m.group(1)) != OUT: errs.append(f'P3_OUT_TAG in ZScript is not {OUT}')
    for name, val in (('SP_JAKE', SP_JAKE), ('SP_WOODS', SP_WOODS)):
        m = re.search(r'const\s+' + name + r'\s*=\s*(\d+)\s*;', zs)
        if not m or int(m.group(1)) != val: errs.append(f'{name} in ZScript is not {val}')
    return errs


def write_wad(path, textmap, name='MAP03'):
    import struct
    lumps = [(name, b''), ('TEXTMAP', textmap.encode('ascii')), ('ENDMAP', b'')]
    data = b''; dirs = []; off = 12
    for n, body in lumps:
        dirs.append((off, len(body), n)); data += body; off += len(body)
    head = b'PWAD' + struct.pack('<ii', len(lumps), off)
    dirb = b''.join(struct.pack('<ii8s', o, s, n.encode('ascii')) for o, s, n in dirs)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f: f.write(head + data + dirb)


def duel_things():
    """MAP11, the Punany Trials: the same forest, later, at night. The owner cut the Server (1 December 2026), so the
    duel is fought here, in front of the cabin, where the mood board is. Jake stands in front of his board; there are
    rocks and logs on the ground for him to throw; no bear sleeps by the door (they come out of the trees, two at a
    time); Vran starts on the path a little way south."""
    drop = {'VrkPJJake', 'VrkP3SleepBear', 'PLAYER1', 'VrkP3CoursePole'}
    keep = [t for t in THINGS if t[0] not in drop]
    keep += [('PLAYER1', 0, -1400, 90), ('VrkPJJake', 140, -200, 270)]
    # what is on the forest floor: rocks all round the yard and the ring, two more logs
    for x, y in ((-300, -330), (330, -400), (-420, -160), (430, -180), (-120, -470), (200, -480), (-460, -440),
                 (470, -470), (-620, -60), (640, -40), (-560, 300), (560, 420), (-200, -700), (260, -760)):
        keep.append(('VrkP3Rock', x, y, 0))
    keep += [('VrkP3ThrowLog', -380, -300, 0), ('VrkP3ThrowLog', 400, -340, 0)]
    # food round the yard, and where the bears come out of the trees (east and west of the yard)
    keep += [('VrkP3HotChoc', -470, -250, 0), ('VrkP3HotChoc', 480, -260, 0), ('VrkP3Tea', -300, -500, 0),
             ('VrkP3Tea', 300, -500, 0), ('VrkP3Beef', 0, -620, 0), ('VrkP3Dill', -500, 60, 0), ('VrkP3Dill', 520, 60, 0),
             spot(SP_PENW, -1000, -520, 0), spot(SP_PENE, 1000, -520, 180)]
    return keep


SP_PENW, SP_PENE = 326, 327


def write_map(name):
    allpts, vid, lines, _ = M.build()
    vertices, linedefs, sidedefs, sectors, things = M.make_udmf(allpts, vid, lines)
    text = M.write_textmap(vertices, linedefs, sidedefs, sectors, things)
    errs, counts, used_tex = M.verify_textmap(text)
    e3, w3 = M.thing_checks(linedefs, vertices, sidedefs)
    if errs or e3:
        for e in (errs + e3)[:40]: print('ERROR:', e)
        raise M.MapError(f'{name}: {len(errs + e3)} errors')
    path = os.path.join(M.MOD, 'maps', name + '.wad')
    write_wad(path, text, name)
    print(f'{name}: {counts}  ->  {path} ({os.path.getsize(path):,} bytes)')


def main():
    from secret_room_layout import add_rooms
    original_sector_count, original_thing_count = len(M.SECTORS), len(THINGS)
    add_rooms(M, 'MAP03')
    try:
        allpts, vid, lines, _ = M.build()
        vertices, linedefs, sidedefs, sectors, things = M.make_udmf(allpts, vid, lines)
        text = M.write_textmap(vertices, linedefs, sidedefs, sectors, things)
        errs, counts, used_tex = M.verify_textmap(text)
        e2, w2 = M.cross_checks(used_tex)
        e3, w3 = M.thing_checks(linedefs, vertices, sidedefs)
        e4 = M.step_texture_checks(linedefs, sidedefs, sectors)
        # build_map only knows MAP01's door tags; nothing here is a door
        e2 = [e for e in e2 if 'sector tag' not in e and not e.startswith('script opens tag')]
        w2 = [w for w in w2 if not w.startswith('sector tag')]
        errs += e2 + e3 + e4 + zscript_tags()
        for w in w2 + w3: print('warning:', w)
        if errs:
            for e in errs[:40]: print('ERROR:', e)
            raise M.MapError(f'{len(errs)} errors: MAP03.wad not written')
    except M.MapError as e:
        print('MAP BUILD FAILED:', e); sys.exit(1)
    path = os.path.join(M.MOD, 'maps', 'MAP03.wad')
    write_wad(path, text)
    M.preview(vertices, linedefs, sidedefs, sectors, os.path.join(M.BUILD, 'MAP03_preview.png'))
    print(f'MAP03: {counts}  ->  {path} ({os.path.getsize(path):,} bytes); open-ground sectors {N_OPEN}, trees {N_TREES}')
    print('textures used:', ' '.join(sorted(used_tex)))
    del M.SECTORS[original_sector_count:]
    del THINGS[original_thing_count:]
    # the same ground again for the duel
    try:
        THINGS[:] = duel_things()
        write_map('MAP11')
    except M.MapError as e:
        print('MAP BUILD FAILED:', e); sys.exit(1)


if __name__ == '__main__':
    main()
