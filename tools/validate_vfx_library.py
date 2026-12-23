"""Re-import FBX and inspect PNG alpha/frames using Blender's own importers."""
import bpy,bmesh,json,math
import numpy as np
from pathlib import Path
root=Path(__file__).resolve().parents[1];base=root/'art/vfx';manifest=json.loads((base/'asset-manifest.json').read_text());report={'meshes':[],'textures':[],'checks':0}
for row in manifest['meshes']:
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.fbx(filepath=str(base/row['fbx']))
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH'];assert len(meshes)==1
 o=meshes[0];o.data.calc_loop_triangles();tri=len(o.data.loop_triangles)
 assert tri==row['triangles'] and tri<1000 and len(o.data.uv_layers)>0
 assert all(math.isfinite(v) for vert in o.data.vertices for v in vert.co)
 bm=bmesh.new();bm.from_mesh(o.data);assert all(e.is_manifold for e in bm.edges);bm.free();report["checks"]+=1
 report['meshes'].append({'name':row['name'],'reimported_triangles':tri,'uv':True,'dimensions':list(o.dimensions)});report['checks']+=4
sheet=np.zeros((768,1024,4),dtype=np.float32);sheet[:,:,:3]=[.035,.045,.08];sheet[:,:,3]=1
for i,row in enumerate(manifest['textures']+manifest['icons']):
 path=root/'art'/row['file'];img=bpy.data.images.load(str(path),check_existing=False);w,h=img.size
 rgba=np.array(img.pixels[:],dtype=np.float32).reshape(h,w,4);alpha=rgba[:,:,3]
 assert (w,h)==tuple(row['size']) and alpha.min()==0 and alpha.max()>.1
 result={'name':row['name'],'size':[w,h],'alpha_min':float(alpha.min()),'alpha_max':float(alpha.max())}
 if row.get('frames',1)>1:
  n=row['flipbook_grid'];tw=w//n;th=h//n;tiles=[alpha[y*th:(y+1)*th,x*tw:(x+1)*tw] for y in range(n)for x in range(n)]
  assert len({t.tobytes()for t in tiles})==n*n, row['name']+' contains repeated animation frames'
  assert all(np.max(t[:4])==0 and np.max(t[-4:])==0 and np.max(t[:,:4])==0 and np.max(t[:,-4:])==0 for t in tiles);report['checks']+=1
  result['unique_frames']=len(tiles);report['checks']+=1
 # visual contact sheet on dark background; flipbooks shown at full tile resolution.
 if i<len(manifest["textures"]):
  if row.get('flipbook_grid',1)>1:
   n=row['flipbook_grid'];tw=w//n;th=h//n;tile=rgba[(n//2)*th:(n//2+1)*th,tw:2*tw,:]
  else:tile=rgba
  x=(i%8)*128;y=640-(i//8)*128;a=tile[:,:,3:4];sheet[y:y+128,x:x+128,:3]=tile[:,:,:3]*a+sheet[y:y+128,x:x+128,:3]*(1-a)
 else:
  x=((i-len(manifest["textures"]))%8)*128;y=256-((i-len(manifest["textures"]))//8)*128;a=rgba[:,:,3:4];sheet[y:y+128,x:x+128,:3]=rgba[:,:,:3]*a+sheet[y:y+128,x:x+128,:3]*(1-a)
 report['textures'].append(result);report['checks']+=2
im=bpy.data.images.new('VFX asset contact sheet',width=1024,height=768,alpha=True);im.pixels.foreach_set(sheet.ravel());im.file_format='PNG';im.filepath_raw=str(base/'previews/asset-contact-sheet.png');im.save()
report['passed']=True;(base/'validation.json').write_text(json.dumps(report,indent=2));print('VFX EXPORT CHECKS PASSED',report['checks'])
