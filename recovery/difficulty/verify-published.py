from pathlib import Path
import hashlib,json,subprocess,urllib.request
root=Path.cwd();repo=root/'site_publish';commit='f861fb6e865bbb554cbc68c4a023bca0d5f1ca6a'
files=['index.html','visitors.js','wad/vranak.pk3']
results={}
for name in files:
 expected=subprocess.check_output(['git','-C',str(repo),'show',commit+':'+name])
 request=urllib.request.Request('https://vranquest.com/'+name+'?verify='+commit,headers={'Cache-Control':'no-cache'})
 with urllib.request.urlopen(request,timeout=45) as response: actual=response.read()
 match=hashlib.sha256(expected).digest()==hashlib.sha256(actual).digest()
 results[name]={'matches':match,'sha256':hashlib.sha256(actual).hexdigest()}
 assert match,name
(root/'build/takeover_20261203/difficulty/public-hashes.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
print('All three public files match the published commit')
