from pathlib import Path
import hashlib,urllib.request,time,json,subprocess
rows=[]
commit=subprocess.check_output(['git','-C','site_publish','rev-parse','HEAD']).decode().strip()
for name in ['index.html','script.js','settings.js','prompts/finish.png','OPEN_MUSIC_CREDITS.txt']:
    data=urllib.request.urlopen('https://vranquest.com/'+name+'?verify='+str(time.time_ns()),timeout=30).read()
    expected=subprocess.check_output(['git','-C','site_publish','show',commit+':'+name])
    ok=hashlib.sha256(data).digest()==hashlib.sha256(expected).digest()
    rows.append({'path':name,'matches':ok});assert ok,name
Path('build/takeover_20261203/public-routes-web.json').write_text(json.dumps({'commit':commit,'files':rows},indent=2)+'\n',encoding='utf-8')
print(json.dumps(rows))
