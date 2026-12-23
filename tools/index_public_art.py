"""Index approved assets. The corresponding DDI<Name> packages are imported
with Studio into ServerStorage.DontDropSources in the saved place.
"""
from pathlib import Path
import json
import hashlib

ROOT = Path(__file__).resolve().parents[1]
DIR = ROOT/'art/transfer'
assets = json.loads((DIR/'RobloxAssets.json').read_text())
manifest = json.loads((DIR/'manifest.json').read_text())
images, models = {}, {}
for asset in assets:
    name = asset['name']
    assert asset['state']=='Approved' and asset['assetId'].isdigit()
    src = ROOT/'art'/asset['f']
    assert src.is_file()
    if asset['typ']=='Image':
        images[name] = 'rbxassetid://' + asset['assetId']
        continue
    if name in manifest:
        assert hashlib.sha256(src.read_bytes()).hexdigest() == manifest[name]['fbxSHA256']
    rows = json.loads((DIR/(name+'.json')).read_text())
    if name == 'Balloons':
        rows = [dict(Name=k,SourceName=k,Center=r['center'],Size=r['size'],Color=[255]*3,
                     Surface=0,Triangles=r['triangles']) for k,r in rows.items()]
    index = {}
    for r in rows:
        assert 0 < r['Triangles'] <= 20000 and min(r['Size'])>0
        index[r['Name']]=[r['SourceName'], *[round(v,6) for v in (*r['Center'], *r['Size'])],
                          ''.join('%02x'%v for v in r['Color']),r.get('Material',r.get('Surface')),r['Triangles']]
    models[name] = index
assert sum(map(len, models.values())) == 394
assert len(images)==46
visual = ROOT/'src/shared/VisualAssets.lua'
flipbooks = visual.read_text().split(' Flipbooks=')[-1]
with visual.open('w') as f:
    f.write('-- Approved image IDs from tools/index_public_art.py. Keep local fallbacks.\n')
    f.write('return {BuildVersion="2026-12-15",Meshes={},Audio={},\n')
    for name in ('Icons','Textures'):
        f.write(' '+name+'={\n')
        for key,value in sorted(images.items()):
            if key == "MapLivingRoom":  # The old hosted still has stairs.
                continue
            if (key.startswith('Trail') or key=='BalloonPalette')==(name=='Textures'):
                f.write(f'  {key}="{value}",\n')
        f.write(' },\n')
    f.write(' Flipbooks='+flipbooks)
index = ROOT/'src/server/PublishedBounds.lua'
data=json.dumps(models,ensure_ascii=False,separators=(',',':'))
index.write_text('-- Source name, center, size, color, surface and triangles. See tools/index_public_art.py.\n'
                 'return game:GetService("HttpService"):JSONDecode([==['+data+']==])\n')
print(len(images),'images and',len(models),'models')
