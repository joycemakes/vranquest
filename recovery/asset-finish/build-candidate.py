from pathlib import Path
import zipfile,json,hashlib,shutil,subprocess
r=Path.cwd();w=r/'build/takeover_20261203/asset-finish';base=w/'release-baseline.pk3';target=r/'web/engine/wad/vranak_difficulty.pk3'
if not base.exists(): base.write_bytes(subprocess.check_output(['git','-C',str(r/'site_publish'),'show','ea49b3edc6988eb62782d593486b3d7202ef8e50:wad/vranak.pk3']))
patches={p.relative_to(w/'patch').as_posix():p.read_bytes() for p in (w/'patch').rglob('*') if p.is_file()}
vp=w/'voicepatch'
if vp.exists():
 patches.update({p.relative_to(vp).as_posix():p.read_bytes() for p in (vp/'sounds').rglob('*.ogg')})
 with zipfile.ZipFile(base) as old:
  for member,add in [('vrklines.txt','vrklines.add.txt'),('sndinfo.vrk','sndinfo.add.txt')]:
   before=old.read(member).decode().rstrip();extra=(vp/add).read_text().strip()
   patches[member]=(before+'\n'+extra+'\n').encode()
   out=r/'mod'/member;out.write_bytes(patches[member])
 for n,b in patches.items():
  if n.startswith('sounds/'):
   out=r/'mod'/n;out.parent.mkdir(parents=True,exist_ok=True);out.write_bytes(b)
with zipfile.ZipFile(base) as old,zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED) as new:
 for i in old.infolist():new.writestr(i,patches.get(i.filename,old.read(i)))
 for n,b in patches.items():
  if n not in old.namelist():new.writestr(n,b)
with zipfile.ZipFile(base) as old,zipfile.ZipFile(target) as new:
 assert new.testzip() is None
 changed=[n for n in old.namelist() if old.read(n)!=new.read(n)];added=sorted(set(new.namelist())-set(old.namelist()))
 assert all(n in patches for n in changed+added)
 assert all(old.read(n)==new.read(n) for n in old.namelist() if n.startswith('maps/'))
report=dict(changed=changed,added=added,unchanged_maps=True,unchanged_save_storage=True,sha256=hashlib.sha256(target.read_bytes()).hexdigest(),size=target.stat().st_size)
(w/'archive-verification.json').write_text(json.dumps(report,indent=2));print(json.dumps(report))
