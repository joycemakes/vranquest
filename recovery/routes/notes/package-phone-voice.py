from pathlib import Path
import json,hashlib,math,shutil,time
root=Path.cwd(); w=root/'build/takeover_20261203'
rows=json.loads((root/'voice/lines_phone.json').read_text(encoding='utf-8'))['lines']
qa=json.loads((root/'voice/voice_run/phone-recognition.json').read_text(encoding='utf-8'))
mapping=root/'mod/vrklines.txt'; keys={r['key'] for r in rows}
backup=w/('phone-voice-backup-'+time.strftime('%Y%m%dT%H%M%S'));backup.mkdir();shutil.copy2(mapping,backup/mapping.name)
lines=[r for r in mapping.read_text(encoding='utf-8').splitlines() if r.split('|')[0] not in keys]
paths=['mod/vrklines.txt','mod/sndinfo.phone','voice/lines_phone.json']
sounds=[]
for row in rows:
    clip=row['id'];src=root/'voice/out/lines'/(clip+'.ogg');data=src.read_bytes()
    assert hashlib.sha256(data).hexdigest()==qa[clip]['sha256']
    assert qa[clip]['seconds']>0
    dst=root/'mod/sounds/lines'/src.name
    if dst.exists():shutil.copy2(dst,backup/dst.name)
    dst.write_bytes(data);paths += [dst.relative_to(root).as_posix(),src.relative_to(root).as_posix()]
    lines.append(f"{row['key']}|LEXIE|{clip}|{math.ceil(qa[clip]['seconds']*35)}")
    sounds.append(f'vrk/line/{clip} "sounds/lines/{clip}.ogg"')
mapping.write_text('\n'.join(lines)+'\n',encoding='utf-8')
(root/'mod/sndinfo.phone').write_text('\n'.join(sounds)+'\n',encoding='utf-8')
p=w/'routes-source-paths.json'; names=json.loads(p.read_text(encoding='utf-8'))
p.write_text(json.dumps(sorted(set(names+paths)),indent=2)+'\n',encoding='utf-8')
shutil.copy2(root/'voice/lines_phone.json',w/'phone-lines.json')
(w/'phone-voice-verification.json').write_text(json.dumps(qa,indent=2)+'\n',encoding='utf-8')
print('Packaged3verifiedLexieclips; ASRproper-name spelling variants retained in report')
