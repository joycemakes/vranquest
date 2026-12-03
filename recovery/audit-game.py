"""Audit packaged maps, textures, project actors, scene art and the shared garage."""
from pathlib import Path
from collections import defaultdict
import json, re, struct, sys, zipfile

def lumps(data):
    kind, total, table = struct.unpack_from('<4sII', data)
    assert kind in (b'IWAD', b'PWAD')
    out = {}
    for n in range(total):
        start, size, raw = struct.unpack_from('<II8s', data, table+n*16)
        out[raw.rstrip(b'\0').decode('ascii').upper()] = data[start:start+size]
    return out

def texture_table(data):
    n, = struct.unpack_from('<I',data)
    offsets = struct.unpack_from(f'<{n}I',data,4)
    return {data[i:i+8].split(b'\0')[0].decode().upper() for i in offsets}

root=Path('web/engine/wad')
name=sys.argv[1]
entries={}
for suffix in ['', '_art', '_gfx']:
    with zipfile.ZipFile(root/(name+suffix+'.pk3')) as z:
        assert not z.testzip()
        for i in z.infolist():
            k=i.filename.lower()
            if k in entries: raise ValueError('Duplicate '+k)
            entries[k]=z.read(i)
base=lumps((root/'freedoom2.wad').read_bytes())
textures=set(base)
for k in ('TEXTURE1','TEXTURE2'):
    if k in base:textures.update(texture_table(base[k]))
for k,v in entries.items():
    if k.startswith(('textures/','flats/','patches/')): textures.add(Path(k).stem.upper())
    if k.startswith('textures.') or k=='textures':
        text=v.decode('utf-8','replace')
        textures.update(n.upper() for n in re.findall(r'(?im)^\s*(?:flat|texture|walltexture|sprite|graphic|override)\s+"?([\w-]+)',text))
actors={}
for k,v in entries.items():
    if Path(k).name.split('.')[0]!='mapinfo':continue
    for block in re.findall(r'DoomEdNums\s*\{(.*?)\}',v.decode('utf-8','replace'),re.S|re.I):
        actors.update({int(n):a for n,a in re.findall(r'(\d+)\s*=\s*"?([\w]+)',block)})
props=next(n for n,a in actors.items() if a.lower()=='vrkp4cover')
unknowns=defaultdict(set); scene_missing=set(); rooms={}
stills={Path(k).stem.upper() for k in entries if k.startswith(('graphics/','textures/','patches/'))}
for k,v in entries.items():
    if k.startswith('zscript/') and k.endswith('.zs'):
        for nm in re.findall(r'\.Push\("still\s+([A-Z0-9_]+)"\)',v.decode('utf-8','replace')):
            if nm not in stills:scene_missing.add((nm,k))
    if not k.startswith('maps/') or not k.endswith('.wad'):continue
    level=Path(k).stem.upper(); m=lumps(v); text=re.sub(r'//[^\n]*', '', m['TEXTMAP'].decode())
    ts={t.upper() for t in re.findall(r'\btexture(?:middle|top|bottom|floor|ceiling)\s*=\s*"([^"]+)"',text,re.I)}-{'-'}
    missing=ts-textures
    if missing:unknowns[level].update(missing)
    things=re.findall(r'\bthing\s*\{([^}]*)\}',text,re.S|re.I); ids=set(); seen=[]
    for thing in things:
        item=dict(re.findall(r'(\w+)\s*=\s*([^;]+);',thing)); t=int(item['type']);ids.add(t)
        if t==props:seen.append((float(item['x']),float(item['y']),int(item.get('arg0',0))))
    bad=sorted(t for t in ids if t>=30000 and t not in actors)
    if bad:raise ValueError((level,'unregistered project actors',bad))
    print(level,len(things),'things',len(ts),'surfaces','missing',sorted(missing))
    if level in ('MAP02','MAP04'):
        assert {'P4GARWL','P4GDOOR'}<=ts
        assert sorted(f for x,y,f in seen)==[0,1,2,3],seen
        rooms[level]=sorted(seen)
assert rooms['MAP02']==rooms['MAP04']
print('House garage placements match on both visits:',rooms['MAP02'])
print('Missing static cutscene art:',sorted(scene_missing))
print('Unresolved map surfaces:',dict(unknowns))
print('Archive entries:',len(entries),'custom map actor IDs:',len(actors))
if unknowns or scene_missing:sys.exit(1)
