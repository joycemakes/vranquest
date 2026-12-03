from pathlib import Path
import hashlib,json,subprocess,urllib.request
root=Path.cwd();repo=root/'site_publish';commit='6018791a5e3e020adddb633583c17fac42d2c801'
files=['index.html','visitors.js','visitor-entry.css']
results={}
for name in files:
 expected=subprocess.check_output(['git','-C',str(repo),'show',commit+':'+name])
 request=urllib.request.Request('https://vranquest.com/'+name+'?verify='+commit,headers={'Cache-Control':'no-cache'})
 with urllib.request.urlopen(request,timeout=20) as response: actual=response.read()
 match=hashlib.sha256(expected).digest()==hashlib.sha256(actual).digest()
 results[name]={'matches':match,'sha256':hashlib.sha256(actual).hexdigest()}
 assert match,name
(root/'build/takeover_20261203/analytics/crt-public-hashes.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
print('All three public files match the published commit')
