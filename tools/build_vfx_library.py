"""Blender-authored organic VFX meshes, transparent flipbooks and a matching icon kit."""
import bpy,math,json,random,struct
import numpy as np
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'art/vfx';SHARED=ROOT/'src/shared/VisualTextureData';SHARED.mkdir(exist_ok=True)
for d in('blender','meshes','textures','previews'): (OUT/d).mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
random.seed(121);manifest={'version':1,'authoring':'Original Blender Python geometry and texture baking; one generated smoke source','mesh_units':'1 Blender unit = 1 Roblox stud','mesh_forward':'local -Z after FBX import','textures':[],'meshes':[],'icons':[],'published_ids':{},'manual_import':'FBX and PNG cloud import needs asset:read, asset:write and approved art directory; no IDs invented.'}
# A compact palette/RLE payload reconstructs the exact optimized PNG locally.
def embedded(name,rgba):
 arr=np.asarray(np.clip(rgba,0,1)*255+.5,dtype=np.uint8);h,w,_=arr.shape
 # Pixels are exported top-to-bottom, matching EditableImage.WritePixelsBuffer.
 pixels=arr[::-1].reshape(-1,4);runs=[];last=None;count=0
 for p in pixels:
  key=bytes(p)
  if key==last and count<65535:count+=1
  else:
   if last is not None:runs.append(struct.pack('>H',count)+last)
   last=key;count=1
 if last is not None:runs.append(struct.pack('>H',count)+last)
 code='return {Width=%d,Height=%d,RLE="%s"}\n'%(w,h,b''.join(runs).hex())
 # Split long literals so Luau's constant limit is never approached.
 data=b''.join(runs).hex();chunks=[data[i:i+48000]for i in range(0,len(data),48000)]
 folder=SHARED/name;folder.mkdir(exist_ok=True)
 for i,s in enumerate(chunks):(folder/f'Chunk{i+1:03}.lua').write_text('return "'+s+'"\n')
 (folder/'init.lua').write_text('return {Width=%d,Height=%d,RLE=table.concat({'%(w,h)+','.join('require(script.Chunk%03d)'%(i+1)for i in range(len(chunks)))+'})}\n')
 return len(data)//2

def image(name,alpha,icon=False,rgb=None,grid=1):
 h,w=alpha.shape;rgba=np.ones((h,w,4),dtype=np.float32)
 if rgb is not None:rgba[:,:,:3]=rgb
 rgba[:,:,3]=np.clip(alpha,0,1)
 # Quantized alpha keeps the local texture payload small without hard clipping.
 rgba[:,:,3]=np.round(rgba[:,:,3]*31)/31
 img=bpy.data.images.new(name,width=w,height=h,alpha=True);img.pixels.foreach_set(rgba.ravel());img.file_format='PNG'
 path=(ROOT/'art/ui/icons'/f'{name}.png')if icon else OUT/'textures'/f'{name}.png'
 img.filepath_raw=str(path);img.save();img.pack()
 bytesize=embedded(name,rgba)
 entry={'name':name,'file':str(path.relative_to(ROOT/'art')),'size':[w,h],'alpha':True,'flipbook_grid':grid,'frames':grid*grid,'local_payload_bytes':bytesize}
 manifest['icons'if icon else'textures'].append(entry);return img

def field(n):
 y,x=np.mgrid[-1:1:complex(n),-1:1:complex(n)];return x,y
