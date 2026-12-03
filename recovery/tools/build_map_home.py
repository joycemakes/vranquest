"""Generate MAP02 "The Blue Light" (home on the Peninsula) in UDMF and write mod/maps/MAP02.wad.
Run:  python -I tools/build_map_home.py

Reuses tools/build_map.py (imported, not edited): its sector/door helpers, edge splitting, UDMF writer and every
validation (simple non-overlapping polygons, two-sided lines, texture existence, things inside sectors and clear of
walls, solid doors: every step and door face textured at closed and open heights, door jambs lower-unpegged).
build_map.py describes MAP01 when imported; its lists are emptied here and refilled with the house.

The place (DESIGN.md, Part 2 "The place"): a brand-new house on the Peninsula, evening. His room (couch, computer,
foil and sushi trays; the Smelly Door is his own), the hall, the big kitchen and living room in one, the Grandmother
in her chair by the window, the front path, the cedar fence, and next door the Uncle's drive with the dump truck and
the Honda Civic. Behind the house: a patio, the low garden wall (36 high: only a jump gets over it), the garden, and
the spot by the fence where the note goes over. y grows north; the street is at the south.
Sector tags (zscript/vrk_home.zs): 101 his room, 102 the rest of the house, 103 outdoors, 104 the living room.
"""
import os, re, sys

T = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, T)
import build_map as M          # noqa: E402  (builds MAP01's lists on import; cleared below)
import build_assets as A       # noqa: E402
import build_p2_assets as P2   # noqa: E402

for lst in (M.SECTORS, M.TEXRULES, M.LINERULES, M.SPLITS, M.THINGS):
    lst.clear()
M.AUTO_TAG = 61

# Part 2 textures count as part of the mod for the texture check
_base_names = A.all_texture_names
import build_p4_assets as P4   # noqa: E402  (dev21: the shared house uses a few of the Gathering's textures)
A.all_texture_names = lambda: _base_names() | P2.texture_names() | P4.texture_names()


# every DoomEdNums block, in mapinfo.txt and mapinfo.p2
def doomednums():
    out = {}
    for fn in ('mapinfo.txt', 'mapinfo.p2', 'mapinfo.p4', 'mapinfo.d21'):
        p = os.path.join(M.MOD, fn)
        if not os.path.exists(p): continue
        for blk in re.findall(r'DoomEdNums\s*\{(.*?)\}', open(p, encoding='utf-8').read(), re.S | re.I):
            out.update({cls: int(num) for num, cls in re.findall(r'(\d+)\s*=\s*"?(\w+)"?', blk)})
    return out


M.doomednums = doomednums
S, door, rect = M.S, M.door, M.rect
TEXRULES, SPLITS, THINGS, LINERULES = M.TEXRULES, M.SPLITS, M.THINGS, M.LINERULES

EVENING = 0xE8E0FF; WARM = 0xFFE8D0
TAG_VRANROOM, TAG_INDOOR, TAG_OUTDOOR, TAG_LIVING = 101, 102, 103, 104
SKY = dict(ctex='F_SKY1', color=EVENING, tag=TAG_OUTDOOR)
IN = dict(ctex='VHCEIL', color=WARM)
CEIL_OUT, CEIL_IN = 320, 120

# ---------------------------------------------------------------- dev21: ONE HOUSE (tools/house_layout.py)
# The house is the Gathering's house, room for room (Chris, playtest five F5 / six 5): his room and the Son's room are
# upstairs. The plots: the street to the south, the front yard round the west wing, the cedar fence on the west side
# and the Uncle's drive beyond it (the Civic's blue light at his window), the patio, the low garden wall and the garden
# behind; the note goes over the fence anywhere along the garden.
import house_layout as HL                      # noqa: E402
S('STREET', rect(-768, 0, 2016, 256), 0, CEIL_OUT, ftex='VSTREET', light=168, wall='VFENCE', **SKY)
S('FRONTYARD', [(16, 256), (2016, 256), (2016, 624), (416, 624), (416, 384), (16, 384)], 0, CEIL_OUT, ftex='VGRASS',
  light=168, wall='VSIDING', **SKY)
TEXRULES += [('FRONTYARD', (2016, 256), (2016, 624), 'mid', 'VFENCE')]
# the cedar fence between the plots: a 16-unit strip 72 high (too high to jump, low enough to see over)
S('FENCE', rect(0, 256, 16, 1576), 72, CEIL_OUT, ftex='VWOODF', light=168, wall='VFENCE', riser='VFENCE', **SKY)
S('DRIVE', rect(-768, 256, 0, 1576), 0, CEIL_OUT, ftex='VDRIVE', light=168, wall='VSIDING', **SKY)
SPLITS += [(-768, 560), (-768, 688)]
TEXRULES += [('DRIVE', (-768, 560), (-768, 688), 'mid', 'VWNDOWB'),                 # the Uncle's own window
             ('DRIVE', (-768, 1576), (0, 1576), 'mid', 'VFENCE')]
