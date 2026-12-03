from pathlib import Path
import hashlib,json,shutil,time,subprocess,zipfile
root=Path.cwd(); work=root/'build/takeover_20261203/finale-chase'; site=root/'site_publish'
def git(*args): return subprocess.check_output(['git','-C',str(site),*args]).decode().strip()
git('fetch','origin','main')
head=git('rev-parse','HEAD'); remote=git('rev-parse','origin/main')
assert head==remote, 'Review newer main before installing candidate: '+remote
assert not git('status','--porcelain'), 'Review existing site modifications before release installation'
verification=json.loads((work/'chase-verification.json').read_text())
backup=work/('before-release-'+time.strftime('%Y%m%dT%H%M%S'));backup.mkdir()
manifest={}; sources={}
for suffix in ['','_art','_gfx','_hires']:
    source=root/'web/engine/wad'/('vranak_chase'+suffix+'.pk3')
    info=verification[source.name]
    assert source.stat().st_size==info['size'] and hashlib.sha256(source.read_bytes()).hexdigest()==info['sha256']
    with zipfile.ZipFile(source) as z:
        assert z.testzip() is None
        assert not any('chaseqa' in n.lower() or 'skiqa' in n.lower() or 'cousintv_qa' in n.lower() for n in z.namelist())
    sources['wad/vranak'+suffix+'.pk3']=source
for name in ['bridge.js','ski.js','ski.html','ski-art.js','chase.html','chase.js','chase-art.js','chase-model.mjs']:
    sources['arcade/'+name]=root/'web/engine/arcade'/name
for p in (root/'web/engine/arcade/art').glob('chase-*.png'): sources['arcade/art/'+p.name]=p
for rel,source in sources.items():
    dest=site/rel
    if dest.exists():
        old=backup/rel;old.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(dest,old)
    dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(source,dest)
    data=dest.read_bytes();manifest[rel]={'size':len(data),'sha256':hashlib.sha256(data).hexdigest()}
    if rel.startswith('wad/'):
        local=root/'web/engine'/rel
        old=backup/'local'/rel;old.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(local,old)
        shutil.copy2(source,local)
(work/'release-manifest.json').write_text(json.dumps({'base_main':head,'files':manifest},indent=2)+'\n')
(work/'release-paths.json').write_text(json.dumps(list(sources),indent=2)+'\n')
print('Installed',len(sources),'explicit release files on preserved main',head)
