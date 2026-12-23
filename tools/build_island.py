"""Original Blender-authored outdoor courtyard for DON'T DROP.
Wood-plank paths, roofed camp stations and useful wall boards. Avatar reference: 5.6 studs.
"""
from pathlib import Path
SCRIPT=Path(__file__).with_name('build_art.py')
# Courtyard assets use slightly broader spatial batches than the detailed indoor maps.
source=SCRIPT.read_text().split("\nroom('Classroom')")[0]
source=source.replace('int(o.location.x//30), int(o.location.y//30)','int(o.location.x//50), int(o.location.y//50)')
exec(source)
from mathutils import Matrix
objects=[];colliders=[];current='Lobby'
PALETTE={'ground':'4D6543','grass':'76905C','rock':'687479','wood':'87664D','woodlight':'AD8761','darkwood':'503D32','roof':'983D45','rooflight':'B45153','frame':'628B92','display':'202B37','cream':'F3E4C7','lamp':'FFE2A0','leaf':'386650','leaflight':'507D58','purple':'8F78A4','gold':'DCAD5B'}
for n,h in PALETTE.items():
 COLORS[n]=h;c=[int(h[i:i+2],16)/255 for i in (0,2,4)];m=bpy.data.materials.new('Courtyard_'+n);m.diffuse_color=(*c,1);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*[srgb(x) for x in c],1);p.inputs['Roughness'].default_value=.76
 if n=='lamp':p.inputs['Emission Color'].default_value=(*c,1);p.inputs['Emission Strength'].default_value=2.5
 M[n]=m
 # The shared mesh importer uses the material name to recover the original colors.
 COLORS['Courtyard_'+n]=h

# One-segment bevels keep the handcrafted block silhouettes and triangle count light.
def block(n,p,s,mat='wood',bevel=.08,collide=False,rx=0,rz=0):
 o=box(n,p,s,mat,bevel,collide,rz)
 for mod in o.modifiers:
  if mod.type=='BEVEL':mod.segments=1
 if rx:o.rotation_euler.x=rx
 return o

def oval(n,p,rx,rz,h,mat,segments=48):
 o=cyl(n,p,1,h,mat,segments);o.scale=(rx,rz,1);bpy.context.view_layer.objects.active=o;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return o

def roof(name,x,z,w,d,eave=14.7,rise=3.2):
 # Invisible clearance envelope keeps the third-person camera out of the roof.
 colliders.append({'name':name+' roof envelope','p':[x,eave+rise/2,z],'s':[w+1,rise+.9,d+1],'yaw':0,'floor':False})
 slope=math.atan2(rise,d/2);length=math.hypot(d/2,rise)
 count=math.ceil(w/3.0);tile_width=w/count
 for side in (-1,1):
  for i in range(count):
   block(name+' roof plank',(x-w/2+(i+.5)*tile_width,eave+rise/2,z+side*d/4),(tile_width-.035,.42,length+.4),'rooflight' if i%4==0 else 'roof',.06,rx=side*slope)
  block(name+' eave beam',(x,eave-.18,z+side*d/2),(w+.5,.65,.65),'darkwood',.07)
 block(name+' ridge cap',(x,eave+rise+.16,z),(w+.7,.46,.65),'rooflight',.09)
 for xx in (x-w/2+.7,x+w/2-.7):
  for zz in (z-d/2+.7,z+d/2-.7):
   block(name+' timber post',(xx,eave/2,zz),(.9,eave,.9),'darkwood',.07,True)
   block(name+' post footing',(xx,.38,zz),(1.5,.76,1.5),'rock',.1)
   for yy in (2.4,eave-2):block(name+' post band',(xx,yy,zz),(1,.25,1),'woodlight',.035)
 # Sloped end trusses make the gable silhouette explicit.
 for xx in (x-w/2,x+w/2):
  for side in (-1,1):block(name+' gable beam',(xx,eave+rise/2-.18,z+side*d/4),(.7,.55,length),'woodlight',.035,rx=side*slope)

lights=[]
def lantern(x,y,z,hanging=True):
 block('Lantern warm pane',(x,y,z),(1.25,1.7,1.25),'lamp',.035)
 for yy in (y-.92,y+.92):block('Lantern cap',(x,yy,z),(1.55,.23,1.55),'darkwood',.06)
 for dx in (-.66,.66):
  for dz in (-.66,.66):block('Lantern corner',(x+dx,y,z+dz),(.13,1.8,.13),'darkwood',.015)
 if hanging:block('Lantern suspension',(x,y+2.1,z),(.10,2.3,.10),'darkwood',.015)
 else:block('Lantern post',(x,(y-.98)/2,z),(.5,y-.98,.5),'darkwood',.06,True)
 lights.append({'p':[x,y,z],'range':15,'brightness':1.25,'color':[255,222,162]})

