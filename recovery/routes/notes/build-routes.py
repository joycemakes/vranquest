from pathlib import Path
from types import SimpleNamespace
from io import BytesIO
import sys, json, zipfile, hashlib, struct, shutil, time
from PIL import Image, PngImagePlugin
root=Path.cwd();work=root/'build/takeover_20261203';mod=root/'mod';wad=root/'web/engine/wad'
sys.path.insert(0,str(root/'tools'))
import build_vent_routes as vents, build_utility_items as utility, build_pm_bout_art as pmart
out=sys.argv[1] if len(sys.argv)>1 else 'vranak_routes'
assert out.replace('_','').isalnum() and out.startswith('vranak_routes')
backup=work/('routes-build-backup-'+time.strftime('%Y%m%dT%H%M%S'));backup.mkdir();baseline_hashes={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in wad.glob('vranak_combat*.pk3')}
def png(im,grab=None):
    b=BytesIO();meta=PngImagePlugin.PngInfo()
    if grab is not None:meta.add(b'grAb',struct.pack('>ii',*grab))
    im.save(b,format='PNG',pnginfo=meta);return b.getvalue()
code={name[4:]:(root/name).read_bytes() for name in json.loads((work/'routes-source-paths.json').read_text()) if name.startswith('mod/')}
normal=dict(code);hires={}
for scale in (() if '--code-only' in sys.argv else (1,1.5)):
    items=list(vents.frames(root,scale))+list(utility.frames(root,scale))+list(pmart.frames(root,scale))
    for sub,name,im,grab in items:
        if scale==1:
            rel=f'{sub}/{name}.png';data=png(im,grab);p=mod/rel
            if p.exists():
                dest=backup/'mod'/rel;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,dest)
            p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data);normal[rel]=data
        else:
            b=BytesIO();im.save(b,format='WEBP',lossless=True);hires['hires/'+name+'.webp']=b.getvalue()
def part(name):
    if name.startswith('graphics/'):return '_gfx'
    if name.startswith(('sprites/','textures/','flats/','patches/')):return '_art'
    return ''
report=json.loads((work/(out+'-verification.json')).read_text()) if '--code-only' in sys.argv else {}
for suffix in (('',) if '--code-only' in sys.argv else ('','_art','_gfx','_hires')):
    baseline=wad/('vranak_combat'+suffix+'.pk3');dest=wad/(out+suffix+'.pk3')
    if dest.exists():shutil.copy2(dest,backup/dest.name)
    changes=hires if suffix=='_hires' else {k:v for k,v in normal.items() if part(k)==suffix}
    stems={Path(n).stem.lower() for n in changes}
    with zipfile.ZipFile(baseline) as old,zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED) as new:
        for info in old.infolist():
            if info.filename in changes:continue
            if suffix=='_hires' and Path(info.filename).stem.lower() in stems:continue
            new.writestr(info,old.read(info))
        for name,data in sorted(changes.items()):new.writestr(name,data)
    with zipfile.ZipFile(baseline) as old,zipfile.ZipFile(dest) as new:
        assert new.testzip() is None
        assert len(new.namelist())==len(set(new.namelist()))
        for name in old.namelist():
            if name in changes or (suffix=='_hires' and Path(name).stem.lower() in stems):continue
            assert old.read(name)==new.read(name),name
        for name,data in changes.items():assert new.read(name)==data
    assert dest.stat().st_size<98_000_000
    report[dest.name]={'size':dest.stat().st_size,'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'changes':sorted(changes)}
    print(dest.name,report[dest.name]['size'],report[dest.name]['sha256'],flush=True)
(work/(out+'-verification.json')).write_text(json.dumps(report,indent=2)+'\n')

assert baseline_hashes=={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in wad.glob("vranak_combat*.pk3")}, "Combat baseline modified"
