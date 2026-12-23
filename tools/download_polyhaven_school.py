"""Download the selected CC0 school furniture from Poly Haven's public asset API."""
import hashlib,json,urllib.request
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
BASE=ROOT/'art/third_party/PolyHaven'
for asset in ('SchoolDesk_01','SchoolChair_01'):
 folder=BASE/asset
 info=json.loads((folder/'info.json').read_text());metadata=json.loads((folder/'files.json').read_text())
 entry=metadata['gltf']['1k']['gltf'];files={f'{asset}_1k.gltf':entry,**entry['include']};downloaded=[]
 for name,item in files.items():
  path=folder/name;path.parent.mkdir(parents=True,exist_ok=True)
  if not path.exists() or hashlib.md5(path.read_bytes()).hexdigest()!=item['md5']:
   request=urllib.request.Request(item['url'],headers={'User-Agent':'DontDrop-asset-research/1.0'})
   with urllib.request.urlopen(request,timeout=60) as response:blob=response.read()
   assert hashlib.md5(blob).hexdigest()==item['md5'],name
   path.write_bytes(blob)
  downloaded.append({'file':name,'url':item['url'],'bytes':path.stat().st_size,'md5':item['md5']})
 provenance={'asset':asset,'name':info['name'],'author':list(info['authors']),'source':f'https://polyhaven.com/a/{asset}','license':'CC0-1.0','license_url':'https://polyhaven.com/license','api_metadata':f'https://api.polyhaven.com/info/{asset}','download_metadata':f'https://api.polyhaven.com/files/{asset}','retrieved':'2026-11-30','resolution':'1K','official_polycount':info['polycount'],'official_dimensions_mm':info['dimensions'],'files':downloaded}
 (folder/'provenance.json').write_text(json.dumps(provenance,indent=2))
 print(asset,sum(i['bytes'] for i in downloaded),'bytes',len(downloaded),'verified files')