def stud(n,p,s=.38,mat='woodlight'):
 block(n,p,(s,s,s*.38),mat,.035)

def rock(x,z,s=1):
 bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=1,location=v((x,2.5*s,z)));o=bpy.context.object;o.scale=(4*s,3.1*s,3.6*s);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);finish(o,'Faceted boundary rock','rock')

def tree(x,z,h):
 cyl('Pine trunk',(x,3,z),.65,6,'darkwood',8)
 for i in range(3):
  base=3.6+i*h*.21;hh=h*.49;radius=h*(.25-i*.043)
  bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=radius,radius2=.08,depth=hh,location=v((x,base+hh/2,z)));o=bpy.context.object;o.rotation_euler.z=i*.27;finish(o,'Low-poly pine tier','leaflight' if i==2 else 'leaf')
 colliders.append({'name':'Pine trunk','p':[x,3,z],'s':[1.3,6,1.3],'yaw':0,'floor':False})

# A safe, flat courtyard, not a floating-island silhouette. All play lanes stay at y=0.
block('Courtyard ground',(0,-.9,0),(134,1.8,106),'ground',.06,True)
# Plank main walk and the crosswalk serving the two roofed side stations.
for ix in range(18):
 x=-27.2+ix*3.2
 for iz in range(9):
  z=-39.5+iz*10
  block('Main plaza plank',(x,.045,z),(3.12,.09,9.91),'woodlight' if (ix+iz)%6==0 else 'wood',.02)
for side in (-1,1):
 for ix in range(9):
  x=side*(30.4+ix*3.2)
  for z in (-14,-4):block('Side station plank',(x,.045,z),(3.12,.09,9.91),'woodlight' if ix%4==0 else 'wood',.02)
for x in range(-40,41,4):
 for z in (-48,-53):block('Board approach plank',(x,.045,z),(3.92,.09,4.93),'woodlight' if x%12==0 else 'wood',.02)
# Inset stone edging and restrained grass margins frame the pathways.
for x in (-29,29):block('Walk stone border',(x,.08,2),(.6,.16,85),'rock',.04)
for z in (-19.4,1.4):
 for x in (-44,44):block('Crosswalk stone border',(x,.08,z),(29,.16,.6),'rock',.04)
for x in (-63.5,63.5):block('Perimeter grassy bank',(x,.55,0),(7,1.1,104),'grass',.2)
for z in (-51.5,50.5):block('Perimeter grassy bank',(0,.5,z),(125,1,5),'grass',.2)
# Simple collision boundaries are masked by low sculpted rocks and grass.
for x in (-66.5,66.5):colliders.append({'name':'Courtyard boundary','p':[x,5,0],'s':[1,10,106],'yaw':0,'floor':False})
for z in (-52.5,52.5):colliders.append({'name':'Courtyard boundary','p':[0,5,z],'s':[134,10,1],'yaw':0,'floor':False})
for x,z,s in [(-63,-46,1.5),(-65,-24,1.3),(-65,4,1.2),(-65,37,1.3),(63,-46,1.5),(65,-20,1.1),(65,10,1.3),(65,40,1.35),(-43,-55,1.1),(-8,-56,1.0),(8,-56,1.1),(43,-55,1.2),(-53,52,1),(-30,53,.8),(31,53,.8),(55,52,1)]:rock(x,z,s)
# A low, angular natural backdrop sits outside the safe floor bounds.
heights=[10,14,11,16,12,14,9,11,15,13,10,16,13,11,9]
verts=[];faces=[]
for i,h in enumerate(heights):
 x=-70+i*10;z=-57-(i%3)*.55
 verts.extend([v((x,-1,z)),v((x,h,z)),v((x,h+1,-67)),v((x,-1,-67))])
for i in range(len(heights)-1):
 a=i*4;b=a+4
 faces.extend([(a,b,b+1),(a,b+1,a+1),(a+1,b+1,b+2),(a+1,b+2,a+2),(a+2,b+2,b+3,a+3),(a+3,b+3,b,a)])
