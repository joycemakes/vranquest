from pathlib import Path
import hashlib, json, subprocess, urllib.request

root = Path.cwd()
work = root / 'build/takeover_20261203/analytics'
commit = json.loads((work / 'players-published-commit.json').read_text(encoding='utf-8-sig'))['commit']
results = {'commit': commit}
for name in ['index.html', 'visitors.js', 'player-analytics.js', 'script.js', 'visitors/index.html', 'visitors/visitors.js', 'visitors/visitors.css', 'wad/vranak.pk3']:
    expected = subprocess.check_output(['git', '-C', str(root / 'site_publish'), 'show', commit + ':' + name])
    request = urllib.request.Request('https://vranquest.com/' + name + '?verify=' + commit, headers={'Cache-Control': 'no-cache'})
    with urllib.request.urlopen(request, timeout=45) as response:
        actual = response.read()
    actual_hash = hashlib.sha256(actual).hexdigest()
    assert actual_hash == hashlib.sha256(expected).hexdigest(), 'Public file differs: ' + name
    results[name] = {'matches': True, 'sha256': actual_hash, 'bytes': len(actual)}
(work / 'players-public-hashes.json').write_text(json.dumps(results, indent=2), encoding='utf-8')
print('All eight public files match the verified release')
