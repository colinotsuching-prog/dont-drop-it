"""Refresh gameplay collision proxies from the Blender environment generators."""
from pathlib import Path
import json
root=Path(__file__).resolve().parents[1]
p=root/'src/shared/CollisionData.lua'
before=json.loads(p.read_text().split('[==[')[1].split(']==]')[0])
for name in ['Gym','Living Room','Supermarket']:
 data=json.loads((root/'art/reference'/(name.replace(' ','')+'-collision.json')).read_text())
 assert all(len(d['p'])==len(d['s'])==3 and min(d['s'])>0 for d in data)
 assert any(d['name']=='Ceiling' for d in data)
 assert any(d['name']=='Floor' and d['floor'] for d in data)
 before[name]=data
 print(name,len(data))
p.write_text('return game:GetService("HttpService"):JSONDecode([==['+json.dumps(before,separators=(',',':'))+']==])\n')