x,y=field(128);r=np.sqrt(x*x+y*y);a=np.arctan2(y,x)
image('Spark',np.exp(-((x/.038)**2+(y/.38)**2))*np.clip(1-r,0,1))
image('Star',np.maximum(np.exp(-((x/.055)**2+(y/.29)**2)),np.exp(-((y/.055)**2+(x/.29)**2)))*np.clip(1-r,0,1))
image('Flash',np.clip(np.exp(-r*r*40)+.55*np.exp(-((x/.014)**2+(y/.7)**2))+.55*np.exp(-((y/.014)**2+(x/.7)**2)),0,1)*np.clip(1-r,0,1))
image('Streak',np.exp(-(y/.44)**2)*np.maximum(0,1-x*x)**1.7*(.7+.3*np.sin(x*17+y*5)**2))
image('Wind',np.exp(-((y-.18*np.sin(x*3.3))/.26)**2)*np.maximum(0,1-x*x)**1.6)
image('Lightning',np.exp(-((y-.12*np.sin(x*19)-.07*np.sin(x*41))/.10)**2)*np.maximum(0,1-x*x))
image('Frost',np.clip(np.exp(-np.sin(a*3)**2*100)*np.exp(-((r-.3)/.3)**2)+.5*np.exp(-np.sin(a*3+.5)**2*180)*np.exp(-((r-.46)/.12)**2),0,1)*np.clip(1-r,0,1))
image('Confetti',((abs(x)<.25)&(abs(y)<.48)).astype(float))
image('Ring',np.exp(-((r-.78)/.023)**2))
# Original animated smoke, pressure wave and energy vortex fields baked in Blender.
# Each atlas has 16 independently evolved frames, not a repeated static tile.
for name in('SmokeFlipbook','ShockwaveFlipbook','AuraFlipbook','FireFlipbook'):
 tile=128;atlas=np.zeros((tile*4,tile*4),dtype=np.float32);x,y=field(tile);r=np.sqrt(x*x+y*y);theta=np.arctan2(y,x)
 for frame in range(16):
  t=frame/15;u=x+.08*np.sin(y*9-t*7);v=y+.09*np.cos(x*7+t*5)
  noise=(np.sin(u*9+v*4+t*4)+.5*np.sin(u*23-v*17-t*5)+.25*np.sin(u*51+v*39+t*9))/1.75
  if name=='SmokeFlipbook':
   radius=.18+.46*t;density=np.exp(-((u*1.02)**2+(v-.12*t)**2)/(radius**2));alpha=np.clip((density*(.63+.42*noise)-.08)*1.8,0,1)*(math.sin(math.pi*(.08+.89*t))**.6)
  elif name=='ShockwaveFlipbook':
   radius=.1+.72*t;edge=r-radius-.025*np.sin(theta*7+t*3)-.014*np.sin(theta*17);alpha=np.exp(-(edge/(.018+.035*t))**2)*(1-t)**.7*(.65+.35*np.sin(theta*13+t*9)**2)
  elif name=='AuraFlipbook':
   spiral=theta*3-r*14+t*8;alpha=np.exp(-np.sin(spiral)**2*25)*np.exp(-((r-(.28+.19*t))/.25)**2)*(.6+.4*noise)*math.sin(math.pi*(.08+.89*t))
  else:
   width=.22+.15*t;alpha=np.exp(-((u+.04*np.sin(v*17+t*9))/width)**2)*np.exp(-((v-.35*t)/(.23+.28*t))**2)*np.clip(.6+noise,0,1)*(1-t)**.45
  # PNG upper-left is frame zero. Blender image arrays have their origin below.
  row=3-frame//4;col=frame%4;atlas[row*tile:(row+1)*tile,col*tile:(col+1)*tile]=np.clip(alpha,0,1)*np.clip((.93-np.maximum(abs(x),abs(y)))/.08,0,1)
 image(name,atlas,grid=4)
# Separate animated silhouettes: inward wisps, growing frost and directional impact rays.
# The vortex uses 64 evolving frames; the other two use 16. All tiles have padding.
for name,grid in [('VortexFlipbook',8),('FrostBloomFlipbook',4),('ImpactFlipbook',4)]:
 tile=128;atlas=np.zeros((tile*grid,tile*grid),dtype=np.float32);x,y=field(tile);r=np.sqrt(x*x+y*y);theta=np.arctan2(y,x)
 for frame in range(grid*grid):
  t=frame/(grid*grid-1);noise=(np.sin(x*21+y*13+t*7)+.4*np.sin(x*47-y*31-t*11))/1.4
  envelope=np.sin(math.pi*(.025+.95*t))**.65
  if name=='VortexFlipbook':
   phase=theta*3+r*12-t*11+.24*noise
   arms=np.exp(-np.sin(phase)**2*24)*np.exp(-((r-(.55-.2*t))/.25)**2)
   wisps=np.exp(-np.sin(phase+.6)**2*8)*np.exp(-((r-.53)/.24)**2)*.28
   alpha=(arms+wisps)*np.clip(r/.14,0,1)*envelope*(.75+.25*noise)
  elif name=='FrostBloomFlipbook':
   growth=.12+.67*min(1,t/.4);angle=np.abs((theta+math.pi/6)%(math.pi/3)-math.pi/6)
   stem=np.exp(-(angle*r/.018)**2)
   branches=np.zeros_like(r)
   for fork in(.22,.37,.52):
    branches=np.maximum(branches,np.exp(-((angle*r-(r-fork)*.7)/.017)**2)*(r>fork)*(r<fork+.18))
   alpha=np.maximum(stem,branches*.8)*np.clip((growth-r)/.06,0,1)*np.clip(r/.12,0,1)*envelope
   alpha+=np.exp(-((r-growth)/.045)**2)*.22*envelope
   alpha*=.84+.16*np.cos(x*32+y*26+t*18)
  else:
   alpha=np.zeros_like(r);advance=.15+.67*(1-(1-t)**2)
   for ray in range(11):
    angle=ray*2*math.pi/11+.15*math.sin(ray*4.3);length=advance*(.65+.35*math.sin(ray*3.7)**2)
    along=x*math.cos(angle)+y*math.sin(angle);across=-x*math.sin(angle)+y*math.cos(angle)
    taper=np.clip(1-along/max(length,.01),0,1);width=.012+.045*taper
    alpha=np.maximum(alpha,np.exp(-(across/width)**2)*np.clip((along-.06)/.14,0,1)*taper*(along>0))
   alpha=(alpha*1.8+np.exp(-r*r/(.008+.025*t))*.6)*envelope
  row=grid-1-frame//grid;col=frame%grid;padding=np.clip((.93-np.maximum(abs(x),abs(y)))/.08,0,1)
  atlas[row*tile:(row+1)*tile,col*tile:(col+1)*tile]=np.clip(alpha,0,1)*padding
 image(name,atlas,grid=grid)
