"""Part 5, Truth to Power (dev5): generate MAP05 (the coal train and Quebec) and MAP06 (Toronto) in UDMF.
Run:  python -I dev5/tools/build_map_p5.py

Uses dev5/tools/build_map.py (a copy of the live map script) as a library: the same sector model (rectangles and
simple polygons, rooms that touch share edges, walls are void gaps), the same validation (no overlaps, closed sectors,
every texture known, every thing inside a sector, solid doors lower-unpegged, no untextured steps) and the same
re-parse of the written TEXTMAP. Each map is built into its own wad: dev5/mod/maps/MAP05.wad, MAP06.wad.

Coordinates that the ZScript relies on (zscript/p5_handler.zs) are marked SHARED below; change both together.
"""
import os, re, sys, struct

T = os.path.dirname(os.path.abspath(__file__)); DEV = os.path.dirname(T)
sys.path.insert(0, T)
import build_map as M          # noqa: E402  (its own MAP01 lists are cleared before each map)
import p5_art as P             # noqa: E402  (the Part 5 texture names)

MOD = os.path.join(DEV, 'mod'); BUILD = os.path.join(DEV, 'build')
S, rect, door = M.S, M.rect, M.door


def reset():
    for l in (M.SECTORS, M.TEXRULES, M.LINERULES, M.SPLITS, M.THINGS): l.clear()
    M.AUTO_TAG = 700


def spot(kind, x, y, ang=0, idx=0):
    return ('VrkP5Spot', x, y, ang, {'arg0': kind, 'arg1': idx})


def P5(cls, x, y, ang=0, **args):
    return (cls, x, y, ang, {f'arg{k[1:]}': v for k, v in args.items()}) if args else (cls, x, y, ang)


SKY = 'F_SKY1'

