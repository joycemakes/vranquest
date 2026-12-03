from pathlib import Path
import json

w = Path('build/takeover_20261203')
spec = json.loads((w/'current-checkpoint.json').read_text(encoding='utf-8'))
for name in json.loads((w/'routes-source-paths.json').read_text(encoding='utf-8-sig')):
    if any(part in ('voice', 'voice_run', '.git') for part in Path(name).parts):
        continue
    spec['files']['recovery/routes/'+name] = name
notes = [
    'build-routes.py', 'routes-source-paths.json', 'vranak_routesfinal-verification.json',
    'routesfinal-reference-audit.json', 'pm-cleanup-prompts.md', 'pm-art-prompts.md',
    'pm-ending-art-prompts.md', 'phone-voice-verification.json', 'phone-lines.json',
    'phone-work/phone-runtime-verification.json', 'package-phone-voice.py',
    'music-work/music-verification.json', 'install-routes.py', 'verify-routes-public.py',
    'verify-routes-web.py', 'checkpoint-final-candidate.py',
    'minigame-audit/pm-bout-work/FULL-HEALTH-TEST.md',
    'minigame-audit/pm-bout-work/ENDING-TEST.md'
]
for name in notes:
    assert (w/name).is_file(), name
    spec['files']['recovery/routes/notes/'+name] = str(w/name)
spec['files']['recovery/HANDOVER.md'] = str(w/'current-handover.md')
spec['message'] = 'Checkpoint tested full-health finale, single-use allies, drawn assets and final controls'
(w/'current-checkpoint.json').write_text(json.dumps(spec, indent=2)+'\n', encoding='utf-8')
print('Prepared', len(spec['files']), 'explicit recovery files')