# Reduce the generated source in Blender; keep its untouched original beside it.
source=bpy.data.images.load(str(OUT/'textures/Wisp-Original.png'));source.scale(128,128);pixels=np.array(source.pixels[:],dtype=np.float32).reshape(128,128,4)
image('Wisp',pixels[:,:,3]*pixels[:,:,:3].mean(axis=2))
# Mesh ribbons use continuous variable-width strips and authored UV coordinates.
mat=bpy.data.materials.new('VFX pearl');mat.diffuse_color=(.8,.94,1,1);mat.use_nodes=True;bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.8,.94,1,1);bs.inputs['Roughness'].default_value=.25
meshdata={}
def ribbon(name,path,width,steps=72):
 verts=[];faces=[]
 for i in range(steps+1):
  t=i/steps;p=Vector(path(t));n=Vector(path(min(1,t+.002)))-Vector(path(max(0,t-.002)));side=n.cross(Vector((0,0,1)))
  if side.length<.01:side=n.cross(Vector((0,1,0)))
  side.normalize();w=width(t)*({"WindRibbon":2.2,"EnergyTendril":2.0,"CurvedStreak":2.0,"PressureWave":1.6,"ImpactPetal":2.5,"SpiralAura":2.0}.get(name,1))
  verts.extend([tuple(p-side*w*.5),tuple(p+side*w*.5)])
 for i in range(steps):faces.extend([(2*i,2*i+1,2*i+3),(2*i,2*i+3,2*i+2)])
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);me.materials.append(mat)
 uv=me.uv_layers.new(name='UVMap')
 for poly in me.polygons:
  for li in poly.loop_indices:
   vi=me.loops[li].vertex_index;uv.data[li].uv=(vi//2/steps,vi%2)
 for p in me.polygons:p.use_smooth=True
 bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
 solid=o.modifiers.new('Closed thin ribbon','SOLIDIFY');solid.thickness=.012;solid.offset=0;solid.use_rim=True
 bpy.ops.object.modifier_apply(modifier=solid.name);me=o.data
 bpy.ops.export_scene.fbx(filepath=str(OUT/'meshes'/f'{name}.fbx'),use_selection=True,object_types={'MESH'},axis_forward='-Z',axis_up='Y',apply_unit_scale=True,bake_anim=False,add_leaf_bones=False)
 bpy.ops.export_scene.gltf(filepath=str(OUT/'meshes'/f'{name}.glb'),export_format='GLB',use_selection=True,export_yup=True)
 # Store local Roblox XYZ coordinates, UVs and normals for the unpublished authoring path.
 me.calc_loop_triangles();data={'Vertices':[],'Faces':[],'UV':[]}
 lookup={}
 for tri in me.loop_triangles:
  for li in tri.loops:
   vi=me.loops[li].vertex_index;v=me.vertices[vi];uv=me.uv_layers.active.data[li].uv;n=v.normal
   key=(vi,round(uv.x,6),round(uv.y,6))
   if key not in lookup:
    lookup[key]=len(data['UV'])//2+1
    data['Vertices'].extend([round(v.co.x,5),round(v.co.z,5),round(-v.co.y,5),round(n.x,5),round(n.z,5),round(-n.y,5)])
    data['UV'].extend([float(uv.x),float(uv.y)])
   data['Faces'].append(lookup[key])
 meshdata[name]=data;manifest['meshes'].append({'name':name,'fbx':f'meshes/{name}.fbx','glb':f'meshes/{name}.glb','triangles':len(me.loop_triangles),'vertices':len(me.vertices),'uv':True,'watertight':True,'thickness':.012,'max_studs':max(o.dimensions),'collision':'disabled; cosmetic only'})
 return o
ribbon('WindRibbon',lambda t:(math.cos(t*math.pi*1.65)*2.3,math.sin(t*math.pi*1.65)*2.3,(t-.5)*.9),lambda t:.5*math.sin(math.pi*t)**.7+.002)
ribbon('EnergyTendril',lambda t:((t-.5)*6,.55*math.sin(t*8)+.22*math.sin(t*19),.3*math.cos(t*12)),lambda t:.38*math.sin(math.pi*t)**1.2+.002)
ribbon('CurvedStreak',lambda t:((t-.5)*5,.85*math.sin(t*math.pi),.2*math.sin(t*7)),lambda t:.24*math.sin(math.pi*t)**.55+.002)
ribbon('PressureWave',lambda t:((2.3+.1*math.sin(t*21))*math.cos(t*math.pi*1.9),(2.3+.1*math.sin(t*21))*math.sin(t*math.pi*1.9),.09*math.sin(t*18)),lambda t:.23*math.sin(math.pi*t)**.6+.002)
ribbon('ImpactPetal',lambda t:((t-.5)*4,.4*math.sin(t*math.pi),.15*math.sin(t*9)),lambda t:.7*math.sin(math.pi*t)**2*(1-t)+.002)
ribbon('SpiralAura',lambda t:(math.cos(t*math.pi*3)*1.9,math.sin(t*math.pi*3)*1.9,(t-.5)*3.3),lambda t:.3*math.sin(math.pi*t)**.7+.002,108)
(ROOT/'src/shared/VFXMeshData.lua').write_text('return game:GetService("HttpService"):JSONDecode([==['+json.dumps(meshdata,separators=(',',':'))+']==])\n')
# A small illustrated icon set rendered as editable native Blender geometry.
iconcol=bpy.data.collections.new('UI icons');bpy.context.scene.collection.children.link(iconcol)
allmeshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
for o in allmeshes:o.hide_render=True;o.hide_viewport=True
colors={'blue':(.23,.58,.82,1),'pink':(.94,.36,.57,1),'gold':(.98,.66,.15,1),'purple':(.48,.36,.77,1),'mint':(.3,.73,.57,1),'ink':(.14,.15,.25,1),'cream':(.95,.94,.89,1)};mats={}
for k,c in colors.items():m=bpy.data.materials.new('Icon '+k);m.diffuse_color=c;m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=c;p.inputs['Roughness'].default_value=.28;mats[k]=m
items=[]
def finish(o,color):o.data.materials.append(mats[color]);items.append(o);return o
def cube(p,s,color,bevel=.13):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p);o=bpy.context.object;o.dimensions=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);m=o.modifiers.new('Rounded silhouette','BEVEL');m.width=bevel;m.segments=4;o.modifiers.new('Normals','WEIGHTED_NORMAL');return finish(o,color)
def sphere(p,s,color):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=12,location=p);o=bpy.context.object;o.scale=s
 for f in o.data.polygons:f.use_smooth=True
 return finish(o,color)
