from pathlib import Path
import json
root=Path(__file__).resolve().parents[1];files=[]
for folder,target in [('loading','ReplicatedFirst.DontDropLoading'),('shared','ReplicatedStorage.DontDrop'),('server','ServerScriptService.DontDropServer'),('client','StarterPlayer.StarterPlayerScripts.DontDropClient')]:
 for p in (root/'src'/folder).rglob('*.lua'):
  rel=p.relative_to(root/'src'/folder);name=p.stem;cls='ModuleScript'
  if name.endswith('.server'):name=name[:-7];cls='Script'
  if name.endswith('.client'):name=name[:-7];cls='LocalScript'
  parts=list(rel.parts[:-1])+([] if name=='init' else [name]);files.append({'path':target+'.'+'.'.join(parts),'class':cls,'url':p.relative_to(root).as_posix()})
files.sort(key=lambda f:(f['path'].count('.'),f['path']))
(root/'dist/source-manifest.json').write_text(json.dumps(files))
print(len(files),'scripts')
