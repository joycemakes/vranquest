"""Generate Part 6's two maps in UDMF: MAP07 "Parliament Hill" and MAP08 "The Chamber" (mod/maps/MAP07.wad, MAP08.wad).
Run:  python -I tools/build_map_p6.py

Reuses tools/build_map.py (imported, not edited): its sector and door helpers, edge splitting, UDMF writer and every
validation (simple non-overlapping polygons, two-sided lines, texture existence, things inside sectors and clear of
walls, solid doors: every step and door face textured at closed and open heights, door jambs lower-unpegged).
build_map.py describes MAP01 when imported; its lists are emptied here and refilled, once per map.

MAP07 (y grows north): the Hill outside in the snow (south), the front desk (the Prime Minister's Office lobby), the
Prime Minister's office, the Adviser's room off it (the desk), the corridors: Corridor of portraits (west, north to
the first division door), the rotunda, the Hall of Honour (east, the press scrum), the long corridor north (lobbyists)
and the last division door (three stages) into the Commons foyer, which leads to the chamber (MAP08). The stairs
behind the office lead up to the roof of the Centre Block (opened after the bout).
MAP08: the Commons foyer and the chamber: government benches west, opposition east, the Table with the Mace, the
Speaker's chair at the north end.
Sector tags (zscript/p6_handler.zs TAG_*): 601 front door, 602 office door, 603 adviser door, 604 office west door,
605 division door 1, 606 division door 2, 607 the last division door, 608 the roof stairs door, 609 roof door,
610 the Hill (snow), 611 the foyer door of the chamber.
"""
import os, re, sys

T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, T)
import build_map as M          # noqa: E402  (builds MAP01's lists on import; cleared below)
import build_assets as A       # noqa: E402
import build_p6_assets as P6   # noqa: E402

_base_names = A.all_texture_names
A.all_texture_names = lambda: _base_names() | P6.texture_names() | {'P6SPIKES'}


def doomednums():
    out = {}
    for fn in sorted(os.listdir(M.MOD)):
        if not fn.lower().startswith('mapinfo'): continue
        for blk in re.findall(r'DoomEdNums\s*\{(.*?)\}', open(os.path.join(M.MOD, fn), encoding='utf-8').read(), re.S | re.I):
            out.update({cls: int(num) for num, cls in re.findall(r'(\d+)\s*=\s*"?(\w+)"?', blk)})
    return out


M.doomednums = doomednums
S, door, rect = M.S, M.door, M.rect

# Rikki's doors and the script-opened doors use lock 260 (lockdefs.p6: VrkNoKey, which nobody has)
LOCK = 260
NIGHT = 0xB8C8FF; WARM = 0xFFE6C8; GREEN = 0xE8FFE8; STONE = 0xFFF0DC
SPOT = 'VrkSpot'


def spot(kind, x, y, ang=0): return (SPOT, x, y, ang, {'arg0': kind})


def decor(kind, x, y, ang=0, solid=1): return ('VrkP6Decor', x, y, ang, {'arg0': kind, 'arg1': solid})


def clear():
    for lst in (M.SECTORS, M.TEXRULES, M.LINERULES, M.SPLITS, M.THINGS):
        lst.clear()
    M.AUTO_TAG = 661


