from pathlib import Path
import hashlib,json,shutil,subprocess,zipfile
root=Path.cwd(); work=root/'build/takeover_20261203/quote-eight'; site=root/'site_publish'
def git(*args):return subprocess.check_output(['git','-C',str(site),*args]).decode().strip()
assert git('rev-parse','HEAD')==git('rev-parse','origin/main')
assert not git('status','--porcelain')
source=site/'wad/vranak.pk3'; before=work/'before.pk3'; target=work/'vranak.pk3'
assert not before.exists(), 'Do not overwrite the preserved baseline'
shutil.copy2(source,before)
member='zscript/vrk_handler.zs'
with zipfile.ZipFile(before) as old:
    original=old.read(member)
    assert original.count(b'scWait = scMode == 7 ? 140 : 88;')==1
    updated=original.replace(b'scWait = scMode == 7 ? 140 : 88;',b'scWait = scMode == 7 ? 280 : 88;')
    assert updated.decode().replace('\r\n','\n')==(root/'mod'/member).read_text()
    with zipfile.ZipFile(target,'w',zipfile.ZIP_DEFLATED) as new:
        for info in old.infolist():new.writestr(info,updated if info.filename==member else old.read(info))
with zipfile.ZipFile(before) as old,zipfile.ZipFile(target) as new:
    assert new.testzip() is None
    assert old.namelist()==new.namelist()
    changed=[name for name in old.namelist() if old.read(name)!=new.read(name)]
    assert changed==[member],changed
    assert new.read('zscript/p6_scenes.zs').count(b'finalquote P6_CREDITS5')==2
data=target.read_bytes()
report={'base_main':git('rev-parse','HEAD'),'quote_seconds':8,'quote_tics':280,'blackout_tics':88,'changed_members':changed,'size':len(data),'sha256':hashlib.sha256(data).hexdigest(),'archive_integrity':True,'other_members_unchanged':True}
(work/'verification.json').write_text(json.dumps(report,indent=2)+'\n')
shutil.copy2(target,source);shutil.copy2(target,root/'web/engine/wad/vranak.pk3')
print(json.dumps(report))