# behind the house: the patio, the low garden wall (36: only a jump gets over it), the garden along the fence
S('PATIO', rect(416, 1312, 1616, 1416), 0, CEIL_OUT, ftex='VCONC', light=160, wall='VSIDING', **SKY)
S('LOWWALL', rect(16, 1416, 1616, 1432), 36, CEIL_OUT, ftex='VCONC', light=160, wall='VFENCE', riser='VPLANT', **SKY)
S('GARDEN', rect(16, 1432, 1616, 1576), 0, CEIL_OUT, ftex='VGRASS', light=160, wall='VFENCE', **SKY)
HL.house(M, {'tags': {'indoor': TAG_INDOOR, 'living': TAG_LIVING, 'vranroom': TAG_VRANROOM}, 'garage_door': False})

# ---------------------------------------------------------------- things
def spot(kind, x, y, ang=0): return ('VrkSpot', x, y, ang, {'arg0': kind})


THINGS += [('PLAYER1', 944, 140, 90), ('VrkTravelPost', 1180, 210, 270), ('VrkAudrey', 944, 560, 270)]
# the household: the Landlord in the living room, the Cook in the kitchen, the Son in his room upstairs, the
# Grandmother in her chair at the living-room window, the Uncle next door by the Civic
THINGS += [('VrkLandlord', 760, 880, 180), ('VrkCook', 1300, 1000, 180), ('VrkSon', 200, 500, 0),
           ('VrkGran', 640, 690, 270), ('VrkUncle', -260, 1000, 0)]
THINGS += HL.things('p2')
# the dinner tray outside his door (on the landing)
THINGS += [('VrkDinnerTray', 104, 970, 0)]
THINGS += [('VrkTea', 1120, 940, 0), ('VrkHashBrown', 1330, 1180, 0), ('VrkCupPickup', 1150, 1200, 0)]
# out front: the bins with cups on them; next door: the Civic (its blue light at his window) and the truck
THINGS += [('VrkHomeBins', 1960, 590, 0), ('VrkCupPickup', 1920, 560, 0), ('VrkCupPickup', 1930, 600, 0),
           ('VrkCupPickup', 1890, 580, 0), ('VrkCupPickup', -60, 300, 0),
           ('VrkCivic', -250, 1190, 0), ('VrkDumpTruck', -560, 700, 90)]
# behind the house: where the note goes over the fence (it follows him along the whole garden fence)
THINGS += [('VrkFenceDrop', 34, 1500, 0)]
# spots (zscript/vrk_home.zs SP_*): the Cousins in the drive, the lawn, the morning, caught, the hall, the Son at night
THINGS += [spot(21, x, y, 0) for x, y in ((-680, 330), (-560, 360), (-440, 330), (-320, 350), (-650, 470),
                                          (-430, 470), (-300, 520), (-120, 330), (-110, 480))]
THINGS += [spot(22, -420, 300), spot(23, -150, 300, 90), spot(26, 200, 1120, 270), spot(27, 944, 900, 270),
           spot(28, 96, 760, 270), spot(30, -80, 640)]

M.RADIUS.update({'VrkTravelPost': 8, 'VrkLandlord': 16, 'VrkCook': 16, 'VrkSon': 16, 'VrkUncle': 16, 'VrkGran': 20,
                 'VrkP4Cover': 22, 'VrkCouch': 28, 'VrkComputer': 18, 'VrkBed': 64, 'VrkLaundry': 16, 'VrkFridge': 16, 'VrkStove': 16,
                 'VrkKitchenTable': 26, 'VrkHomeBins': 14, 'VrkCivic': 40, 'VrkDumpTruck': 60,
                 'VrkD21SonBed': 40, 'VrkD21Furn': 10, 'VrkD21Postcard': 2})


def write_wad(path, textmap, name='MAP02'):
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
    try:
        allpts, vid, lines, _ = M.build()
        vertices, linedefs, sidedefs, sectors, things = M.make_udmf(allpts, vid, lines)
        text = M.write_textmap(vertices, linedefs, sidedefs, sectors, things)
        errs, counts, used_tex = M.verify_textmap(text)
        e2, w2 = M.cross_checks(used_tex)
        # the tags episode one's script opens (VrkHandler TAG_*) belong to MAP01; this map's doors open by hand
        e2 = [e for e in e2 if not e.startswith('script opens tag')]
        e3, w3 = M.thing_checks(linedefs, vertices, sidedefs)
        e4 = M.step_texture_checks(linedefs, sidedefs, sectors)
        errs += e2 + e3 + e4
        for w in w2 + w3: print('warning:', w)
        if errs:
            for e in errs: print('ERROR:', e)
            raise M.MapError(f'{len(errs)} errors: MAP02.wad not written')
    except M.MapError as e:
        print('MAP BUILD FAILED:', e); sys.exit(1)
    out = os.path.join(M.MOD, 'maps', 'MAP02.wad')
    write_wad(out, text)
    M.preview(vertices, linedefs, sidedefs, sectors, os.path.join(M.BUILD, 'MAP02_preview.png'))
    print(f'MAP02: {counts}  ->  {out} ({os.path.getsize(out):,} bytes)')
    print('textures used:', ' '.join(sorted(used_tex)))
    print('preview: build/MAP02_preview.png')


from secret_room_layout import add_rooms
add_rooms(M, 'MAP02')

if __name__ == '__main__':
    main()