def line(points,r,color):
 curve=bpy.data.curves.new('Rounded icon stroke','CURVE');curve.dimensions='3D';curve.bevel_depth=r;curve.bevel_resolution=3;s=curve.splines.new('BEZIER');s.bezier_points.add(len(points)-1)
 for b,p in zip(s.bezier_points,points):b.co=p;b.handle_left_type='AUTO';b.handle_right_type='AUTO'
 o=bpy.data.objects.new('Icon stroke',curve);bpy.context.collection.objects.link(o);return finish(o,color)
def disc(p,r,depth,color):
 bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=r,depth=depth,location=p,rotation=(math.pi/2,0,0));o=bpy.context.object;b=o.modifiers.new('Soft rim','BEVEL');b.width=.04;b.segments=3;return finish(o,color)
def symbol(points,color):
 me=bpy.data.meshes.new('Icon silhouette');verts=[(x,y,z)for y in(-.10,.10)for x,z in points];n=len(points);faces=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n)for i in range(n)];me.from_pydata(verts,[],faces);o=bpy.data.objects.new('Icon symbol',me);bpy.context.collection.objects.link(o);b=o.modifiers.new('Rounded edges','BEVEL');b.width=.07;b.segments=4;return finish(o,color)
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16;scene.cycles.use_denoising=True;scene.render.film_transparent=True;scene.render.resolution_x=128;scene.render.resolution_y=128;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX'
bpy.ops.object.camera_add(location=(0,-7,2));camera=bpy.context.object;camera.rotation_euler=(Vector((0,0,0))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';camera.data.ortho_scale=2.65;scene.camera=camera
for p,energy,size in[((-3,-4,6),450,4),((4,-2,2),240,3)]:bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.data.energy=energy;o.data.size=size;o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
for name in('Shop','Balloon','Inventory','Coin','Settings','Trophy','Play','Ability','Equip','Locked'):
 items=[]
 if name in('Shop','Inventory'):
  c='pink'if name=='Shop'else'blue';cube((0,0,-.13),(1.42,.45,1.53),c,.22);line([(-.45,0,.48),(-.4,0,1),(.4,0,1),(.45,0,.48)],.08,'ink')
  if name=='Inventory':cube((0,-.27,-.4),(1.09,.17,.64),'purple',.14);line([(-.4,-.38,-.15),(.4,-.38,-.15)],.027,'cream')
  else:line([(-.42,-.26,-.38),(0,-.3,-.48),(.42,-.26,-.38)],.035,'cream')
 elif name=='Balloon':
  sphere((0,0,.28),(.65,.42,.8),'pink');symbol([(-.12,-.45),(.12,-.45),(0,-.28)],'pink');line([(0,0,-.45),(-.12,0,-.7),(.12,0,-.99)],.025,'ink');sphere((-.23,-.36,.55),(.1,.02,.25),'cream')
 elif name=='Coin':
  disc((0,0,0),.84,.22,'gold');disc((0,-.13,0),.66,.02,'cream');disc((0,-.16,0),.57,.03,'gold');symbol([(-.07,.4),(.07,.4),(.07,-.4),(-.07,-.4)],'cream')
 elif name=='Settings':
  disc((0,0,0),.65,.26,'purple')
  for i in range(8):a=i*math.tau/8;o=cube((.68*math.sin(a),0,.68*math.cos(a)),(.34,.26,.42),'purple',.09);o.rotation_euler.y=a
  disc((0,-.16,0),.29,.04,'cream');disc((0,-.2,0),.17,.04,'ink')
 elif name=='Trophy':
  sphere((0,0,.35),(.55,.32,.55),'gold');cube((0,0,-.25),(.17,.2,.5),'gold',.05);cube((0,0,-.61),(1,.5,.25),'purple',.08)
  for side in(-1,1):line([(side*.43,0,.65),(side*.82,0,.55),(side*.72,0,.1),(side*.3,0,.06)],.08,'gold')
 elif name=='Play':symbol([(-.58,-.79),(.8,0),(-.58,.79)],'mint')
 elif name=='Ability':symbol([(.16,1),(-.7,-.07),(-.1,-.07),(-.3,-1),(.73,.24),(.12,.24)],'gold')
 elif name=='Equip':line([(-.78,0,-.05),(-.27,0,-.56),(.78,0,.67)],.16,'mint')
 elif name=='Locked':cube((0,0,-.25),(1.35,.4,1.1),'gold',.17);line([(-.43,0,.22),(-.4,0,.87),(.4,0,.87),(.43,0,.22)],.11,'ink');sphere((0,-.23,-.23),(.11,.025,.13),'ink');cube((0,-.24,-.4),(.09,.04,.19),'ink',.03)
 scene.render.filepath=str(ROOT/'art/ui/icons'/f'{name}.png');bpy.ops.render.render(write_still=True)
 rendered=bpy.data.images.load(scene.render.filepath,check_existing=False);rgba=np.array(rendered.pixels[:],dtype=np.float32).reshape(128,128,4);embedded(name,rgba)
 manifest['icons'].append({'name':name,'file':f'ui/icons/{name}.png','size':[128,128],'alpha':True,'source':'Original rounded Blender icon geometry'})
 collection=bpy.data.collections.new('Icon '+name);scene.collection.children.link(collection)
 for o in items:
  for c in list(o.users_collection):c.objects.unlink(o)
  collection.objects.link(o)
 collection.hide_render=True;collection.hide_viewport=True
# Library source retains editable objects, packed textures and generation script.
text=bpy.data.texts.new('build_vfx_library.py');text.write(Path(__file__).read_text())
scene.render.filepath=str(OUT/'previews/library.png');bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'blender/Arcade-VFX-Library.blend'))
(OUT/'asset-manifest.json').write_text(json.dumps(manifest,indent=2));print('VFX LIBRARY READY',len(manifest['meshes']),len(manifest['textures']),len(manifest['icons']),flush=True)
