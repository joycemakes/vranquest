from pathlib import Path
import json, hashlib, math, shutil, time

root = Path.cwd()
work = root / 'build/takeover_20261203'
lines = json.loads((root / 'voice/lines_talk_effective.json').read_text(encoding='utf-8'))['lines']
qa = json.loads((root / 'voice/voice_run/talk-recognition.json').read_text(encoding='utf-8'))
backup = work / ('talk-package-backup-' + time.strftime('%Y%m%dT%H%M%S'))
backup.mkdir()
mapping = root / 'mod/vrklines.txt'
shutil.copy2(mapping, backup / mapping.name)
keys = {line['key'] for line in lines}
rows = [row for row in mapping.read_text(encoding='utf-8').splitlines() if row.split('|')[0] not in keys]
aliases, paths, report = [], ['mod/vrklines.txt', 'mod/sndinfo.talk', 'voice/lines_talk_effective.json'], {}
for line in lines:
    clip = line['id']
    src = root / 'voice/out/lines' / (clip + '.ogg')
    data = src.read_bytes()
    assert hashlib.sha256(data).hexdigest() == qa[clip]['sha256'], clip
    assert qa[clip]['seconds'] > 0, clip
    dst = root / 'mod/sounds/lines' / src.name
    if dst.exists(): shutil.copy2(dst, backup / dst.name)
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(data)
    rows.append(f"{line['key']}|{line['speaker']}|{clip}|{math.ceil(qa[clip]['seconds'] * 35)}")
    aliases.append(f'vrk/line/{clip} "sounds/lines/{clip}.ogg"')
    paths.extend([dst.relative_to(root).as_posix(), src.relative_to(root).as_posix()])
    report[clip] = qa[clip]
mapping.write_text('\n'.join(rows) + '\n', encoding='utf-8')
(root / 'mod/sndinfo.talk').write_text('\n'.join(aliases) + '\n', encoding='utf-8')
(work / 'talk-source-paths.json').write_text(json.dumps(paths, indent=2) + '\n', encoding='utf-8')
(work / 'talk-voice-verification.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
print(f'Packaged {len(lines)} verified voice clips and preserved {len(rows)-len(lines)} existing mapping rows')
