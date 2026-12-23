"""Verify the Blender source, exported FBX/PNG files, and embedded Roblox payloads together."""
import bpy, bmesh, json, hashlib, re, base64
import numpy as np
from pathlib import Path
base=Path(__file__).resolve().parents[1]
root=base/'art/impact'
shared=base/'src/shared'
manifest=json.loads((root/'manifest.json').read_text())
meshdata=json.loads((shared/'ImpactMeshes.lua').read_text().split('[==[')[1].split(']==]')[0])
def digest(p):return hashlib.sha256(p.read_bytes()).hexdigest()
report={'blenderVersion':bpy.app.version_string,'animated':{},'meshes':{},'textures':{}}
bpy.ops.wm.open_mainfile(filepath=str(root/'Motion-Glass.blend'))
for sub in ('VortexFold','GaleCut','PressureCrown'):
    o=bpy.data.objects[sub]
    assert o.type=='MESH'
    poses=[]
    for f in (1,6,16):
        bpy.context.scene.frame_set(f)
        evaluated=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        poses.append(tuple(round(v,4) for v in evaluated.dimensions))
    assert len(set(poses))==3 and (sub=='GaleCut' or len(o.data.shape_keys.key_blocks)==3)
    report['animated'][sub]=poses
for name,row in manifest['textures'].items():
    p=root/row['file']
    assert digest(p)==row['sha256'] and bpy.data.images[name].packed_file
    img=bpy.data.images.load(str(p),check_existing=False)
    w,h=img.size
    assert w==row['width'] and h==row['height'] and w<=1024 and h<=1024
    rgba=np.empty((w*h*4,),dtype=np.float32)
    img.pixels.foreach_get(rgba)
    alpha=np.rint(rgba.reshape(h,w,4)[::-1,:,3]*255).astype('uint8')
    text=(shared/'ImpactTextures'/(name+'.lua')).read_text()
    assert f'local w,h={w},{h}' in text
    encoded=''.join(re.findall(r'"([A-Za-z0-9+/=]{100,})"',text))
    raw=bytearray()
    for a in base64.b64decode(encoded,validate=True):
        if a>127:raw.extend(bytes(a-127))
        else:raw.append(a*2+a//64)
    assert bytes(raw)==alpha.tobytes(),name
    assert np.max(alpha)>110
    g=row['grid']
    tiles=alpha.reshape(g,h//g,g,w//g).transpose((0,2,1,3)).reshape(g*g,h//g,w//g)
    assert len(set(t.tobytes() for t in tiles))==g*g
    if g!=1:
        assert w==h and g==4
        assert all(not (t[0].any() or t[-1].any() or t[:,0].any() or t[:,-1].any()) for t in tiles),name
        assert all(t.any() for t in tiles)
    report['textures'][name]={'width':w,'height':h,'distinctFrames':g*g,'exactAlpha':True,'packed':True}
assert len(report['textures'])==7 and len(meshdata)==len(manifest['meshes'])==7
for name,row in manifest['meshes'].items():
    p=root/row['file']
    assert digest(p)==row['sha256']
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(p))
    o,=[obj for obj in bpy.context.scene.objects if obj.type=='MESH']
    m=o.data
    m.calc_loop_triangles()
    assert len(m.loop_triangles)==row['triangles'] and row['triangles']<=400
    assert len(m.uv_layers) and all(t.area>1e-10 for t in m.loop_triangles)
    bm=bmesh.new()
    bm.from_mesh(m)
    assert all(e.is_manifold for e in bm.edges)
    bm.free()
    raw=meshdata[name]
    assert raw['Texture']==row['texture']
    vertices=np.array(raw['Vertices']).reshape((-1,6))
    points=vertices[:,:3]
    assert np.max(np.abs(np.linalg.norm(vertices[:,3:],axis=1)-1))<.0001
    assert len(raw['UV'])==2*len(points) and min(raw['UV'])>=0 and max(raw['UV'])<=1
    faces=np.array(raw['Faces']).reshape((-1,3))-1
    assert len(faces)==row['triangles'] and np.min(faces)==0 and np.max(faces)==len(points)-1
    p1,p2,p3=np.transpose(points[faces],(1,0,2))
    assert np.linalg.norm(np.cross(p2-p1,p3-p1),axis=1).min()>1e-10
    bounds=np.ptp(points,axis=0)
    assert np.allclose([o.dimensions.x,o.dimensions.z,o.dimensions.y],bounds,atol=2e-4),[o.dimensions,bounds]
    report['meshes'][name]={'triangles':len(faces),'dimensions':list(bounds),'manifold':True,'finiteUV':True}
report['passed']=True
(root/'validation.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS 7 FBX, 5 flipbooks (80 frames), 2 strips, 3 animated meshes and all Luau payloads')