faces.extend([(3,0,1,2),(56,59,58,57)])
mesh=bpy.data.meshes.new('Faceted rock backdrop');mesh.from_pydata(verts,[],faces);mesh.update();o=bpy.data.objects.new('Faceted rock backdrop',mesh);bpy.context.collection.objects.link(o);finish(o,'Faceted rock backdrop','rock')
for x,z,h in [(-58,-39,25),(58,-39,24),(-60,24,22),(60,27,24),(-45,46,20),(46,46,22),(-8,-59,25),(9,-59,23)]:tree(x,z,h)

# One centered leaderboard pavilion. Maps are selected through the screen UI.
roof('Boards pavilion',0,-49,42,13,16.5,2.8)
for x,label in ((0,'LEADERBOARD'),):
 block('Board timber backing',(x,7,-51.7),(27.4,10.8,.6),'darkwood',.12,True)
 for xx in (x-13.1,x+13.1):block('Board colored frame',(xx,7,-51.31),(.4,10.6,.16),'frame',.035)
 for yy in (1.9,12.1):block('Board colored frame',(x,yy,-51.31),(26.6,.4,.16),'frame',.035)
 block('Board display inset',(x,7,-51.4),(25.8,9.8,.1),'display',.025)
 # The colored frame surrounds rather than covers the agreed front plane.
 for xx in (x-13.2,x+13.2):
  for yy in (2.0,7.0,12.0):stud('Board frame stud',(xx,yy,-51.25),.42,'woodlight')
 text('Display heading',(x,12.55,-51.23),label,1.05,'cream')
for x in (-11,11):block('Leaderboard support foot',(x,.8,-51.7),(.65,1.6,.65),'darkwood',.05)
block('Central title board',(0,14.8,-51.5),(20.5,2.1,.6),'darkwood',.12)
text('Courtyard title',(0,14.2,-51.16),"DON'T DROP!",1.65,'cream')
for x in (-17,17):lantern(x,13.8,-43.1)

# Side pavilions provide obvious destination silhouettes without narrowing the path.
roof('Abilities pavilion',-43,-9,27,21,14.7,3.2)
roof('Balloon seller pavilion',43,-9,27,21,14.7,3.2)
for x in (-55,-31,31,55):lantern(x,10.7,1)

def station(x,z,label,accent,facing=1):
 first,first_collider=len(objects),len(colliders)
 block('Station timber base',(x,.65,z),(10,1.3,3.5),'darkwood',.15,True)
 block('Station sign backing',(x,4.35,z-.65),(10.6,6.4,.7),'wood',.12,True)
 block('Station color panel',(x,4.35,z-.23),(9.7,5.5,.16),accent,.07)
 block('Station header',(x,7.95,z-.55),(12.7,1.8,.8),'darkwood',.12)
 text('Station name',(x,7.52,z-.09),label,1.05,'cream')
 text('Station approach hint',(x,1.95,z-.06),'PRESS E',.7,'cream')
 for xx in (x-4.9,x+4.9):
  for yy in (2.2,4.3,6.4):stud('Station corner stud',(xx,yy,z-.09),.38,'woodlight')
 if label=='ABILITIES':
  text('Ability panel icon',(x,3.9,z-.07),'?',2.1,'cream')
 elif label=='SHOP':
  for dx,col in ((-2.3,'rooflight'),(0,'gold'),(2.3,'frame')):
   ellipsoid('Shop balloon sample',(x+dx,4.8,z+.05),(.62,.82,.3),col)
   block('Balloon string',(x+dx,3.7,z+.07),(.035,1,.035),'cream',0)
 else:
  for yy in (3.5,4.6,5.7):
   block('Quest check mark',(x-2.8,yy,z-.07),(.5,.5,.05),'gold',.04)
   block('Quest checklist line',(x+.4,yy,z-.07),(4.3,.14,.05),'cream',.02)
 if facing<0:
  center=Vector(v((x,0,z)));transform=Matrix.Translation(center) @ Matrix.Rotation(math.pi,4,'Z') @ Matrix.Translation(-center)
  for o in objects[first:]:o.matrix_world=transform @ o.matrix_world
  for c in colliders[first_collider:]:c['p'][0]=2*x-c['p'][0];c['p'][2]=2*z-c['p'][2];c['yaw']=c.get('yaw',0)-math.pi
