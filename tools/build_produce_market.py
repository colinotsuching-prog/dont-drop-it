"""Original Blender produce market, reconstructed from the user's reference photo."""
from pathlib import Path
import math,json,random
ROOT=Path(__file__).resolve().parents[1]
exec((ROOT/'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
from mathutils import Matrix
random.seed(412)
palette={'plaster':'CAB78C','ceiling':'CFBA83','pine':'B38B52','pine_light':'C6A36B',
 'pine_dark':'705034','floorstone':'B3A68E','floorline':'A0937F','rack':'25292A',
 'steel':'9CA5A3','blackboard':'242C2C','paper':'F1E7CD','price':'DB4939',
 'redfruit':'B9392A','redlight':'D45638','greenfruit':'568335','greenlight':'7E9C47',
 'yellowfruit':'E5BE40','orangefruit':'DE882E','purplefruit':'57415F','leaf':'386B32',
 'leaflight':'678847','stem':'536337','producewood':'8C653C','glass':'BDCFCC',
 'lightwarm':'FFF0C9','carton':'B49360','whiteveg':'D8D5AE','watermelon':'3F6742'}
COLORS.update(palette)
for name,h in palette.items():
 c=[int(h[i:i+2],16)/255 for i in(0,2,4)];mat=M.get(name)or bpy.data.materials.new(name);M[name]=mat
 mat.diffuse_color=(*c,1);mat.use_nodes=True;p=mat.node_tree.nodes.get('Principled BSDF')
 p.inputs['Base Color'].default_value=(*[srgb(x)for x in c],1);p.inputs['Roughness'].default_value=.31 if name=='floorstone'else .5
 if name in ('steel','rack'):p.inputs['Metallic'].default_value=.65;p.inputs['Roughness'].default_value=.3
 if name=='lightwarm':p.inputs['Emission Color'].default_value=(1,.83,.57,1);p.inputs['Emission Strength'].default_value=2
objects=[];colliders=[];groups={};current='Supermarket'
font=bpy.data.fonts.load('/System/Library/Fonts/Supplemental/Arial Bold.ttf')
def label(n,p,body,size,mat='paper',rotation=(math.pi/2,0,0)):
 bpy.ops.object.text_add(location=v(p));o=bpy.context.object;o.data.body=body;o.data.font=font;o.data.align_x='CENTER';o.data.size=size;o.data.extrude=.001;o.data.resolution_u=2;o.rotation_euler=rotation;bpy.ops.object.convert(target='MESH');return finish(bpy.context.object,n,mat)
def proxy(n,p,s,traverse=False,floor=False):
 d={'name':n,'p':list(p),'s':list(s),'yaw':0,'floor':floor}
 if traverse:d['traverse']=True
 colliders.append(d)
def bar(n,a,b,r=.06,mat='rack'):
 av,bv=Vector(v(a)),Vector(v(b));delta=bv-av;bpy.ops.mesh.primitive_cylinder_add(vertices=8,radius=r,depth=delta.length,location=(av+bv)/2);o=bpy.context.object;o.rotation_euler=delta.to_track_quat('Z','Y').to_euler();return finish(o,n,mat)
# Mesh instances keep many individual fruits inexpensive to author and export.
fruit_templates={}
def fruit_blob(n,p,size,mat):
 if mat not in fruit_templates:
  bpy.ops.mesh.primitive_uv_sphere_add(segments=10,ring_count=6,radius=1)
  o=bpy.context.object;mesh=o.data;mesh.name='Produce form '+mat;mesh.materials.append(M[mat]);bpy.data.objects.remove(o,do_unlink=True)
  for poly in mesh.polygons:poly.use_smooth=True
  fruit_templates[mat]=mesh
 o=bpy.data.objects.new(n,fruit_templates[mat]);bpy.context.collection.objects.link(o);o.location=v(p);o.scale=(size[0],size[2],size[1]);objects.append(o);return o
def fruit(kind,x,y,z,scale=1):
 if kind in ('apple','orange','tomato','potato','onion'):
  color={'apple':'redfruit','orange':'orangefruit','tomato':'redlight','potato':'carton','onion':'whiteveg'}[kind]
  fruit_blob(kind,(x,y,z),(.35*scale,.31*scale,.34*scale),color)
  if kind in ('apple','tomato'):fruit_blob('Fruit stem',(x,y+.31*scale,z),(.045,.09,.045),'stem')
 elif kind in ('pepper','broccoli','lettuce'):
  color={'pepper':'yellowfruit','broccoli':'leaf','lettuce':'greenlight'}[kind]
  for j in range(3):
   a=j*math.tau/3;fruit_blob(kind+' lobe',(x+math.cos(a)*.16*scale,y,z+math.sin(a)*.16*scale),(.27*scale,.34*scale,.27*scale),color)
  fruit_blob('Vegetable stem',(x,y+.33*scale,z),(.05,.12,.05),'stem')
 elif kind=='cucumber':
  o=fruit_blob('Cucumber',(x,y,z),(.23*scale,.23*scale,.69*scale),'greenfruit');o.rotation_euler.z=random.uniform(-.16,.16)
 elif kind=='banana':
  # Curved bunch with tapered tips, built from a tiny polygon tube.
  for j in range(3):
   verts=[];faces=[]
   for k in range(7):
    t=k/6;xx=x+(t-.5)*1.05*scale;yy=y+math.sin(t*math.pi)*.19*scale;zz=z+(j-1)*.18*scale
    radius=(.035+.095*math.sin(t*math.pi))*scale
    for q in range(6):a=q*math.tau/6;verts.append(v((xx,yy+math.cos(a)*radius,zz+math.sin(a)*radius)))
   for k in range(6):
    for q in range(6):faces.append((k*6+q,(k+1)*6+q,(k+1)*6+(q+1)%6,k*6+(q+1)%6))
   faces.extend([tuple(range(5,-1,-1)),tuple(range(36,42))]);me=bpy.data.meshes.new('Banana mesh');me.from_pydata(verts,[],faces);me.materials.append(M['yellowfruit']);o=bpy.data.objects.new('Banana bunch',me);bpy.context.collection.objects.link(o);objects.append(o)
 elif kind=='corn':
  fruit_blob('Corn cob',(x,y,z),(.20*scale,.2*scale,.6*scale),'yellowfruit')
  for j in(-1,1):fruit_blob('Corn husk',(x+j*.19*scale,y-.06*scale,z-.05),(.13*scale,.18*scale,.64*scale),'leaflight')
 elif kind=='watermelon':fruit_blob('Watermelon',(x,y,z),(.62*scale,.48*scale,.78*scale),'watermelon')

box('Market floor',(0,-.35,0),(88,.7,84),'floorstone',.02);proxy('Floor',(0,-.35,0),(88,.7,84),floor=True)
for x in range(-44,45,11):box('Floor tile joint',(x,.008,0),(.018,.012,83),'floorline',0)
for z in range(-42,43,7):box('Floor tile joint',(0,.008,z),(87,.012,.018),'floorline',0)
for n,p,s in [('Rear market wall',(0,11,-42),(88,22,.6)),('Front market wall',(0,11,42),(88,22,.6)),('Left market wall',(-44,11,0),(.6,22,84)),('Right market wall',(44,11,0),(.6,22,84))]:box(n,p,s,'plaster',.02);proxy(n,p,s)
box('Market ceiling',(0,22.1,0),(88,.4,84),'ceiling',.01);proxy('Ceiling',(0,22.1,0),(88,.4,84))
# Oak crown beams, golden upper wall panels and high daylight windows.
for z in(-40,40):
 box('Perimeter timber beam',(0,18.9,z),(87,1.5,1.2),'pine',.07)
 box('Black perimeter light track',(0,17.7,z),(86,.14,.16),'rack',.02)
for x in(-42,42):box('Side timber beam',(x,18.9,0),(1.2,1.5,82),'pine',.07)
for z in range(-33,35,11):
 box('Clerestory window',(-43.6,15.5,z),(.07,4.4,9.4),'glass',.01)
 for zz in(z-4.8,z+4.8):box('Window mullion',(-43.45,15.5,zz),(.2,4.6,.15),'rack',.01)
for x in(-29,-10,10,29):
 box('Ceiling track',(x,19.9,0),(.15,.18,81),'rack',.02)
 for z in(-32,-12,8,28):
  bar('Light drop',(x,21.8,z),(x,19.2,z),.04)
  cyl('Spotlight housing',(x,18.9,z),.35,.65,'rack',12)
  cyl('Spotlight lens',(x,18.53,z),.29,.045,'lightwarm',12)
for z in(-32,-12,8,28):box('Track cross member',(0,19.6,z),(83,.12,.13),'rack',.015)

# Nine low wooden produce islands with visible slats, feet and inset bins.
kinds=['cucumber','tomato','broccoli','orange','apple','corn','pepper','banana','lettuce']
islands=[]
for row,z in enumerate((-22,2,26)):
 for col,x in enumerate((-25,0,25)):
  kind=kinds[row*3+col];islands.append({'position':[x,z],'produce':kind})
  box('Produce island dark core',(x,1.48,z),(11.7,2.65,7.7),'pine_dark',.06)
  for yy in(.48,1.16,1.84,2.52):
   for zz in(z-3.9,z+3.9):box('Crate horizontal slat',(x,yy,zz),(12,.60,.16),'pine'if(row+col)%2 else'pine_light',.025)
   for xx in(x-5.9,x+5.9):box('Crate end slat',(xx,yy,z),(.16,.60,7.7),'pine',.025)
  for xx in(x-5.4,x+5.4):
   for zz in(z-3.4,z+3.4):box('Crate corner upright',(xx,1.5,zz),(.30,2.95,.30),'pine_dark',.025)
  box('Produce tray',(x,2.95,z),(11.8,.18,7.7),'rack',.04)
  for xx in(x-5.9,x+5.9):box('Tray rim',(xx,3.16,z),(.15,.38,7.9),'pine_dark',.02)
  for zz in(z-3.9,z+3.9):box('Tray rim',(x,3.16,zz),(11.9,.38,.15),'pine_dark',.02)
  for dx in(-2,2):box('Produce divider',(x+dx,3.16,z),(.10,.38,7.7),'pine_light',.02)
  for i in range(9):
   for j in range(5):
    xx=x-5.15+i*1.28+random.uniform(-.12,.12);zz=z-3.0+j*1.45+random.uniform(-.12,.12)
    fruit(kind,xx,3.43,zz,.9 if kind=='watermelon'else 1)
  # Conservative visual top clears all produce, and all four sides are vaultable.
  proxy('Produce island',(x,1.98,z),(12,3.96,8),traverse=True)
  box('Blank produce price panel',(x,1.66,z+4.015),(8.8,1.55,.08),'blackboard',.035)
  label('Produce price',(x,1.16,z+4.075),('$1.49','$2.99','$1.69')[col],.92,'price',(math.pi/2,0,0))

# Stepped produce wall, black refrigerated bases, fruit in open wooden compartments.
for col,x in enumerate((-15,3,21)):
 box('Refrigerated produce base',(x,1.5,-38.2),(16,3,5.7),'rack',.05)
 proxy('Tall rear produce display',(x,4.2,-38.2),(16,8.4,5.7))
 box('Produce display backing',(x,5.6,-40.9),(16,7.8,.24),'rack',.025)
 for row in range(3):
  zz=-36.2-row*1.5;yy=3.2+row*1.55
  box('Stepped display shelf',(x,yy,zz),(15.8,.15,1.65),'pine_light',.02)
  box('Stepped shelf lip',(x,yy+.18,zz+.75),(15.9,.35,.08),'pine',.01)
  for j in range(13):fruit(('lettuce','broccoli','apple','orange')[(row+col)%4],x-7.1+j*1.18,yy+.43,zz,.95)
 box('Produce wall canopy',(x,9.9,-38.4),(16.2,.45,5.9),'pine',.035)
 box('Display strip light',(x,9.6,-38.2),(15.5,.06,.18),'lightwarm',.01)
# Glass-door drink fridge, with independent shelves and rows of bottles.
for x in(-37,-31):
 box('Drink fridge body',(x,5.5,-38),(5.5,11,5.3),'rack',.06);proxy('Tall drink fridge',(x,5.5,-38),(5.5,11,5.3))
 for yy in(1,3,5,7,9):
  box('Cold drinks shelf',(x,yy,-37.7),(5,.12,4.2),'steel',.02)
  for dx in(-1.65,-.55,.55,1.65):
   cyl('Juice bottle',(x+dx,yy+.64,-36.3),.22,1.1,('orangefruit','redfruit','yellowfruit','greenfruit')[int((dx+1.65)/1.1)%4],10)
   cyl('Juice cap',(x+dx,yy+1.25,-36.3),.12,.12,'paper',10)
 box('Fridge glass door',(x,5.6,-35.29),(5.15,10.6,.06),'glass',.01)
 bar('Fridge long handle',(x+2,3.7,-35.12),(x+2,7.2,-35.12),.07,'steel')
 box('Fridge light',(x-2.35,5.6,-35.4),(.07,10,.07),'lightwarm',.01)
# Right wall: bottles, juice shelves and warm timber graphics.
for z in(-23,-7,9):
 box('Juice wall backing',(41.8,4.3,z),(.3,8.5,14),'rack',.03)
 proxy('Tall juice shelving',(40.2,4.3,z),(3.7,8.6,14))
 for yy in(1.4,3.6,5.8):
  box('Wall drink shelf',(40,yy,z),(3.5,.18,14),'steel',.02)
  for j in range(11):
   zz=z-6+j*1.2;cyl('Wall juice bottle',(39.8,yy+.72,zz),.3,1.2,('orangefruit','redfruit','greenfruit')[j%3],10)
   cyl('Wall juice cap',(39.8,yy+1.4,zz),.15,.15,'paper',10)
 box('Wall shelf crown',(40.5,8.8,z),(4.2,.55,14.2),'pine',.035)
# Entry glazing and low checkout to finish the room beyond the produce aisles.
for x in(-25,0,25):
 box('Front glazed entry',(x,8.4,41.58),(21,15,.08),'glass',.01)
 for xx in(x-10.6,x+10.6):box('Entry mullion',(xx,8.4,41.3),(.25,15,.3),'rack',.02)
box('Checkout wood base',(-38,1.5,25),(6,3,10),'pine',.07)
box('Checkout black top',(-38,3.13,25),(6.2,.26,10.2),'rack',.05)
proxy('Checkout counter',(-38,1.63,25),(6.2,3.26,10.2),traverse=True)
box('Checkout conveyor',(-38,3.28,26),(4.7,.07,6),'blackboard',.04)
box('Checkout screen base',(-38,3.42,21.4),(1.6,.2,1),'steel',.04)
box('Checkout screen',(-38,4.4,21.4),(1.8,1.4,.18),'rack',.04)
# Hanging bold price signs reference the photograph without copied branding.
for x,z,name,price in [(-25,-15,'BANANAS','$1.49'),(0,-10,'FRESH PRODUCE','$2.99'),(25,-17,'APPLES','$1.99')]:
 for dx in(-3,3):bar('Sign suspension',(x+dx,19.5,z),(x+dx,13.4,z),.025,'steel')
 box('Hanging price sign',(x,11.5,z),(9,4.3,.13),'blackboard',.06)
 label('Hanging produce title',(x,12.35,z+.09),name,.55,'paper',(math.pi/2,0,0))
 label('Hanging price text',(x,10.15,z+.09),price,1.65,'price',(math.pi/2,0,0))
for obj in objects:
 if obj.type=='MESH' and obj.data.vertices:
  # Shared fruit meshes must remain untouched; move their center via object transform.
  if obj.data.users>1:obj.data=obj.data.copy()
  center=sum((Vector(corner)for corner in obj.bound_box),Vector())/8
  obj.data.transform(Matrix.Translation(-center));obj.matrix_world=obj.matrix_world@Matrix.Translation(center)
export('Supermarket')
report=json.loads((OUT/'Supermarket-report.json').read_text())
report.update({'style':'Reference-inspired warm produce market','bounds':[88,22.3,84],'avatar_reference_height':5.6,'produce_islands':islands,'produce_island_top':3.96,'original_geometry':True,'reference':'User supplied produce-market photograph; no copied photo textures or brands'})
(OUT/'Supermarket-report.json').write_text(json.dumps(report,indent=2))
for group in groups.values():group.hide_render=False;group.hide_viewport=False
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.7,.8,.9,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.5
for x in(-29,-10,10,29):
 for z in(-32,-12,8,28):
  bpy.ops.object.light_add(type='AREA',location=v((x,18.4,z)));o=bpy.context.object;o.data.energy=750;o.data.size=7;o.data.color=(1,.87,.67)
bpy.ops.object.light_add(type='AREA',location=v((-43,14,0)));o=bpy.context.object;o.data.energy=18000;o.data.shape='RECTANGLE';o.data.size=50;o.data.size_y=5;o.rotation_euler=(Vector(v((0,5,0)))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=v((17,9,39)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((-4,6,-24)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=22;scene.camera=cam
scene.render.resolution_x=1500;scene.render.resolution_y=1000;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=.35
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'Supermarket-Produce-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Supermarket-Produce.blend'));bpy.ops.render.render(write_still=True)
print('PRODUCE MARKET COMPLETE',report['mesh_count'],sum(m['triangles']for m in report['meshes']),len(colliders),flush=True)
