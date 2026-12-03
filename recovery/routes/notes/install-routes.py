from pathlib import Path
import hashlib,json,shutil,time,zipfile
root=Path.cwd();work=root/'build/takeover_20261203';wad=root/'web/engine/wad'
verification=json.loads((work/'vranak_routesfinal-verification.json').read_text())
def sha(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
pending=[]
for suffix in ('','_art','_gfx','_hires'):
    source=wad/('vranak_routesfinal'+suffix+'.pk3')
    expected=verification[source.name]
    assert source.stat().st_size==expected['size'] and sha(source)==expected['sha256']
    with zipfile.ZipFile(source) as z:assert z.testzip() is None
    pending.append((source,'vranak'+suffix+'.pk3',expected['sha256']))
backup=work/('before-routes-install-'+time.strftime('%Y%m%dT%H%M%S'));backup.mkdir()
for source,name,digest in pending:
    for label,targetdir in [('local',wad),('site',root/'site_publish/wad')]:
        target=targetdir/name;shutil.copy2(target,backup/(label+'-'+name))
        shutil.copy2(source,target)
        assert sha(target)==digest
manifest='\n'.join(f'{name} {source.stat().st_size} {digest}' for source,name,digest in pending)+'\n'
(work/'routes-manifest.txt').write_text(manifest)
print(manifest)
