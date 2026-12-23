"""Check the exact embedded collection used by CourtBalloonMeshes against Blender."""
import base64
import collections
import json
import math
from pathlib import Path
import re
import struct

root = Path(__file__).resolve().parents[1]
art = root / 'art/court-balloons'
src = root / 'src/shared/CourtBalloons'
manifest = json.loads((art / "manifest.json").read_text())
catalog = (root / "src/shared/CosmeticCatalog.lua").read_text()
tiers = re.findall(r'\{"(\w+)","([^"]+)","(\w+)",\d+,"\w+","\w+","(\w+)",',catalog)[:21]
assert len(set(key for key,*_ in tiers))==21
assert set(key for key,*_ in tiers)==set(manifest)=={p.stem for p in src.glob('*.lua')}
assert collections.Counter(tier for _,_,tier,_ in tiers)==dict(Common=3,Uncommon=3,Rare=4,Epic=4,Legendary=4,Mythic=3)
assert (art/'CourtCollection.blend').stat().st_size>100000
total=0
for key,label,tier,pattern in tiers:
    record=manifest[key]
    fbx=(art/record['fbx']).read_bytes()
    assert fbx.startswith(b'Kaydara FBX Binary')
    module=(src/(key+'.lua')).read_text()
    parts=re.findall(r'Name="(\w+)",Finish="(\w+)",Motion="(\w*)",Count=(\d+),Palette=\{(.+?)\},Data="(.+?)"',module)
    high=tier in {'Epic','Legendary','Mythic'}
    assert len(parts)==record['parts']==(2 if high else 1)
    assert key in (root/'src/client/BalloonSignature.lua').read_text() or not high
    assert record['motion']==parts[-1][2]
    assert parts[0][0]=='BalloonBody'
    vcount,tcount=0,0
    for name,finish,motion,count,palette,payload in parts:
        colors=palette.split(',')
        n=int(count)
        data=base64.b64decode(payload,validate=True)
        verts=list(struct.iter_unpack('<hhhbbb', data[:n*9]))
        triangles=list(struct.iter_unpack('<HHHB',data[n*9:]))
        assert len(verts)==n<6000 and 0<len(triangles)<6000
        edges=collections.Counter()
        for x,y,z,nx,ny,nz in verts:
            assert max(abs(x),abs(y),abs(z))<2.5*8192,(key,x,y,z)
            assert 125.9<math.sqrt(nx*nx+ny*ny+nz*nz)<128.1,(key,name,nx,ny,nz)
        for a,b,c,tag in triangles:
            assert a<n and b<n and c<n and tag%128<len(colors)
            for edge in ((a,b),(b,c),(c,a)):
                edges[edge]+=1
            p=verts[a]
            u=[verts[b][i]-p[i] for i in range(3)]
            v=[verts[c][i]-p[i] for i in range(3)]
            assert any(u[i]*v[i-1]!=v[i]*u[i-1] for i in range(3)),(key,a,b,c)
        assert all(value==1 and edges[b,a]==1 for (a,b),value in edges.items()),key
        vcount+=n;tcount+=len(triangles)
    assert vcount==record['vertices'] and tcount==record['triangles']
    total+=tcount
print(f'PASS {len(tiers)} FBX files, {total} packed triangles, valid winding, normals, palettes and six tiers')
