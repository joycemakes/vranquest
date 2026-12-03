"""Live builder 9: the second game file with the sharper pictures (dev16's change 2, Chris 2 Dec: "let's make it 1.5x").
Run right after tools/build_pk3.py (it reads the lumps that build left in mod/):
    python -I tools/build_hires_pk3.py [--out vranak_hires.pk3] [--scale 1.5]
make_hires.py (from dev16) cuts every picture lump again from the full-size art at SCALE times its size (weapons x2 the
scale, stills x1.2: their lumps are shrunk more), hard BOX resize, WebP q90, into mod/hires/; GZDoom shows a hires/
picture at the size of the lump it replaces with that lump's offsets. This zips mod/hires only, into
web/engine/wad/<out>, then removes mod/hires so the main file never carries it. Cache: build/hires_cache."""
import os, sys, shutil, zipfile
T = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(T)
sys.path.insert(0, T)
import make_hires
MOD = os.path.join(ROOT, 'mod')
def main():
    out = sys.argv[sys.argv.index('--out') + 1] if '--out' in sys.argv else 'vranak_hires.pk3'
    scale = float(sys.argv[sys.argv.index('--scale') + 1]) if '--scale' in sys.argv else 1.5
    make_hires.build(MOD, scale, None, clean=True, fmt='webp', quality=90, cat_scale={'weapons': scale * 2, 'stills': scale * 1.2})
    import build_fp_weapons as FPW; print('dev27: forward-pointing weapon frames at 3x:', FPW.install_hires(MOD))   # make_hires cannot match them in art\
    import build_toronto_drawn as TAD; print('Toronto drawn hires:', TAD.install_hires(MOD, scale))
    import build_campaign_drawn as CAD; print('Campaign drawn hires:', CAD.install_hires(MOD, scale))
    import build_spike_pit; print('Spike pit hires:', build_spike_pit.install_hires(MOD, scale))
    import build_rare_items; print('Rare item hires:', build_rare_items.install_hires(MOD, scale))
    import build_achievement_art; print('Achievement hires:', build_achievement_art.install_hires(MOD, scale))
    import build_ability_art; print('Ability artwork hires:', build_ability_art.install_hires(MOD, scale))
    import build_wall_tv; print('Wall-mounted CRT hires:', build_wall_tv.install_hires(MOD, scale))
    import build_finishers; print('Finisher artwork hires:', build_finishers.install_hires(MOD, scale))
    import build_enemy_tactics; print('Enemy tactic hires:', build_enemy_tactics.install_hires(MOD, scale))
    import build_vent_routes; print('Vent hires:', build_vent_routes.install_hires(MOD, scale))
    import build_utility_items; print('Utility item hires:', build_utility_items.install_hires(MOD, scale))
    import build_pm_bout_art; print('PM bout hires:', build_pm_bout_art.install_hires(MOD, scale))
    import build_cousin_variety; print('Cousin variety hires:', build_cousin_variety.install_hires(MOD, scale))
    hd = os.path.join(MOD, 'hires')
    dest = os.path.join(ROOT, 'web', 'engine', 'wad', out)
    tmp = dest + '.tmp'
    n = 0
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_STORED) as z:            # WebP is compressed already
        for dp, dn, fn in os.walk(hd):
            dn.sort()
            for f in sorted(fn):
                full = os.path.join(dp, f)
                z.write(full, os.path.relpath(full, MOD).replace(os.sep, '/')); n += 1
    os.replace(tmp, dest)
    shutil.rmtree(hd)
    print(f'hires pk3: {dest} ({os.path.getsize(dest):,} bytes, {n} pictures at {scale}x); mod/hires removed')


if __name__ == '__main__':   # the picture pool starts worker processes that import this file
    main()
