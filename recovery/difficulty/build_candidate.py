"""Patch the current release's menu source without rebuilding other game systems."""
from pathlib import Path
import hashlib, json, zipfile

root = Path(__file__).resolve().parents[3]
work = Path(__file__).resolve().parent
base = root / 'site_publish/wad/vranak.pk3'
target = root / 'web/engine/wad/vranak_difficulty.pk3'
member = 'zscript/vrk_menu.zs'
replacement = (root / 'mod' / member).read_bytes()
with zipfile.ZipFile(base) as old, zipfile.ZipFile(target, 'w') as new:
    for info in old.infolist():
        new.writestr(info, replacement if info.filename == member else old.read(info.filename))
with zipfile.ZipFile(base) as old, zipfile.ZipFile(target) as new:
    assert new.testzip() is None
    changed = [name for name in old.namelist() if old.read(name) != new.read(name)]
    assert set(changed) <= {member}, changed
    before = old.read(member).decode().replace('\r\n', '\n')
    after = replacement.decode().replace('\r\n', '\n')
    assert before.split('class VrkSkillMenu')[0] == after.split('class VrkSkillMenu')[0]
    assert before.split('class VrkLoadMenu')[1] == after.split('class VrkLoadMenu')[1]
(work / 'verification.json').write_text(json.dumps({
    'changed_members': changed,
    'sha256': hashlib.sha256(target.read_bytes()).hexdigest(),
    'size': target.stat().st_size,
    'all_other_members_unchanged': True,
    'all_other_menu_classes_unchanged': True
}, indent=2), encoding='utf-8')
print('Verified candidate:', target.name)