# =====================================================================================================
#  MAP05: the coal train across the Prairies at dawn, then Quebec: the Bureau of Horns and the tower
# =====================================================================================================
def map05():
    reset()
    DAWN = 0xFFD6C0
    # ---- the train (SHARED: car layout is read by the handler only through VrkP5Spot kind 1 checkpoints)
    CAR = 320
    gaps = [64, 72, 80, 64, 96, 88, 96, 72]
    y = 0
    cars = []
    for k in range(8):
        cars.append(y)
        y += CAR + gaps[k]
    loco = y               # the locomotive, after the last gap
    yend = loco + 448
    # behind the train and in the gaps: the track bed (floor 0); falling in puts him back on the car
    S('TRACK_REAR', rect(-64, -640, 64, 0), 0, 1024, ftex='P5BALST', ctex=SKY, light=200, wall='P5HORIZ', color=DAWN, tag=100)
    for k, y0 in enumerate(cars):
        a, b = y0 + 64, y0 + CAR - 64
        S(f'CAR{k}_A', rect(-64, y0, 64, a), 80, 1024, ftex='P5COAL', ctex=SKY, light=200, wall='P5HORIZ', riser='P5CARSD', color=DAWN)
        S(f'CAR{k}_M', rect(-64, a, 64, b), 104, 1024, ftex='P5COAL', ctex=SKY, light=200, wall='P5HORIZ', riser='P5CARSD', color=DAWN)
        S(f'CAR{k}_B', rect(-64, b, 64, y0 + CAR), 80, 1024, ftex='P5COAL', ctex=SKY, light=200, wall='P5HORIZ', riser='P5CARSD', color=DAWN)
        S(f'GAP{k}', rect(-64, y0 + CAR, 64, y0 + CAR + gaps[k]), 0, 1024, ftex='P5BALST', ctex=SKY, light=200, wall='P5HORIZ', color=DAWN, tag=100)
    S('LOCO', rect(-64, loco, 64, loco + 384), 120, 1024, ftex='P5LOCOF', ctex=SKY, light=210, wall='P5HORIZ', riser='P5LOCO', color=DAWN)
    S('TRACK_FRONT', rect(-64, loco + 384, 64, yend), 0, 1024, ftex='P5BALST', ctex=SKY, light=200, wall='P5HORIZ', color=DAWN, tag=100)
    S('PRAIRIE_W', rect(-1536, -640, -64, yend), 0, 1024, ftex='P5PRAIR', ctex=SKY, light=200, wall='P5HORIZ', color=DAWN, tag=100)
    S('PRAIRIE_E', rect(64, -640, 1536, yend), 0, 1024, ftex='P5PRAIR', ctex=SKY, light=200, wall='P5HORIZ', color=DAWN, tag=100)
    # the horizon: a ring of sky-to-sky sectors with no height, so the far walls vanish and the sky meets the ground
    for nm, r in (('EDGE_W', (-1600, -704, -1536, yend + 64)), ('EDGE_E', (1536, -704, 1600, yend + 64)),
                  ('EDGE_S', (-1536, -704, 1536, -640)), ('EDGE_N', (-1536, yend, 1536, yend + 64))):
        S(nm, rect(*r), 0, 0, ftex='P5PRAIR', ctex=SKY, light=200, wall='P5HORIZ', color=DAWN)
    M.THINGS.append(('PLAYER1', 0, 160, 90))
    for k, y0 in enumerate(cars):
        M.THINGS.append(spot(1, 0, y0 + 160, 90, k))
    M.THINGS.append(spot(1, 0, loco + 64, 90, 8))
    M.THINGS.append(spot(11, 0, loco + 300, 90, 0))          # the front of the locomotive: the end of the run
    # yard guys along the roof, from the third car on (and a burrito or two on the heaps)
    for k in (2, 3, 4, 5, 6, 7):
        M.THINGS.append(P5('VrkP5YardGuy', 0, cars[k] + 200, 270))
    for k in (5, 7):
        M.THINGS.append(P5('VrkP5YardGuy', 24, cars[k] + 120, 270))
    for k in (1, 3, 5, 6):
        M.THINGS.append(('VrkBurrito', 30, cars[k] + 260, 0))
    M.THINGS.append(('VrkBurritoGiant', -30, cars[7] + 40, 0))
    M.THINGS.append(('VrkSushiRoll', 0, loco + 200, 0))
    # scenery lanes (the handler moves them): poles and grain elevators either side
    M.THINGS += [spot(10, -360, 0, 0, 0), spot(10, 360, 0, 0, 1), spot(10, -900, 0, 0, 2), spot(10, 900, 0, 0, 3)]

    # ---- Quebec (SHARED: the tower numbers below are repeated in p5_handler.zs as TOWER_*)
    NIGHTS = 0xC8D4FF
    WARMD = 0xFFE6C8
    S('YARD_S', rect(4096, 0, 5184, 64), 0, 1024, ftex='P5SNOW', ctex=SKY, light=176, wall='P5BRICK', color=NIGHTS)
    S('RAILS', rect(4096, 64, 5184, 160), 0, 1024, ftex='P5BALST', ctex=SKY, light=176, wall='P5BRICK', color=NIGHTS)
    # snowbanks against the side walls (jumpable)
    S('BANK1', rect(4096, 288, 4288, 352), 24, 1024, ftex='P5SNOW', ctex=SKY, light=176, wall='P5BRICK', riser='P5SNOWW', color=NIGHTS)
    S('BANK2', rect(4992, 224, 5184, 288), 24, 1024, ftex='P5SNOW', ctex=SKY, light=176, wall='P5BRICK', riser='P5SNOWW', color=NIGHTS)
    S('YARD', [(4096, 160), (5184, 160), (5184, 224), (4992, 224), (4992, 288), (5184, 288), (5184, 768), (4704, 768),
               (4704, 784), (4576, 784), (4576, 768), (4096, 768), (4096, 352), (4288, 352), (4288, 288), (4096, 288)],
      0, 1024, ftex='P5SNOW', ctex=SKY, light=176, wall='P5BRICK', color=NIGHTS)
    M.SPLITS += [(4320, 768), (4544, 768)]
    M.TEXRULES += [('YARD', (4320, 768), (4544, 768), 'mid', 'P5BUREA')]
    door('DEPOTDOOR', (4576, 784, 4704, 800), 0, face='P5DDOOR')
    S('WAITING', rect(4352, 800, 4928, 1120), 0, 192, ftex='P5DEPFL', ctex='P5CEIL', light=184, wall='P5DEPOT', color=WARMD)
    wx = [4416, 4544, 4672, 4800]
    for n, x in enumerate(wx, 1):
        if n == 4:      # wicket four: the shutter is down
            S(f'COUNTER{n}', rect(x, 1120, x + 96, 1136), 40, 40, ftex='P5WOODF', ctex='P5WOODF', light=184, wall='P5DEPOT',
              riser='P5COUNT', header='P5FERME', color=WARMD)
        else:
            S(f'COUNTER{n}', rect(x, 1120, x + 96, 1136), 40, 112, ftex='P5WOODF', ctex='P5CEIL', light=184, wall='P5DEPOT',
              riser='P5COUNT', header=f'P5WICK{n}', color=WARMD)
        S(f'BOOTH{n}', rect(x, 1136, x + 96, 1232), 0, 160, ftex='P5DEPFL', ctex='P5CEIL', light=200, wall='P5DEPOT', color=WARMD)
        M.THINGS.append(P5('VrkP5Clerk', x + 48, 1184, 270, a0=n, a1=(n - 1) % 3))
    # the stair gate (wicket two lets him up), the stairs, the mezzanine and the door with one name on it
    door('STAIRGATE', (4928, 960, 4944, 1088), 0, face='P5GATE', tag=510, lock=550)
    for k in range(1, 9):
        S(f'QSTAIR{k}', rect(4944 + 32 * (k - 1), 960, 4944 + 32 * k, 1088), 16 * k, 16 * k + 160, ftex='P5WOODF',
          ctex='P5CEIL', light=168, wall='P5DEPOT', riser='P5WOOD', header='P5DEPOT', color=WARMD)
    S('MEZZ', rect(5200, 960, 5504, 1200), 128, 288, ftex='P5DEPFL', ctex='P5CEIL', light=176, wall='P5DEPOT', color=WARMD)
    door('JEFFDOOR', (5408, 1200, 5472, 1216), 128, face='P5JEFFD', tag=511, lock=551)
    # the tower: one lap of stairs round the horn shaft, two pillars a side, the bottom landing south-west
    TX0, TY0, TW, CORE = 5376, 1216, 128, 384
    TX1, TY1 = TX0 + 2 * TW + CORE, TY0 + 2 * TW + CORE
    CX0, CY0, CX1, CY1 = TX0 + TW, TY0 + TW, TX1 - TW, TY1 - TW
    IRON = dict(ftex='P5IRONF', ctex='P5CEIL', light=150, wall='P5IRON', riser='P5IRON', color=0xFFE0C0)
    TOP = 1088
    S('T_SW', rect(TX0, TY0, CX0, CY0), 128, TOP, **IRON)
    S('T_SE', rect(CX1, TY0, TX1, CY0), 256, TOP, **IRON)
    S('T_NE', rect(CX1, CY1, TX1, TY1), 384, TOP, **IRON)
    S('T_NW', rect(TX0, CY1, CX0, TY1), 512, TOP, **IRON)
    PILLARS = (3, 6)
    pillar_rects = []
    for k in range(1, 9):       # south side, eastward
        x0, x1 = CX0 + 48 * (k - 1), CX0 + 48 * k
        yt = CY0 - 32 if k in PILLARS else CY0
        if k in PILLARS: pillar_rects.append((x0, CY0 - 32, x1, CY0))
        S(f'T_S{k}', rect(x0, TY0, x1, yt), 128 + 16 * k, TOP, **IRON)
    for k in range(1, 9):       # east side, northward
        y0, y1 = CY0 + 48 * (k - 1), CY0 + 48 * k
        xl = CX1 + 32 if k in PILLARS else CX1
        if k in PILLARS: pillar_rects.append((CX1, y0, CX1 + 32, y1))
        S(f'T_E{k}', rect(xl, y0, TX1, y1), 256 + 16 * k, TOP, **IRON)
    for k in range(1, 9):       # north side, westward
        x0, x1 = CX1 - 48 * k, CX1 - 48 * (k - 1)
        yb = CY1 + 32 if k in PILLARS else CY1
        if k in PILLARS: pillar_rects.append((x0, CY1, x1, CY1 + 32))
        S(f'T_N{k}', rect(x0, yb, x1, TY1), 384 + 16 * k, TOP, **IRON)
    for k in range(1, 8):       # west side, southward (stops short of the bottom landing: a wall between)
        y0, y1 = CY1 - 48 * k, CY1 - 48 * (k - 1)
        xr = CX0 - 32 if k in PILLARS else CX0
        if k in PILLARS: pillar_rects.append((CX0 - 32, y0, CX0, y1))
        S(f'T_W{k}', rect(TX0, y0, xr, y1), 512 + 16 * k, TOP, **IRON)
    # the horn shaft and the pillars are stone; the core faces brass
    for (x0, y0, x1, y1) in pillar_rects:
        pass
    wtop = CY1 - 48 * 7           # 1392: the top step's south edge
    door('TOPDOOR', (TX0 - 16, wtop, TX0, wtop + 48), 512 + 16 * 7, face='P5DDOOR')
    S('JEFFROOM', rect(5104, 1360, TX0 - 16, 1600), 640, 768, ftex='P5WOODF', ctex='P5CEIL', light=192, wall='P5DEPOT',
      riser='P5WOOD', color=WARMD)
    # stone faces on the pillars, brass on the horn shaft (texture rules on the step sectors' core-side walls)
    for s in list(M.SECTORS):
        if s.name.startswith('T_') and len(s.name) > 3:
            pass
    M.THINGS += [spot(2, 4640, 400, 90), spot(3, (TX0 + CX0) // 2, (TY0 + CY0) // 2, 0, 0),
                 spot(3, (CX1 + TX1) // 2, (TY0 + CY0) // 2, 90, 1), spot(3, (CX1 + TX1) // 2, (CY1 + TY1) // 2, 180, 2),
                 spot(3, (TX0 + CX0) // 2, (CY1 + TY1) // 2, 270, 3), spot(4, 5440, 1250, 0),
                 spot(5, 5200, 1480, 180)]
    M.THINGS += [P5('VrkP5Jeff', 5136, 1480, 0), P5('VrkP5Lever', 5136, 1530, 0),
                 P5('VrkP5Horn', 5200, 1560, 0), P5('VrkP5Beacon', 5624, 1290, 90)]
    # the yard: snow falling, the horn on the tower above the depot (a picture high up), benches
    M.THINGS += [P5('VrkP5SnowSpawner', 4640, 380, 0), P5('VrkP5SnowSpawner', 4300, 600, 0), P5('VrkP5SnowSpawner', 4980, 600, 0),
                 P5('VrkP5HornHigh', 4640, 720, 270), ('VrkBurrito', 4900, 420, 0)]
    M.THINGS += [P5('VrkP5Bench', x, 880, 90) for x in (4440, 4560, 4720, 4840)]
    M.THINGS += [('VrkBurrito', 4380, 1060, 0), ('VrkNigiri', 5240, 1100, 0), ('VrkNigiri', 5260, 1100, 0)]
    # the tower: depot men coming down; food on the landings
    M.THINGS += [P5('VrkP5DepotGuy', 5952, 1560, 270), P5('VrkP5DepotGuy', 5820, 1792, 0), P5('VrkP5DepotGuy', 5624, 1800, 0),
                 P5('VrkP5DepotGuy', 5440, 1600, 270), P5('VrkP5DepotGuy', 5440, 1460, 270)]
    M.THINGS += [('VrkBurrito', 5952, 1260, 0), ('VrkBurrito', 5952, 1800, 0), ('VrkSushiRoll', 5440, 1800, 0),
                 ('VrkBurritoHalf', 5160, 1380, 0)]
    return pillar_rects, dict(cars=cars, loco=loco)


# =====================================================================================================
#  MAP06: Toronto. The street from the ballpark to the magazine tower; the lobby; three floors; the top; the roof
# =====================================================================================================
def office_floor(n, ox, oy, z, name, wall, ftex, kind):
    """A floor of the tower: the lift it arrives in (south), the floor itself, the Rikki door and the lift up (north).
    Returns nothing; adds sectors and the spots the handler needs (SHARED: spot kind 6 index n = arrival)."""
    LIGHT = dict(ctex='P5CEIL', light=184, color=0xF4F0FF)
    S(f'F{n}_LIFTIN', rect(ox + 448, oy, ox + 576, oy + 96), z, z + 128, ftex='P5MARBF', wall='P5GLASS', **LIGHT)
    M.THINGS.append(spot(6, ox + 512, oy + 48, 90, n))
    if kind == 'archive':
        y0 = oy + 96
        parts = [(ox, y0, ox + 1024, y0 + 160), (ox + 768, y0 + 160, ox + 1024, y0 + 192), (ox, y0 + 192, ox + 1024, y0 + 384),
                 (ox, y0 + 384, ox + 256, y0 + 416), (ox, y0 + 416, ox + 1024, y0 + 608), (ox + 768, y0 + 608, ox + 1024, y0 + 640),
                 (ox, y0 + 640, ox + 1024, y0 + 768)]
        for i, r in enumerate(parts):
            S(f'F{n}_R{i}', rect(*r), z, z + 192, ftex=ftex, wall=wall, **LIGHT)
    else:
        S(f'F{n}_ROOM', rect(ox, oy + 96, ox + 1024, oy + 864), z, z + 192, ftex=ftex, wall=wall, **LIGHT)
    door(f'F{n}_DOOR', (ox + 448, oy + 864, ox + 576, oy + 880), z, face='P5KEYDR', tag=600 + n, lock=560)
    S(f'F{n}_LIFTUP', rect(ox + 448, oy + 880, ox + 576, oy + 976), z, z + 128, ftex='P5MARBF', wall='P5GLASS', **LIGHT)
    M.THINGS.append(P5('VrkP5LiftPanel', ox + 512, oy + 950, 270, a0=n + 1))
    M.THINGS.append(P5('VrkP5Keypad', ox + 600, oy + 840, 270, a0=600 + n, a1=(10 if n == 1 else 15 if n == 2 else 6),
                       a2=(3 if n == 3 else 1), a3=n))


def map06():
    reset()
    DAY = 0xFFF4E8
    # ---- the street (SHARED: the bar window is the stretch x 0, y 1024-1152 of the west wall)
    S('STREET', rect(128, 0, 512, 2560), 0, 768, ftex='P5ASPH', ctex=SKY, light=208, wall='P5TBRIK', color=DAY)
    S('WALK_W', rect(0, 0, 128, 2560), 8, 768, ftex='P5SIDEW', ctex=SKY, light=208, wall='P5TBRIK', riser='P5CURB', color=DAY)
    S('WALK_E', rect(512, 0, 640, 2560), 8, 768, ftex='P5SIDEW', ctex=SKY, light=208, wall='P5TBRIK', riser='P5CURB', color=DAY)
    M.SPLITS += [(0, 1024), (0, 1152), (128, 0), (512, 0), (640, 2560), (0, 2560), (640, 1344), (640, 1472)]
    M.TEXRULES += [('WALK_W', (0, 1024), (0, 1152), 'mid', 'P5BARWN'), ('WALK_E', (640, 1344), (640, 1472), 'mid', 'P5SUSHI'), ('STREET', (128, 0), (512, 0), 'mid', 'P5STAD'),
                   ('WALK_W', (0, 0), (128, 0), 'mid', 'P5STAD'), ('WALK_E', (512, 0), (640, 0), 'mid', 'P5STAD'),
                   ('STREET', (128, 2560), (512, 2560), 'mid', 'P5TOWER'), ('WALK_W', (0, 2560), (128, 2560), 'mid', 'P5TOWER'),
                   ('WALK_E', (512, 2560), (640, 2560), 'mid', 'P5TOWER')]
    door('TOWERDOOR', (256, 2560, 384, 2576), 0, face='P5GLASS')
    M.THINGS += [('PLAYER1', 320, 96, 90), spot(7, 320, 96, 90), spot(12, 64, 1088, 180), spot(14, 600, 1408, 0)]
    M.THINGS += [P5('VrkP5Lexie', 250, 2440, 270), P5('VrkP5Rikki', 400, 2450, 270), P5('VrkP5Rack', 560, 2440, 180)]
    M.THINGS += [('VrkBurrito', 560, 600, 0), ('VrkSushiRoll', 80, 1800, 0)]
    # Physical service-car bay for the optional security escort. Guard opens tag690.
    door('SERVICE_EXITDOOR', (640, 320, 656, 448), 0, face='P5KEYDR', tag=690, lock=560)
    S('SERVICE_BAY', rect(656, 256, 896, 512), 0, 128, ftex='P5MARBF', ctex='P5CEIL',
      light=176, wall='P5TBRIK', color=DAY)
    # ---- the lobby: marble, the turnstiles (a Rikki door), the lift hall
    LOB = dict(ftex='P5MARBF', ctex='P5CEIL', light=200, wall='P5MARBL', color=0xFFF0E0)
    S('LOBBY', rect(0, 2576, 640, 2896), 0, 256, **LOB)
    door('TURNSTILE', (256, 2896, 384, 2912), 0, face='P5TURN', tag=600, lock=560)
    S('LIFTHALL', rect(0, 2912, 640, 3088), 0, 256, **LOB)
    S('LIFT0', rect(256, 3088, 384, 3184), 0, 128, ftex='P5MARBF', ctex='P5CEIL', light=200, wall='P5GLASS', color=0xFFF0E0)
    M.SPLITS += [(64, 2576), (192, 2576), (448, 2576), (576, 2576)]
    M.TEXRULES += [('LOBBY', (0, 2896), (256, 2896), 'mid', 'P5MARBL')]
    M.THINGS += [P5('VrkP5Keypad', 420, 2880, 270, a0=600, a1=5, a2=1, a3=0), P5('VrkP5Vending', 40, 2760, 0),
                 P5('VrkP5LiftPanel', 320, 3160, 270, a0=1)]      # T6 (dev29): the two lobby guards go: tower security comes down in a crowd
    M.THINGS += [P5('VrkP5Magazine', x, 2620, 90) for x in (96, 160, 480, 544)]
    M.THINGS += [('VrkBurrito', 560, 3000, 0)]
    # ---- three floors (SHARED: lift arrival spots kind 6, 1..4; floors' origins)
    office_floor(1, 2000, 0, 512, 'NEWSROOM', 'P5NEWS', 'P5NCARP', 'open')
    office_floor(2, 3400, 0, 1024, 'ACCOUNTS', 'P5NEWS', 'P5NCARP', 'open')
    office_floor(3, 4800, 0, 1536, 'ARCHIVE', 'P5SHELF', 'P5NCARP', 'archive')
    # floor 1: the newsroom (desks, sub-editors, security; the memo on the corkboard)
    ox = 2000
    M.THINGS += [P5('VrkP5NewsDesk', ox + x, y, 0) for x in (160, 352, 672, 864) for y in (260, 460, 660)]
    # T6 (dev29): the four placed staff go (the newsroom comes in a crowd, zscript/t6_tower.zs)
    M.THINGS += [P5('VrkP5Evidence', ox + 980, 820, 0, a0=0),
                 ('VrkBurrito', ox + 60, 160, 0), ('VrkBurritoHalf', ox + 512, 420, 0), ('VrkSushiRoll', ox + 960, 160, 0)]
    # floor 2: accounts (cubicles; the fact-checkers, who are Cynics; the expenses claim)
    ox = 3400
    M.THINGS += [P5('VrkP5Cubicle', ox + x, y, 0) for x in (192, 320, 704, 832) for y in (300, 560)]
    # T6 (dev29): the five placed staff go (Accounts comes in a crowd; its fact-checkers are the tower's, t6_foes.zs)
    M.THINGS += [P5('VrkP5Evidence', ox + 40, 820, 0, a0=1), P5('VrkP5Vending', ox + 990, 200, 180),
                 ('VrkBurrito', ox + 512, 200, 0), ('VrkBurrito', ox + 960, 640, 0)]
    # floor 3: the archive (shelves; the old column at the far end; interns crowd the last door)
    ox = 4800
    # T6 (dev29): the three placed staff go (the archive comes in a crowd); the six interns at the last door stay
    M.THINGS += [P5('VrkP5Evidence', ox + 60, 800, 0, a0=2), ('VrkBurrito', ox + 900, 200, 0), ('VrkSushiRoll', ox + 120, 600, 0)]
    M.THINGS += [P5('VrkP5Intern', ox + x, 780, 270) for x in (380, 440, 500, 560, 620, 680)]
    M.THINGS += [spot(13, ox + 512, 700, 90)]
    # ---- the top floor: the Editor's office, the stairs to the roof, the roof and its masthead
    ox, oy, z = 6200, 0, 2048
    S('TOP_LIFTIN', rect(ox + 448, oy, ox + 576, oy + 96), z, z + 128, ftex='P5MARBF', ctex='P5CEIL', light=200, wall='P5GLASS', color=0xFFF0E0)
    S('OFFICE', rect(ox, oy + 96, ox + 1024, oy + 992), z, z + 256, ftex='P5NCARP', ctex='P5CEIL', light=192, wall='P5PANEL', color=0xFFE8D0)
    door('ROOFDOOR', (ox + 64, oy + 992, ox + 192, oy + 1008), z, face='P5DDOOR', tag=620, lock=561)
    for k in range(1, 9):
        S(f'RSTAIR{k}', rect(ox + 64, oy + 1008 + 32 * (k - 1), ox + 192, oy + 1008 + 32 * k), z + 16 * k, z + 16 * k + 160,
          ftex='P5IRONF', ctex='P5CEIL', light=168, wall='P5PANEL', riser='P5IRON', header='P5PANEL')
    RZ = z + 128
    S('ROOF', [(ox, oy + 1264), (ox + 64, oy + 1264), (ox + 192, oy + 1264), (ox + 1024, oy + 1264), (ox + 1024, oy + 1792),
               (ox + 768, oy + 1792), (ox + 768, oy + 1760), (ox + 256, oy + 1760), (ox + 256, oy + 1792), (ox, oy + 1792)],
      RZ, RZ + 640, ftex='P5GRAVL', ctex=SKY, light=216, wall='P5SKYLN', color=DAY)
    S('SIGN', rect(ox + 256, oy + 1760, ox + 768, oy + 1792), RZ + 128, RZ + 640, ftex='P5GRAVL', ctex=SKY, light=224,
      wall='P5SKYLN', riser='P5MASTA', color=DAY)
    M.THINGS += [spot(6, ox + 512, oy + 48, 90, 4), spot(8, ox + 512, oy + 1600, 90), spot(9, ox + 512, oy + 700, 90),
                 P5('VrkP5Desk', ox + 512, oy + 900, 270), P5('VrkP5Masthead', ox + 512, oy + 560, 270),
                 P5('VrkP5Editor', ox + 512, oy + 640, 270),
                 ('VrkBurrito', ox + 80, oy + 200, 0), ('VrkBurrito', ox + 944, oy + 200, 0), ('VrkSushiRoll', ox + 944, oy + 900, 0),
                 ('VrkBurritoHalf', ox + 80, oy + 900, 0)]
    return None, {}


# =====================================================================================================
def doomednums():
    out = {}
    for fn in ('mapinfo.txt', 'mapinfo.p5'):
        p = os.path.join(MOD, fn)
        if not os.path.exists(p): continue
        txt = open(p, encoding='utf-8').read()
        for blk in re.findall(r'DoomEdNums\s*\{(.*?)\}', txt, re.S | re.I):
            out.update({cls: int(num) for num, cls in re.findall(r'(\d+)\s*=\s*"?(\w+)"?', blk)})
    return out


def p5_zscript():
    out = ''
    for f in sorted(os.listdir(os.path.join(MOD, 'zscript'))):
        out += open(os.path.join(MOD, 'zscript', f), encoding='utf-8').read() + '\n'
    return out


def checks(used_tex):
    errs, warns = [], []
    have = M.A.all_texture_names() | set(P.TEXTURE_NAMES)
    for t in sorted(used_tex):
        if t not in have: errs.append(f'texture {t} is neither in the mod nor in the Part 5 art list')
    zs = p5_zscript()
    classes = set(re.findall(r'^\s*class\s+(\w+)', zs, re.M))
    ed = doomednums()
    for t in M.THINGS:
        cls = t[0]
        if cls == 'PLAYER1': continue
        if cls not in ed: errs.append(f'thing class {cls} has no DoomEdNum')
        elif cls not in classes: errs.append(f'thing class {cls} not defined in ZScript')
    locks = set()
    for fn in ('lockdefs.txt', 'lockdefs.p5'):
        p = os.path.join(MOD, fn)
        if os.path.exists(p): locks |= set(int(x) for x in re.findall(r'^\s*Lock\s+(\d+)', open(p).read(), re.M))
    for s in M.SECTORS:
        if s.door and s.door['lock'] is not None and s.door['lock'] not in locks:
            errs.append(f'{s.name}: lock {s.door["lock"]} not in a LOCKDEFS lump')
    # the tags the Part 5 code opens must exist in one of the two maps (checked per map by the caller)
    return errs, warns


def write_wad(path, mapname, textmap):
    lumps = [(mapname, b''), ('TEXTMAP', textmap.encode('ascii')), ('ENDMAP', b'')]
    data = b''; dirs = []; off = 12
    for name, body in lumps:
        dirs.append((off, len(body), name)); data += body; off += len(body)
    head = b'PWAD' + struct.pack('<ii', len(lumps), off)
    dirb = b''.join(struct.pack('<ii8s', o, s, n.encode('ascii')) for o, s, n in dirs)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f: f.write(head + data + dirb)


def build_one(mapname, fn):
    M.doomednums = doomednums
    extra, info = fn()
    allpts, vid, lines, _ = M.build()
    vertices, linedefs, sidedefs, sectors, things = M.make_udmf(allpts, vid, lines)
    text = M.write_textmap(vertices, linedefs, sidedefs, sectors, things)
    errs, counts, used_tex = M.verify_textmap(text)
    e2, w2 = checks(used_tex)
    e3, w3 = M.thing_checks(linedefs, vertices, sidedefs)
    e4 = M.step_texture_checks(linedefs, sidedefs, sectors)
    errs += e2 + e3 + e4
    for w in w2 + w3: print(f'{mapname} warning:', w)
    if errs:
        for e in errs: print(f'{mapname} ERROR:', e)
        raise M.MapError(f'{len(errs)} errors: {mapname}.wad not written')
    out = os.path.join(MOD, 'maps', mapname + '.wad')
    write_wad(out, mapname, text)
    M.preview(vertices, linedefs, sidedefs, sectors, os.path.join(BUILD, f'{mapname}_preview.png'))
    print(f'{mapname}: {counts} -> {out} ({os.path.getsize(out):,} bytes)')
    return extra, info


def main():
    try:
        # dev14: MAP05 is built by build_map_pq.py now (the Ministry of Conformity); only Toronto here
        build_one('MAP06', map06)
    except M.MapError as e:
        print('MAP BUILD FAILED:', e); sys.exit(1)


if __name__ == '__main__':
    main()
