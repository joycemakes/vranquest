from pathlib import Path
import hashlib,json,subprocess,urllib.request
root=Path.cwd();repo=root/'site_publish';commit='d1fd635a9130fbba7c4e85919a7e8cf6377c0749'
files=['index.html','script.js','visitors.js','visitor-entry.css','visitors/index.html','visitors/visitors.css','visitors/visitors.js']
results={}
for name in files:
 expected=subprocess.check_output(['git','-C',str(repo),'show',commit+':'+name])
 request=urllib.request.Request('https://vranquest.com/'+name+'?verify='+commit,headers={'Cache-Control':'no-cache'})
 with urllib.request.urlopen(request,timeout=20) as response: actual=response.read()
 match=hashlib.sha256(expected).digest()==hashlib.sha256(actual).digest()
 results[name]={'matches':match,'sha256':hashlib.sha256(actual).hexdigest()}
 assert match,name
(root/'build/takeover_20261203/analytics/public-hashes.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
print('All seven public files match the published commit')
