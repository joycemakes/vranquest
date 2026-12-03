from pathlib import Path
import hashlib, json, subprocess, urllib.request

root = Path.cwd()
work = root / 'build/takeover_20261203/difficulty'
commit = json.loads((work / 'animated-published-commit.json').read_text(encoding='utf-8-sig'))['commit']
name = 'wad/vranak.pk3'
expected = subprocess.check_output(['git', '-C', str(root / 'site_publish'), 'show', commit + ':' + name])
request = urllib.request.Request('https://vranquest.com/' + name + '?verify=' + commit, headers={'Cache-Control': 'no-cache'})
with urllib.request.urlopen(request, timeout=45) as response:
    actual = response.read()
actual_hash = hashlib.sha256(actual).hexdigest()
assert actual_hash == hashlib.sha256(expected).hexdigest(), 'Public archive differs from release'
(work / 'animated-public-hashes.json').write_text(json.dumps({
    'commit': commit,
    name: {'matches': True, 'sha256': actual_hash, 'bytes': len(actual)}
}, indent=2), encoding='utf-8')
print('Public core archive matches the verified release:', actual_hash)
