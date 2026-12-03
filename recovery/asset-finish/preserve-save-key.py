from pathlib import Path
import json
r=Path.cwd();w=r/'build/takeover_20261203/asset-finish'
def sig(p):
 b=p.read_bytes();h=0x811c9dc5
 for x in b[::997]:h=((h^x)*0x01000193)&0xffffffff
 return str(len(b))+':'+format(h,'x')
base='35171601:7fa800e7';candidate=sig(r/'web/engine/wad/vranak_difficulty.pk3')
backup=w/'baseline-script.js'
if not backup.exists():backup.write_bytes((r/'web/engine/script.js').read_bytes())
s=backup.read_text(encoding='utf-8');needle="tag += '|' + a[k].split('/').pop() + ':' + bytes.length + ':' + h.toString(16);";assert s.count(needle)==1
replacement=f'''// This artwork/voice release preserves the prior maps and saved classes.
                // Reuse its storage key so existing saves remain visible.
                let signature = bytes.length + ':' + h.toString(16);
                if (signature === '{candidate}') signature = '{base}';
                tag += '|' + a[k].split('/').pop() + ':' + signature;'''
s=s.replace(needle,replacement);(r/'web/engine/script.js').write_text(s,encoding='utf-8');(w/'save-signatures.json').write_text(json.dumps(dict(baseline=base,candidate=candidate),indent=2));print('Compatible save signature prepared')