# =====================================================================================================
#  MAP07  PARLIAMENT HILL  (dev13: the way in is a war)
# =====================================================================================================
def map07():
    clear()
    TEXRULES, SPLITS, THINGS = M.TEXRULES, M.SPLITS, M.THINGS
    SKY = dict(ctex='F_SKY1', color=NIGHT)
    # ---- the Hill, outside: snow, night, the Centre Block's face along the north side (arrival)
    S('HILL', M.rect(0, 0, 1024, 512), 0, 384, ftex='P6SNOWF', light=168, wall='P6STONE', tag=610, **SKY)
    SPLITS += [(128, 512), (320, 512), (704, 512), (896, 512)]
    TEXRULES += [('HILL', (128, 512), (320, 512), 'mid', 'P6WINDW'), ('HILL', (704, 512), (896, 512), 'mid', 'P6WINDW')]
    door('FRONTDOOR', (448, 512, 576, 528), 0, face='P6OAKD', tag=601, lock=LOCK)
    # ---- the front desk: the Prime Minister's Office lobby; the reception counter is an island (40 high)
    LB = dict(ftex='P6STONF', ctex='VCEIL', light=176, wall='P6STONE', color=STONE)
    S('LOBBY', M.rect(256, 528, 768, 704), 0, 192, **LB)
    S('LOBBY_W', M.rect(256, 704, 576, 736), 0, 192, **LB)
    S('COUNTER', M.rect(576, 704, 704, 736), 40, 192, ftex='VWOODF', ctex='VCEIL', light=176, wall='P6STONE',
      riser='P6DESKF', color=STONE)
    S('LOBBY_E', M.rect(704, 704, 768, 736), 0, 192, **LB)
    S('LOBBY_N', M.rect(256, 736, 768, 896), 0, 192, **LB)
    SPLITS += [(256, 608), (256, 672), (768, 608), (768, 672), (256, 768), (256, 832), (768, 768), (768, 832)]
    TEXRULES += [('LOBBY', (256, 608), (256, 672), 'mid', 'P6PORTR'), ('LOBBY', (768, 608), (768, 672), 'mid', 'P6PORTR'),
                 ('LOBBY_N', (256, 768), (256, 832), 'mid', 'P6PORTR'), ('LOBBY_N', (768, 768), (768, 832), 'mid', 'P6PORTR')]
    door('OFFICEDOOR', (480, 896, 544, 912), 0, face='P6OAKD', tag=602, lock=LOCK)
    # ---- the Prime Minister's office, the Adviser's room off it (the desk), the stairs to the roof
    S('OFFICE', M.rect(320, 912, 704, 1232), 0, 160, ftex='P6REDCF', ctex='VCEIL', light=184, wall='P6PMOFF', color=WARM)
    door('ADVDOOR', (704, 1040, 720, 1104), 0, face='P6OAKD', tag=603, lock=LOCK)
    S('ADVISER', M.rect(720, 976, 912, 1168), 0, 144, ftex='VWOODF', ctex='VCEIL', light=176, wall='P6PMOFF', color=WARM)
    SPLITS += [(912, 1040), (912, 1104)]
    TEXRULES += [('ADVISER', (912, 1040), (912, 1104), 'mid', 'P6WINDW')]
    door('WESTDOOR', (304, 1040, 320, 1104), 0, face='P6OAKD', tag=604, lock=LOCK)
    door('STAIRDOOR', (480, 1232, 544, 1248), 0, face='P6OAKD', tag=608, lock=LOCK)
    for k in range(8):
        S(f'STAIR{k}', M.rect(464, 1248 + 32 * k, 560, 1280 + 32 * k), 16 * (k + 1), 16 * (k + 1) + 144,
          ftex='P6STONF', ctex='VCEIL', light=136, wall='P6STONE', riser='P6STONE', header='P6STONE', color=STONE)
    door('ROOFDOOR', (480, 1504, 544, 1520), 128, face='P6OAKD', tag=609, lock=LOCK)
    S('ROOF', M.rect(320, 1520, 832, 1808), 128, 512, ftex='P6COPRF', light=160, wall='P6PARAP', **SKY)
    S('PARAPET', M.rect(320, 1808, 832, 1840), 168, 512, ftex='P6SNOWF', light=160, wall='P6PARAP', riser='P6PARAP', **SKY)
    # The bout can spill into two connected rooms. Existing story exits stay in place.
    OF = dict(ftex='P6REDCF', ctex='VCEIL', light=192, wall='P6PMOFF', color=WARM)
    S('OFFICE_ARCH', M.rect(592, 1232, 704, 1248), 0, 192, **OF)
    S('CONFERENCE', M.rect(576, 1248, 1200, 1504), 0, 192, **OF)
    S('SIDE_ARCH', M.rect(1200, 1312, 1216, 1440), 0, 192, **OF)
    S('SIDE_OFFICE', M.rect(1216, 1088, 1600, 1504), 0, 192, **OF)
    # Open window: the player stays inside while the carried PM passes through.
    S('FINAL_WINDOW', M.rect(1600, 1248, 1616, 1376), 0, 144,
      ftex='VWOODF', ctex='VCEIL', light=200, wall='P6STONE', riser='P6STONE', header='P6STONE', color=WARM)
    S('FINAL_COURTYARD', M.rect(1616, 1088, 2016, 1504), -256, 512,
      ftex='P6SNOWF', light=184, wall='P6STONE', riser='P6STONE', **SKY)
    M.LINERULES += [((1600,1248),(1600,1376), {'blockplayers': True})]
    SPLITS += [(800,1504),(928,1504),(1216,1152),(1216,1216)]
    TEXRULES += [('CONFERENCE',(800,1504),(928,1504),'mid','P6PORTR'),
                 ('SIDE_OFFICE',(1216,1152),(1216,1216),'mid','P6PORTR')]
    # ---- the side corridor: out of the office, out onto the lawn; the way back in is further north
    S('CORR1S', M.rect(176, 912, 304, 1136), 0, 176, ftex='P6GCARP', ctex='VCEIL', light=160, wall='P6STONE', color=STONE)
    SPLITS += [(176, 1080), (176, 1120)]
    door('LAWNDOOR1', (160, 976, 176, 1072), 0, face='P6OAKD', tag=612, lock=LOCK)
    # ---- THE LAWN: the riot line across the snow in front of the Centre Block; the Canada Day tent on the left
    S('LAWN', M.rect(-1440, 640, 160, 1840), 0, 448, ftex='P6SNOWF', light=176, wall='P6STONE', tag=616, **SKY)
    for x in range(-1376, 100, 256):
        SPLITS += [(x, 1840), (x + 96, 1840)]
        TEXRULES += [('LAWN', (x, 1840), (x + 96, 1840), 'mid', 'P6WINDW')]
    door('LAWNDOOR2', (160, 1712, 176, 1808), 0, face='P6OAKD', tag=613, lock=LOCK)
    # ---- the corridor of portraits, north to the rotunda
    S('CORR1N', M.rect(176, 1232, 304, 1856), 0, 176, ftex='P6GCARP', ctex='VCEIL', light=160, wall='P6STONE', color=STONE)
    for y in range(1312, 1700, 160):
        SPLITS += [(304, y), (304, y + 64)]
        TEXRULES += [('CORR1N', (304, y), (304, y + 64), 'mid', 'P6PORTR')]
    door('DIV1', (176, 1856, 304, 1872), 0, face='P6OAKD', tag=605, lock=LOCK)
    # ---- the rotunda (an octagon, high): arena one
    S('ROTUNDA', [(176, 1872), (304, 1872), (432, 2000), (432, 2256), (304, 2384), (176, 2384), (48, 2256), (48, 2000)],
      0, 320, ftex='P6STONF', ctex='VCEIL', light=176, wall='P6STONE', color=STONE)
    door('ROTDOOR', (432, 2064, 448, 2192), 0, face='P6OAKD', tag=614, lock=LOCK)
    # ---- the Hall of Honour, east: the press scrum; the first of Rikki's division doors at its end
    S('CORR2', M.rect(448, 2064, 1200, 2192), 0, 192, ftex='P6GCARP', ctex='VCEIL', light=168, wall='P6STONE', color=STONE)
    for x in range(560, 1150, 192):
        SPLITS += [(x, 2192), (x + 64, 2192), (x, 2064), (x + 64, 2064)]
        TEXRULES += [('CORR2', (x, 2192), (x + 64, 2192), 'mid', 'P6PORTR'), ('CORR2', (x, 2064), (x + 64, 2064), 'mid', 'P6WINDW')]
    door('DIV2', (1200, 2064, 1216, 2192), 0, face='P6DIVD', tag=606, lock=LOCK)
    # ---- the hall before the Library doors: arena two; Rikki's second door north into the foyer
    S('LIBHALL', M.rect(1216, 1888, 1728, 2752), 0, 256, ftex='P6STONF', ctex='VCEIL', light=168, wall='P6STONE', color=STONE)
    SPLITS += [(1728, 2240), (1728, 2400)]
    TEXRULES += [('LIBHALL', (1728, 2240), (1728, 2400), 'mid', 'P6OAKD')]
    for y in (2000, 2560):
        SPLITS += [(1216, y), (1216, y + 64)]
        TEXRULES += [('LIBHALL', (1216, y), (1216, y + 64), 'mid', 'P6PORTR')]
    door('DIV3', (1408, 2752, 1536, 2768), 0, face='P6DIVD', tag=607, lock=LOCK)
    # ---- the Commons foyer; Rikki's third door (the chamber's) north; the way into the chamber (MAP08)
    S('FOYER', M.rect(1280, 2768, 1664, 3024), 0, 224, ftex='P6STONF', ctex='VCEIL', light=176, wall='P6STONE', color=STONE)
    door('DIV4', (1408, 3024, 1536, 3040), 0, face='P6DIVD', tag=615, lock=LOCK)
    S('CHAMBERWAY', M.rect(1408, 3040, 1536, 3168), 0, 224, ftex='P6GCARP', ctex='VCEIL', light=176, wall='P6STONE', color=STONE)
    # Rikki's doors: no Use special at all (the keypad beside each is what E reaches)
    NOUSE = {'special': 0, 'playeruse': False, 'repeatspecial': False}
    M.LINERULES += [((1200, 2064), (1200, 2192), NOUSE), ((1216, 2064), (1216, 2192), NOUSE),
                    ((1408, 2752), (1536, 2752), NOUSE), ((1408, 2768), (1536, 2768), NOUSE),
                    ((1408, 3024), (1536, 3024), NOUSE), ((1408, 3040), (1536, 3040), NOUSE)]

    THINGS += [decor(3, 1456, 1448, 270, 1)]
    # ---------------------------------------------------------------- things
    THINGS += [('PLAYER1', 512, 96, 90), ('VrkP6Snow', 256, 256, 0), ('VrkP6Snow', 768, 256, 0), ('VrkP6Snow', 512, 400, 0),
               ('VrkBurrito', 200, 420, 0), ('VrkLamp', 400, 480, 0), ('VrkLamp', 624, 480, 0)]
    THINGS += [('VrkP6Receptionist', 640, 768, 270), decor(3, 288, 720, 0), ('VrkP6Rikki', 320, 720, 180),
               ('VrkP6Lexie', 330, 600, 0), ('VrkLamp', 288, 864, 0), ('VrkLamp', 736, 864, 0), ('VrkNigiri', 720, 580, 0)]
    THINGS += [('VrkP6PM', 512, 1140, 270), decor(0, 512, 1192, 270), decor(1, 368, 1196, 0, 0), decor(1, 656, 1196, 0, 0),
               spot(60, 736, 1360, 0), spot(61, 928, 1376, 180), ('VrkP6Bell', 660, 960, 135),
               ('VrkBurrito', 360, 950, 0), ('VrkBurrito', 664, 1100, 0), ('VrkSushiRoll', 360, 1100, 0)]
    THINGS += [('VrkP6AdviserDesk', 840, 1072, 180), spot(63, 780, 1072, 0), ('VrkBurritoHalf', 760, 1000, 0)]
    # the lawn: the player comes out at the east; the riot line is spawned behind the barriers by the handler (group 101)
    THINGS += [spot(70, 100, 1024, 180), ('VrkP6Snow', -300, 1000, 0), ('VrkP6Snow', -900, 1000, 0), ('VrkP6Snow', -600, 1600, 0),
               ('VrkP6Snow', -1200, 1500, 0)]
    for x in range(-1300, 60, 120):                                    # the barriers: a line with gaps
        if (x // 120) % 3 == 1: continue
        THINGS.append(('VrkP6Barrier', x, 1380, 270))
    for x in range(-1300, 0, 160):                                     # where the riot line comes from
        THINGS.append(spot(101, x, 1640, 270)); THINGS.append(spot(101, x + 80, 1760, 270))
    # the Canada Day tent and its stores on the left: the fireworks mortar (first use) and shells for it
    THINGS += [('VrkP6HillProp', -1300, 760, 0, {'arg0': 1, 'arg1': 0}), ('VrkP6HillProp', -1360, 860, 0, {'arg0': 2, 'arg1': 1}),
               ('VrkP6HillProp', -1200, 700, 0, {'arg0': 3, 'arg1': 1}), ('VrkMortar', -1260, 820, 0),
               ('VrkFireworks', -1230, 780, 0), ('VrkFireworks', -1290, 900, 0), ('VrkFireworks', -1180, 860, 0),
               ('VrkBurrito', -700, 760, 0), ('VrkBurrito', -200, 900, 0), ('VrkFocusShard', -500, 1100, 0),
               ('VrkShells', -900, 900, 0), ('VrkBullets', -400, 760, 0)]
    # the corridor of portraits and the rotunda (arena one, group 102)
    THINGS += [spot(71, 240, 1800, 90), ('VrkBurrito', 200, 1300, 0), ('VrkBurritoHalf', 280, 1500, 0), ('VrkShells', 240, 1600, 0)]
    for x, y in ((100, 2050), (100, 2200), (240, 2330), (380, 2200), (380, 2050), (240, 1960), (160, 2120), (320, 2120)):
        THINGS.append(spot(102, x, y, 270))
    THINGS += [('VrkBurrito', 100, 2130, 0), ('VrkSushiRoll', 380, 2130, 0), ('VrkFocusShard', 240, 2300, 0), decor(5, 240, 2128, 0)]
    # the Hall of Honour: the scrum waits at the east end; Rikki's first door (group 103: the waves come from the rotunda end)
    THINGS += [spot(72, 480, 2128, 0), ('VrkP6ScrumPack', 1040, 2128, 180), ('VrkBurrito', 500, 2090, 0),
               ('VrkBurritoGiant', 760, 2170, 0), ('VrkBullets', 640, 2100, 0),
               ('VrkP6Keypad', 1184, 2176, 0, {'arg0': 20, 'arg1': 12, 'arg2': 606})]
    for x in (480, 560, 640):
        THINGS += [spot(103, x, 2100, 0), spot(103, x, 2160, 0)]
    # the hall before the Library doors (arena two, group 104); Rikki's second door (group 105 for its waves)
    THINGS += [spot(73, 1280, 2128, 0)]
    for x, y in ((1300, 2000), (1640, 2000), (1640, 2300), (1640, 2650), (1300, 2650), (1470, 2400), (1300, 2350), (1500, 1950)):
        THINGS.append(spot(104, x, y, 180))
    for x, y in ((1300, 2000), (1640, 2000), (1640, 2300), (1300, 2300), (1470, 1950)):
        THINGS.append(spot(105, x, y, 90))
    THINGS += [('VrkBurrito', 1280, 2700, 0), ('VrkSushiRoll', 1680, 2700, 0), ('VrkFocusShard', 1470, 2200, 0),
               ('VrkShells', 1660, 1950, 0), ('VrkBullets', 1280, 1950, 0), ('VrkFireworks', 1470, 2600, 0),
               ('VrkP6Keypad', 1552, 2736, 90, {'arg0': 25, 'arg1': 14, 'arg2': 607})]
    # the foyer: Rikki's third door (group 106: the waves come up from the library hall and the foyer's corners)
    THINGS += [spot(74, 1470, 2800, 90), decor(5, 1300, 2990, 0), decor(5, 1640, 2990, 0), ('VrkBurritoHalf', 1320, 2800, 0),
               ('VrkFocusShard', 1620, 2800, 0), ('VrkP6Keypad', 1552, 3008, 90, {'arg0': 30, 'arg1': 16, 'arg2': 615})]
    for x, y in ((1300, 2600), (1640, 2600), (1470, 2500), (1320, 2990), (1620, 2990)):
        THINGS.append(spot(106, x, y, 90))
    # the roof: Lexie on air, the Archmage's place at the parapet
    THINGS += [spot(62, 576, 1560, 90), spot(64, 420, 1700, 0), ('VrkP6Snow', 576, 1700, 0), decor(6, 440, 1700, 0)]
    M.RADIUS.update({'VrkP6Receptionist': 16, 'VrkP6Rikki': 12, 'VrkP6Lexie': 12, 'VrkP6PM': 16, 'VrkP6AdviserDesk': 24,
                     'VrkP6Keypad': 8, 'VrkP6Bell': 12, 'VrkP6Barrier': 24})


# =====================================================================================================
#  MAP08  THE CHAMBER  (dev13: the Shadow Cabinet and the dark wizard)
# =====================================================================================================
def map08():
    clear()
    TEXRULES, SPLITS, THINGS = M.TEXRULES, M.SPLITS, M.THINGS
    S('FOYER', M.rect(384, 0, 640, 256), 0, 224, ftex='P6STONF', ctex='VCEIL', light=176, wall='P6STONE', color=STONE)
    door('CHDOOR', (448, 256, 576, 272), 0, face='P6OAKD', tag=611, lock=LOCK)
    CH = dict(ctex='VCEIL', light=184, wall='P6STONE', color=GREEN, tag=620)
    S('CH_SOUTH', M.rect(160, 272, 864, 400), 0, 384, ftex='P6GCARP', **CH)
    S('CH_FLOOR', M.rect(352, 400, 672, 720), 0, 384, ftex='P6GCARP', **CH)
    S('CH_FLW', M.rect(352, 720, 480, 880), 0, 384, ftex='P6GCARP', **CH)
    S('CH_FLE', M.rect(544, 720, 672, 880), 0, 384, ftex='P6GCARP', **CH)
    S('CH_FLN', M.rect(352, 880, 672, 1120), 0, 384, ftex='P6GCARP', **CH)
    S('CH_NORTH', M.rect(160, 1120, 864, 1296), 0, 384, ftex='P6GCARP', **CH)
    # the benches: two tiers each side (24 and 48 up), green leather fronts; the back benches are where thralls rise
    # A recessed spike trench breaks the inner bench tier. The central aisle and outer tier remain open.
    S('BENCH_W1S', M.rect(256, 400, 352, 720), 24, 384, ftex='P6GCARP', riser='P6BENCH', **CH)
    S('SPIKE_W', M.rect(256, 720, 352, 880), -128, 384, ftex='P6SPIKES', riser='P6STONE', **CH)
    S('BENCH_W1N', M.rect(256, 880, 352, 1120), 24, 384, ftex='P6GCARP', riser='P6BENCH', **CH)
    S('BENCH_W2', M.rect(160, 400, 256, 1120), 48, 384, ftex='P6GCARP', riser='P6BENCH', **CH)
    # A recessed spike trench breaks the inner bench tier. The central aisle and outer tier remain open.
    S('BENCH_E1S', M.rect(672, 400, 768, 720), 24, 384, ftex='P6GCARP', riser='P6BENCH', **CH)
    S('SPIKE_E', M.rect(672, 720, 768, 880), -128, 384, ftex='P6SPIKES', riser='P6STONE', **CH)
    S('BENCH_E1N', M.rect(672, 880, 768, 1120), 24, 384, ftex='P6GCARP', riser='P6BENCH', **CH)
    S('BENCH_E2', M.rect(768, 400, 864, 1120), 48, 384, ftex='P6GCARP', riser='P6BENCH', **CH)
    # the Table with the Mace (40 high), the Speaker's dais, the floor north of it
    S('TABLE', M.rect(480, 720, 544, 880), 40, 384, ftex='VWOODF', riser='P6DESKF', **CH)
    S('DAIS', M.rect(432, 1296, 592, 1376), 32, 384, ftex='VWOODF', riser='P6DESKF', **CH)
    S('CH_N2W', M.rect(160, 1296, 432, 1440), 0, 384, ftex='P6GCARP', **CH)
    S('CH_N2C', M.rect(432, 1376, 592, 1440), 0, 384, ftex='P6GCARP', **CH)
    S('CH_N2E', M.rect(592, 1296, 864, 1440), 0, 384, ftex='P6GCARP', **CH)
    # the public gallery across the north end (176 up) and the two stairs up to it along the side walls
    S('GALLERY', M.rect(64, 1440, 960, 1600), 176, 384, ftex='P6STONF', riser='P6STONE', **CH)
    for side, (x0, x1) in (('W', (64, 160)), ('E', (864, 960))):
        for k in range(8):
            S(f'ST{side}{k}', M.rect(x0, 640 + 100 * k, x1, 740 + 100 * k), 22 * (k + 1), 384, ftex='P6STONF',
              riser='P6STONE', **CH)
    SPLITS += [(160, 640), (160, 704), (864, 640), (864, 704)]
    TEXRULES += [('CH_SOUTH', (160, 272), (864, 272), 'mid', 'P6STONE')]

    THINGS += [('PLAYER1', 512, 64, 90), spot(65, 512, 480, 90), spot(66, 512, 1000, 180), spot(67, 512, 1520, 270),
               spot(68, 512, 1520, 270)]
    THINGS += [('VrkP6Wizard', 512, 1520, 270), ('VrkP6Speaker', 512, 1340, 270), decor(4, 512, 800, 0, 0)]
    # the benches that break (cover; health and Focus inside)
    for x in (392, 632):
        for y in (470, 620, 960, 1060):
            THINGS.append(('VrkP6Bench', x, y, 0))
    THINGS += [('VrkP6Bench', 300, 1200, 0), ('VrkP6Bench', 724, 1200, 0)]
    # where thralls rise: the back benches (201), the gallery (202), the front bench east for the front bench (203)
    for y in range(460, 1100, 120):
        THINGS += [spot(201, 208, y, 0), spot(201, 816, y, 180)]
    for x in range(140, 900, 120):
        THINGS.append(spot(202, x, 1560, 270))
    THINGS += [spot(203, 720, 960, 180), spot(204, 512, 1520, 270)]
    # food, Focus and shells for the fights
    THINGS += [('VrkBurrito', 400, 340, 0), ('VrkBurrito', 620, 340, 0), ('VrkBurritoHalf', 380, 1180, 0),
               ('VrkBurritoHalf', 640, 1180, 0), ('VrkSushiRoll', 200, 340, 0), ('VrkSushiRoll', 820, 340, 0),
               ('VrkFocusShard', 512, 600, 0), ('VrkFocusShard', 200, 1380, 0), ('VrkFocusShard', 820, 1380, 0),
               ('VrkShells', 300, 340, 0), ('VrkBullets', 720, 340, 0), ('VrkFireworks', 512, 340, 0),
               ('VrkBurrito', 110, 1520, 0), ('VrkBurrito', 910, 1520, 0)]
    M.RADIUS.update({'VrkP6Speaker': 16, 'VrkP6Bench': 30, 'VrkP6Wizard': 22})


def build_one(name, fill):
    fill()
    try:
        allpts, vid, lines, _ = M.build()
        vertices, linedefs, sidedefs, sectors, things = M.make_udmf(allpts, vid, lines)
        text = M.write_textmap(vertices, linedefs, sidedefs, sectors, things)
        errs, counts, used_tex = M.verify_textmap(text)
        e2, w2 = lock_checks(M.cross_checks(used_tex))
        e2 = [e for e in e2 if not e.startswith('script opens tag')]
        e3, w3 = M.thing_checks(linedefs, vertices, sidedefs)
        e4 = M.step_texture_checks(linedefs, sidedefs, sectors)
        errs += e2 + e3 + e4
        for w in w2 + w3:
            if 'never opened by script' in w: continue
            print('warning:', w)
        if errs:
            for e in errs: print('ERROR:', e)
            raise M.MapError(f'{len(errs)} errors: {name}.wad not written')
    except M.MapError as e:
        print(f'{name} BUILD FAILED:', e); sys.exit(1)
    out = os.path.join(M.MOD, 'maps', name + '.wad')
    write_wad(out, text, name)
    M.preview(vertices, linedefs, sidedefs, sectors, os.path.join(M.BUILD, name + '_preview.png'))
    print(f'{name}: {counts}  ->  {out} ({os.path.getsize(out):,} bytes)')
    print('textures used:', ' '.join(sorted(used_tex)))


def lock_checks(res):
    """build_map only knows mod/lockdefs.txt; lock 260 is in lockdefs.p6."""
    errs, warns = res
    have = set()
    for fn in os.listdir(M.MOD):
        if fn.lower().startswith('lockdefs'):
            have |= set(int(x) for x in re.findall(r'^\s*Lock\s+(\d+)', open(os.path.join(M.MOD, fn)).read(), re.M))
    errs = [e for e in errs if not (re.search(r'lock (\d+) not in lockdefs', e) and int(re.search(r'lock (\d+)', e).group(1)) in have)]
    return errs, warns


def write_wad(path, textmap, name):
    import struct
    lumps = [(name, b''), ('TEXTMAP', textmap.encode('ascii')), ('ENDMAP', b'')]
    data = b''; dirs = []; off = 12
    for n, body in lumps:
        dirs.append((off, len(body), n)); data += body; off += len(body)
    head = b'PWAD' + struct.pack('<ii', len(lumps), off)
    dirb = b''.join(struct.pack('<ii8s', o, s, n.encode('ascii')) for o, s, n in dirs)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f: f.write(head + data + dirb)


def main():
    build_one('MAP07', map07)
    build_one('MAP08', map08)


if __name__ == '__main__':
    main()
