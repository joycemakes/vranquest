from pathlib import Path
import json,urllib.request,hashlib,time,concurrent.futures,subprocess
root=Path.cwd();work=root/'build/takeover_20261203/secret-rooms-work'
manifest=json.loads((work/'release-manifest.json').read_text())
commit=subprocess.check_output(['git','-C',str(root/'site_publish'),'rev-parse','HEAD']).decode().strip()
def check(item):
    name,want=item
    with urllib.request.urlopen('https://vranquest.com/'+name+'?verify='+str(time.time_ns()),timeout=90) as r:
        h=hashlib.sha256();size=0;kind=r.headers.get('Content-Type','')
        for b in iter(lambda:r.read(1024*1024),b''):size+=len(b);h.update(b)
    passed=size==want['size'] and h.hexdigest()==want['sha256']
    if name.endswith('.mjs'):passed &= 'javascript' in kind
    return {'path':name,'size':size,'sha256':h.hexdigest(),'content_type':kind,'matches':passed}
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool: rows=list(pool.map(check,manifest['files'].items()))
(work/'public-verification.json').write_text(json.dumps({'commit':commit,'files':rows},indent=2)+'\n')
for row in rows: print(row['path'],row['matches'])
assert all(r['matches'] for r in rows)
