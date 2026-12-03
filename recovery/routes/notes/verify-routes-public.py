from pathlib import Path
import urllib.request,hashlib,time,concurrent.futures
rows=[s.split() for s in Path('build/takeover_20261203/routes-manifest.txt').read_text().splitlines()]
def check(row):
 name,size,want=row
 with urllib.request.urlopen('https://vranquest.com/wad/'+name+'?verify='+str(time.time_ns()),timeout=90) as response:
  h=hashlib.sha256(); n=0
  for b in iter(lambda:response.read(1024*1024),b''):n+=len(b);h.update(b)
 actual=h.hexdigest();return name,n,actual,n==int(size) and actual==want
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:results=list(ex.map(check,rows))
for row in results:print(*row,flush=True)
Path('build/takeover_20261203/public-routes-hashes.txt').write_text('\n'.join(' '.join(map(str,r)) for r in results)+'\n')
assert all(r[-1] for r in results)
