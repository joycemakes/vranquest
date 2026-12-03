from pathlib import Path
from io import BytesIO
import hashlib, json, shutil, struct, sys, time, zipfile
from PIL import PngImagePlugin

root = Path.cwd()
work = root/'build/takeover_20261203/finale-chase'
wad = root/'web/engine/wad'
sys.path.insert(0, str(root/'tools'))
import build_cousin_variety

sources = json.loads((work/'mod-source-paths.json').read_text(encoding='utf-8'))
changes = {'': {name[4:]:(root/name).read_bytes() for name in sources}, '_art': {}, '_hires': {}}
assert 'if (stage >= S_LOBBY) Door_Open(TAG_FRONT, 64);' in (root/'mod/zscript/p6_handler.zs').read_text(encoding='utf-8')
assert 'if (stage >= S_OFFICE) Door_Open(TAG_OFFICE, 64);' in (root/'mod/zscript/p6_handler.zs').read_text(encoding='utf-8')
assert 'if (stage >= S_TODESK) Door_Open(TAG_ADVISER, 64);' in (root/'mod/zscript/p6_handler.zs').read_text(encoding='utf-8')
code_only = '--code-only' in sys.argv
report_file = work/'chase-verification.json'
report = json.loads(report_file.read_text(encoding='utf-8')) if code_only else {}
backup = work/('build-backup-'+time.strftime('%Y%m%dT%H%M%S'))
backup.mkdir()
baseline_hashes = {p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in wad.glob('vranak_releasebase*.pk3')}
if not code_only:
    for scale, suffix in [(1, '_art'), (1.5, '_hires')]:
        for name, im, origin in build_cousin_variety.frames(root, scale):
            out = BytesIO()
            if scale == 1:
                assert im.size == (128,120)
                meta = PngImagePlugin.PngInfo()
                meta.add(b'grAb', struct.pack('>ii', *origin))
                im.save(out, format='PNG', pnginfo=meta)
                target = 'sprites/'+name+'.png'
            else:
                assert im.size == (192,180)
                im.save(out, format='WEBP', lossless=True)
                target = 'hires/'+name+'.webp'
            changes[suffix][target] = out.getvalue()
            local = root/'mod'/target
            if local.exists():
                old = backup/'mod'/target
                old.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(local,old)
            local.parent.mkdir(parents=True,exist_ok=True)
            local.write_bytes(out.getvalue())
    assert len(changes['_art']) == 18 and len(changes['_hires']) == 18

for suffix in ([''] if code_only else ['', '_art', '_gfx', '_hires']):
    source = wad/('vranak_releasebase'+suffix+'.pk3')
    target = wad/('vranak_chase'+suffix+'.pk3')
    if target.exists(): shutil.copy2(target, backup/target.name)
    updates = changes.get(suffix,{})
    if not updates:
        shutil.copy2(source,target)
    else:
        with zipfile.ZipFile(source) as old, zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED) as new:
            for info in old.infolist():
                if info.filename not in updates: new.writestr(info, old.read(info))
            for name,data in sorted(updates.items()): new.writestr(name,data)
    with zipfile.ZipFile(source) as old, zipfile.ZipFile(target) as new:
        assert new.testzip() is None
        assert len(new.namelist()) == len(set(new.namelist()))
        for name in old.namelist():
            if name not in updates: assert old.read(name) == new.read(name), name
        for name,data in updates.items(): assert new.read(name) == data, name
    assert target.stat().st_size < 98_000_000
    report[target.name] = {'size':target.stat().st_size, 'sha256':hashlib.sha256(target.read_bytes()).hexdigest(), 'changes':sorted(updates)}
    print(target.name,report[target.name]['size'],report[target.name]['sha256'],flush=True)
assert baseline_hashes == {p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in wad.glob('vranak_releasebase*.pk3')}
report_file.write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
print('Published baseline preserved; all unlisted archive entries byte-identical.')
