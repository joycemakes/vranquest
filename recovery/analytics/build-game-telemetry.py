from pathlib import Path
import hashlib, json, zipfile
root = Path(__file__).resolve().parents[3]
work = Path(__file__).resolve().parent
base = root / 'site_publish/wad/vranak.pk3'
target = root / 'web/engine/wad/vranak_difficulty.pk3'
member = 'zscript/vrk_handler.zs'
replacement = (root / 'mod' / member).read_bytes()
with zipfile.ZipFile(base) as old, zipfile.ZipFile(target, 'w') as new:
    before = old.read(member).decode().replace('\r\n', '\n')
    after = replacement.decode().replace('\r\n', '\n')
    assert before.split('class VrkStaticHandler')[0] == after.split('class VrkStaticHandler')[0]
    for info in old.infolist():
        new.writestr(info, replacement if info.filename == member else old.read(info.filename))
with zipfile.ZipFile(base) as old, zipfile.ZipFile(target) as new:
    assert new.testzip() is None
    changes = [name for name in old.namelist() if old.read(name) != new.read(name)]
    assert set(changes) == {member}, changes
(work / 'game-telemetry-verification.json').write_text(json.dumps({
    'changed_members': changes, 'all_other_members_unchanged': True,
    'sha256': hashlib.sha256(target.read_bytes()).hexdigest(), 'size': target.stat().st_size
}, indent=2), encoding='utf-8')
print('Verified isolated game telemetry candidate')
