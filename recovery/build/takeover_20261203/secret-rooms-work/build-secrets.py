from pathlib import Path
import hashlib,json,shutil,time,zipfile
root=Path.cwd();w=root/'build/takeover_20261203/secret-rooms-work';wad=root/'web/engine/wad'
sources=json.loads((w/'source-paths.json').read_text())
base=wad/'vranak_secrets_base.pk3';target=wad/'vranak_secrets.pk3'
assert base.is_file(), 'Preserve the published core before building secrets'
changes={p[4:]:(root/p).read_bytes() for p in sources if p.startswith('mod/')}
if target.exists():shutil.copy2(target,w/('candidate-before-'+str(time.time_ns())+'.pk3'))
with zipfile.ZipFile(base) as old,zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED) as new:
    for info in old.infolist():
        if info.filename not in changes:new.writestr(info,old.read(info))
    for name,data in sorted(changes.items()):new.writestr(name,data)
with zipfile.ZipFile(base) as old,zipfile.ZipFile(target) as new:
    assert new.testzip() is None
    assert len(new.namelist())==len(set(new.namelist()))
    assert not any('secretqa' in n.lower() for n in new.namelist())
    for n in old.namelist():
        if n not in changes:assert old.read(n)==new.read(n),n
    core=new.read('zscript/p6_handler.zs').decode()
    assert 'if (stage >= S_LOBBY) Door_Open(TAG_FRONT, 64);' in core
for suffix in ['_art','_gfx','_hires']:
    dest=wad/('vranak_secrets'+suffix+'.pk3')
    if not dest.exists():shutil.copy2(wad/('vranak'+suffix+'.pk3'),dest)
data=target.read_bytes()
(w/'build-verification.json').write_text(json.dumps({'size':len(data),'sha256':hashlib.sha256(data).hexdigest(),'changed':sorted(changes),'unlistedMembersPreserved':True},indent=2)+'\n')
print('Secret rooms core',len(data),hashlib.sha256(data).hexdigest())
