"""Recreate embedded original mesh geometry, collision data, and Studio source manifest."""
import json,runpy,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
runpy.run_path(str(ROOT/'tools/export_local_meshes.py'))
# The client renders its own balloon. Refresh that shared copy before chunking;
# otherwise new Blender exports only update the unused server template.
(ROOT/'src/shared/BalloonGeometry.lua').write_text((ROOT/'src/server/MeshData/Balloon.lua').read_text())
runpy.run_path(str(ROOT/'tools/chunk_modules.py'))
collisions={}
active_names=set(re.findall(r'"([^"]+)"',re.search(r'MapNames\s*=\s*\{([^}]+)\}',(ROOT/'src/shared/Config.lua').read_text()).group(1)))|{'Lobby'}
for path in (ROOT/'art').glob('*-report.json'):
 data=json.loads(path.read_text());key=path.stem.removesuffix('-report');key={'LivingRoom':'Living Room'}.get(key,key)
 if key in active_names:collisions[key]=data['colliders']
(ROOT/'src/shared/CollisionData.lua').write_text('return game:GetService("HttpService"):JSONDecode([==['+json.dumps(collisions,separators=(',',':'))+']==])\n')
lobby=json.loads((ROOT/'art/Lobby-report.json').read_text())
layout={'Lights':lobby.get('light_fixtures',[])}
(ROOT/'src/shared/LobbyLayout.lua').write_text('return game:GetService("HttpService"):JSONDecode([==['+json.dumps(layout,separators=(',',':'))+']==])\n')
runpy.run_path(str(ROOT/'tools/sync_manifest.py'))