station(-37,-6,'ABILITIES','purple')
station(-31,23,'QUESTS','grass',-1)
roof('Quest shelter',-31,25,16,9,12.5,2)
lantern(-31,8.8,20.5)

# Modest seating beside, never across, the entirely open central walk.
for x in (-21,21):
 for dx in (-3,3):block('Bench stone foot',(x+dx,.85,31),(.8,1.7,2.3),'rock',.09,True)
 for dz in (-.75,0,.75):block('Bench timber seat',(x,1.85,31+dz),(8,.3,.68),'woodlight',.06)
 colliders.append({'name':'Bench seat','p':[x,1.85,31],'s':[8,.3,2.2],'yaw':0,'floor':False})
 for yy in (2.8,3.5):block('Bench back plank',(x,yy,32.05),(8,.5,.25),'wood',.06)
 colliders.append({'name':'Bench back','p':[x,3.15,32.05],'s':[8,1.2,.25],'yaw':0,'floor':False})
for x in (-19,19):lantern(x,4.5,39,False)
# One string of pennants adds classic camp color above the board approach.
tube('Pennant cord',[(-30,18,-30),(0,16.7,-30),(30,18,-30)],.035,'darkwood')
for i in range(11):
 x=-27+i*5.4;y=16.7+1.3*(x/30)**2
 vv=[v((xx,yy,zz)) for zz in (-30.025,-29.975) for xx,yy in ((x-1.1,y),(x+1.1,y),(x,y-2))]
 mesh=bpy.data.meshes.new('Camp pennant');mesh.from_pydata(vv,[],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)]);mesh.update();o=bpy.data.objects.new('Camp pennant',mesh);bpy.context.collection.objects.link(o);finish(o,'Camp pennant',['rooflight','gold','frame','purple'][i%4])

export('Lobby')
report_path=OUT/'Lobby-report.json';report=json.loads(report_path.read_text())
report.update({'avatar_reference_height':5.6,'style':'Woodland camp courtyard: plank plaza, roofed timber stations, square lanterns and peripheral low-poly trees','no_foliage':False,'light_fixtures':[fixture['p'] for fixture in lights],'light_fixture_details':lights,'interaction_points':{'Roll':[-37,4.7,-4],'BalloonVendor':[37,3.02,-6],'Quests':[-31,4.7,21],'Leaderboard':[0,3,-47]},'display_surfaces':{'Leaderboard':{'center':[0,7,-51.28],'size':[25.8,9.8],'facing':'+Z','background_rgb':[32,43,55]}}})
report['mesh_triangles']=sum(p['triangles'] for p in report['meshes']);report_path.write_text(json.dumps(report,indent=2))
assert report['mesh_triangles']<100000 and report['mesh_count']<120,(report['mesh_count'],report['mesh_triangles'])
# Render the actual authored geometry before the Roblox import stage.
for c in groups.values():c.hide_render=False;c.hide_viewport=False
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=64;scene.cycles.use_denoising=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.38,.60,.90,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.72
bpy.ops.object.light_add(type='SUN',location=(0,0,80));sun=bpy.context.object;sun.rotation_euler=(.48,-.56,-.50);sun.data.energy=2.8;sun.data.color=(1,.91,.80);sun.data.angle=.09
bpy.ops.object.light_add(type='AREA',location=v((15,60,35)));light=bpy.context.object;light.data.energy=16000;light.data.size=45
for fixture in lights:
 bpy.ops.object.light_add(type='POINT',location=v(fixture['p']));light=bpy.context.object;light.data.energy=80;light.data.color=(1,.72,.37);light.data.shadow_soft_size=.6
bpy.ops.object.camera_add(location=v((91,82,118)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((0,4,-5)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=170;scene.camera=cam
scene.render.resolution_x=1700;scene.render.resolution_y=1200;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.film_transparent=False;scene.view_settings.view_transform='AgX';scene.render.filepath=str(OUT/'Courtyard-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'DontDrop-Courtyard.blend'));bpy.ops.render.render(write_still=True)
# A second view near avatar height shows the central sightline and usable paths.
cam.location=v((0,8,37));cam.rotation_euler=(Vector(v((0,8,-42)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='PERSP';cam.data.lens=20;scene.render.resolution_x=1600;scene.render.resolution_y=1000;scene.render.filepath=str(OUT/'Courtyard-player-view.png');bpy.ops.render.render(write_still=True)
print('COURTYARD COMPLETE',report['mesh_count'],report['mesh_triangles'],flush=True)
