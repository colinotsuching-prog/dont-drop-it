"""Build the user's real classroom reference as original, avatar-scaled Blender geometry."""
from pathlib import Path
import math,json,random,shutil
ROOT=Path(__file__).resolve().parents[1]
exec((ROOT/'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
from mathutils import Matrix
random.seed(319)
backup=OUT/'backups/classroom-before-reference';backup.mkdir(parents=True,exist_ok=True)
for name in ('Classroom.glb','Classroom-report.json','Classroom-preview.png'):
 if (OUT/name).exists() and not (backup/name).exists():shutil.copy2(OUT/name,backup/name)
palette={'plaster':'DAD7C9','ceiling':'DDD9CB','paper':'F6F2E5','board':'E8ECE6','frame':'9A9C92','carpet':'848578','oak':'CBA969','oakedge':'866B40','cabinet':'C9CBBC','teal':'3F6A5C','navy':'183546','metal':'626B6B','rubber':'242D2D','red':'BA4233','blue':'3678A3','yellow':'E2BD38','green':'4E8860','purple':'796B92','orange':'D38B36','wood':'B7975D','darkwood':'6F613F','glass':'CCDCE0','lightwarm':'FFF5DC','lightcool':'EAF7F4'}
COLORS.update(palette)
for name,h in palette.items():
 c=[int(h[i:i+2],16)/255 for i in (0,2,4)];mat=M.get(name)or bpy.data.materials.new(name);M[name]=mat;mat.diffuse_color=(*c,1);mat.use_nodes=True
 p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*[srgb(x)for x in c],1);p.inputs['Roughness'].default_value=.78 if name=='carpet' else .46
 if name in ('frame','metal'):p.inputs['Metallic'].default_value=.55;p.inputs['Roughness'].default_value=.3
 if name.startswith('light'):p.inputs['Emission Color'].default_value=(*[srgb(x)for x in c],1);p.inputs['Emission Strength'].default_value=1.8
objects=[];colliders=[];groups={};current='Classroom'
exec((ROOT/'tools/classroom_props.py').read_text())
def proxy(n,p,s,traverse=False,slide=False,floor=False):
 d={'name':n,'p':list(p),'s':list(s),'yaw':0,'floor':floor}
 if traverse:d['traverse']=True
 if slide:d['slide']=True
 colliders.append(d)
def bar(n,a,b,r=.065,mat='metal'):
 av,bv=Vector(v(a)),Vector(v(b));delta=bv-av;bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=r,depth=delta.length,location=(av+bv)/2);o=bpy.context.object;o.rotation_euler=delta.to_track_quat('Z','Y').to_euler();return finish(o,n,mat)

box('Floor',(0,-.35,0),(73,.7,85),'carpet',.02);proxy('Floor',(0,-.35,0),(73,.7,85),floor=True)
for n,p,s in [('Front teaching wall',(0,9,-42),(73,18,.7)),('Rear classroom wall',(0,9,42),(73,18,.7)),('Left classroom wall',(-36,9,0),(.7,18,84))]:
 box(n,p,s,'plaster',.02);proxy(n,p,s)
box('Ceiling',(0,18.25,0),(73,.5,85),'ceiling',.02);proxy('Ceiling',(0,18.25,0),(73,.5,85))
proxy('Right glazed wall',(36,9,0),(.6,18,84))
box('Right window sill wall',(36,2.7,0),(.7,5.4,84),'plaster',.02)
box('Right window head',(36,16.9,0),(.7,2.2,84),'plaster',.02)
for z in (-32,-12,8,28):
 box('Large classroom window',(36.05,10.6,z),(.06,10.2,18.8),'glass',0)
 for yy in (5.45,15.7):box('Window track',(35.7,yy,z),(.35,.18,19.3),'frame',.02)
 for zz in (z-9.5,z+9.5):box('Window mullion',(35.7,10.6,zz),(.35,10.4,.2),'frame',.02)
 for i in range(18):
  zz=z-8.9+i*1.04;box('Vertical blind slat',(35.37,10.65,zz),(.09,9.65,.96),'paper',.012,rz=.12 if i%6 else .30)
 box('Blind top rail',(35.4,15.7,z),(.28,.25,19.2),'paper',.02)
for x in (-35.5,35.5):box('Dark skirting',(x,.32,0),(.15,.64,83),'rubber',.01)
for z in (-41.5,41.5):box('Dark skirting',(0,.32,z),(72,.64,.15),'rubber',.01)
# Suspended ceiling grid and broad fluorescent panels.
for x in range(-36,37,6):box('Ceiling tee',(x,17.96,0),(.055,.08,84),'frame',0)
for z in range(-42,43,6):box('Ceiling cross tee',(0,17.96,z),(72,.08,.055),'frame',0)
for x in (-24,0,24):
 for z in (-28,-4,20):
  box('Fluorescent frame',(x,17.75,z),(8.6,.35,4.3),'frame',.045)
  box('Fluorescent diffuser',(x,17.52,z),(8.1,.12,3.8),'lightcool',.03)
  for dz in (-1.25,0,1.25):box('Diffuser rib',(x,17.44,z+dz),(7.9,.03,.06),'paper',0)
for x,z in [(-14,-14),(14,10),(-14,34)]:
 cyl('Ceiling speaker grille',(x,17.86,z),.5,.08,'frame',24)
 for dx in (-.25,0,.25):box('Speaker grille slit',(x+dx,17.8,z),(.04,.01,.65),'rubber',0)

def school_chair(x,z):
 box('Dark molded chair seat',(x,1.89,z),(2.31,.273,2.184),'navy',.22)
 box('Dark molded chair back',(x,2.94,z+.966),(2.31,1.68,.25),'navy',.22)
 proxy('Molded chair seat',(x,1.89,z),(2.31,.273,2.184),True)
 proxy('Chair back',(x,2.94,z+.966),(2.31,1.68,.25),True)
 for dx in (-.924,.924):
  bar('Chair tubular front leg',(x+dx,.1,z-.84),(x+dx,1.8,z-.64),.075)
  bar('Chair tubular back leg',(x+dx,.1,z+1.04),(x+dx,1.8,z+.71),.075)
  bar('Chair back support',(x+dx,1.8,z+.71),(x+dx,3.48,z+.94),.06)
  for dz in (-.84,1.04):ellipsoid('Chair rubber glide',(x+dx,.08,z+dz),(.1,.07,.12),'rubber')
 return (x,z)

desk_positions=[];chair_positions=[]
for ci,cx in enumerate((-23,0,23)):
 for row,z in enumerate((-23,-3,17)):
  for side in (-1,1):
   x=cx+side*2.72;desk_positions.append([x,z]);chair_positions.append(school_chair(x,z+6))
   box('Maple laminate desktop',(x,3.15,z),(5.04,.357,2.94),'oak',.14)
   box('Desk edge band',(x,2.96,z),(5.0,.09,2.90),'oakedge',.045)
   proxy('Maple rounded desk',(x,3.15,z),(5.04,.357,2.94),True,True)
   box('Student book tray',(x,2.62,z),(3.8,.12,2.1),'metal',.05)
   for dx in (-2.05,2.05):
    for dz in (-1.05,1.05):
     bar('Desk chrome leg',(x+dx,.1,z+dz),(x+dx,2.98,z+dz),.09)
     ellipsoid('Desk rubber foot',(x+dx,.08,z+dz),(.13,.08,.13),'rubber')
     proxy('Desk leg',(x+dx,1.5,z+dz),(.19,3,.19))
   # Low supply caddies and papers are decorative so they do not obstruct vault sweeps.
   color=('red','yellow','blue')[(ci+row)%3];bx=x+(.75 if side<0 else -.75);bz=z-.85
   box('Desk supply caddy base',(bx,3.43,bz),(1.15,.15,.78),color,.06)
   for dx in (-.55,.55):box('Caddy side',(bx+dx,3.67,bz),(.10,.48,.78),color,.025)
   for dz in (-.35,.35):box('Caddy end',(bx,3.67,bz+dz),(1.1,.48,.1),color,.025)
   box('Student paper',(x-.8,3.34,z+.3),(1.5,.015,1.1),'paper',.005)
   classroom_desk_props(x,z,ci,row,side)

# Wide teacher table sits forward of the whiteboard, with an unobstructed slide lane.
box('Teacher oak desktop',(0,3.15,-34),(8,.357,3.4),'oak',.14);proxy('Teacher desk top',(0,3.15,-34),(8,.357,3.4),True,True)
for x in (-3.3,3.3):
 for z in (-35.25,-32.75):bar('Teacher table leg',(x,.1,z),(x,2.98,z),.10);proxy('Teacher desk leg',(x,1.5,z),(.22,3,.22))
chair_positions.append(school_chair(-8,-34))
classroom_teacher_props()
box('Teacher pencil tray',(2.2,3.44,-34),(.7,.22,1.6),'blue',.05)

# Front whiteboard, screen and paper borders; all lettering is intentionally omitted.
box('Front whiteboard surround',(0,8.8,-41.45),(40,9.6,.35),'frame',.08)
box('Dry erase whiteboard',(0,8.8,-41.2),(39.3,8.9,.13),'board',.03)
box('Whiteboard marker ledge',(0,4.15,-40.95),(40,.2,.5),'frame',.03)
for x,z,col in [(-13,-40.93,'red'),(-10,-40.93,'blue'),(11,-40.93,'green')]:bar('Board marker',(x,4.35,z),(x+1.2,4.35,z),.05,col)
box('Projection screen casing',(1,13.8,-40.95),(13.8,.3,.4),'paper',.05)
box('Projection screen',(1,9.2,-40.85),(13.3,8.8,.10),'paper',.015)
for i in range(26):
 x=-25+i*2;box('Alphabet card',(x,15.7,-41.45),(1.8,1.45,.06),'paper',.01)
for x in (-25,25):
 box('Class bulletin board',(x,9.5,-41.35),(8.4,9.7,.23),'teal',.05)
 for row in range(3):
  for col in range(2):
   xx=x-2+col*4;yy=6.7+row*2.65
   box('Bulletin paper',(xx,yy,-41.15),(3.1,2.2,.04),'paper',.02)

# Left wall cabinets, counter and a dense strip of original student artwork.
for z in range(-30,32,7):
 box('Storage cabinet carcass',(-33.7,1.8,z),(4.0,3.6,6.8),'cabinet',.06);proxy('Fixed wall storage',(-33.7,1.8,z),(4,3.6,6.8))
 box('Cabinet worktop',(-33.6,3.75,z),(4.35,.3,7),'paper',.05)
 for dz in (-1.7,1.7):
  box('Cabinet door',(-31.63,1.85,z+dz),(.12,3.15,3.2),'cabinet',.035)
  bar('Cabinet handle',(-31.5,2.0,z+dz+.9),(-31.5,2.7,z+dz+.9),.035,'metal')
 for j in range(3):
  box('Counter classroom tray',(-33.1,4.05,z-2+j*2),(2.1,.35,1.6),('blue','yellow','green')[j],.06)
 for row in range(2):
  box('Student display paper',(-35.5,7.2+row*3.1,z),(.045,2.7,4.6),'paper',.025)
  for j in range(3):box('Student drawing shape',(-35.45,6.8+row*3.1+j*.37,z-1+j),(.025,.6,.8),('red','blue','yellow')[j],.03)
box('Long green display header',(-35.4,12.4,0),(.18,1.4,71),'teal',.03)
# Clock above the left-front wall.
o=cyl('Classroom clock rim',(-35.2,14.5,-25),1.05,.18,'rubber',40);o.rotation_euler.y=math.pi/2
o=cyl('Classroom clock face',(-35.04,14.5,-25),.95,.10,'paper',40);o.rotation_euler.y=math.pi/2
box('Clock minute hand',(-34.96,14.9,-25),(.06,.85,.05),'navy',.005)
box('Clock hour hand',(-34.95,14.5,-24.72),(.06,.05,.6),'navy',.005)

# Long cubby storage below the blinds, with colorful separate bins.
for z in range(-30,32,10):
 box('Cubbies back',(34,2.65,z),(.25,5.3,9.8),'oak',.04)
 for yy in (.2,1.9,3.6,5.3):box('Cubbies horizontal shelf',(33,yy,z),(2.5,.18,10),'oak',.025)
 for zz in (z-5,z,z+5):box('Cubbies divider',(33,2.65,zz),(2.5,5.3,.18),'oak',.025)
 proxy('Fixed cubby storage',(33,2.65,z),(2.5,5.3,10))
 for row in range(3):
  for col in range(2):
   zz=z-2.5+col*5;yy=.92+row*1.7;mat=('blue','green','yellow','red')[(row+col+z)%4]
   box('Colored resource bin',(32.9,yy,zz),(2.05,1.1,4.3),mat,.09)
   box('Bin label card',(31.82,yy,zz),(.04,.38,1.6),'paper',.02)
 for col in range(3):box('Top paper tray',(33,5.57,z-3+col*3),(2,.32,2.5),('red','orange','blue')[col],.05)

def bookcase(x,z,w=9):
 box('Bookcase back',(x,5,z),(w,10,.25),'oakedge',.04)
 for xx in (x-w/2,x+w/2):box('Bookcase upright',(xx,5,z+1),(.22,10,2.4),'oak',.03)
 proxy('Tall classroom bookcase',(x,5,z+1),(w,10,2.4))
 for yy in (.2,2.6,5,7.4,9.8):
  box('Bookcase shelf',(x,yy,z+1),(w,.2,2.4),'oak',.03)
  if yy<9:
   for j in range(10):
    xx=x-w/2+.6+j*(w-1.2)/10;h=1.2+random.random()*.8
    box('Reading book',(xx,yy+h/2+.12,z+1.1),(.48,h,1.5),('red','blue','paper','green','yellow','navy')[j%6],.025)
    box('Book spine stripe',(xx,yy+.5,z+1.88),(.37,.08,.025),'paper',0)
bookcase(28,-40,11);bookcase(-25,40,13)
# Rear low reading bench remains a real vault obstacle with clear space on both sides.
box('Reading bench cushion',(-12,1.9,31),(8,.6,3),'blue',.18);proxy('Bench seat',(-12,1.9,31),(8,.6,3),True)
for x in (-15,-9):box('Reading bench leg',(x,.8,31),(.35,1.6,2.3),'oakedge',.04);proxy('Bench leg',(x,.8,31),(.35,1.6,2.3))
box('Rear class display',(5,10,41.45),(28,9,.15),'teal',.06)
for x in (-3,5,13):
 box('Rear poster',(x,8.8,41.3),(5.8,4.7,.06),'paper',.02)
# Closed blue classroom door and exit marker.
box('Door frame',(32,6.5,41.25),(6.5,13,.35),'paper',.05)
box('Blue classroom door',(32,6.3,40.98),(5.7,12.4,.25),'blue',.05)
box('Door vision panel',(32,9.4,40.79),(2.6,3.8,.08),'glass',.02)
bar('Door handle',(33.8,5.3,40.7),(33.8,6.1,40.7),.065,'metal')
box('Exit sign',(32,14,41.0),(3.2,.95,.2),'green',.04)

for obj in objects:
 if obj.type=='MESH' and obj.data.vertices:
  center=sum((Vector(corner)for corner in obj.bound_box),Vector())/8;obj.data.transform(Matrix.Translation(-center));obj.matrix_world=obj.matrix_world@Matrix.Translation(center)
export('Classroom')
report=json.loads((OUT/'Classroom-report.json').read_text());report.update({'style':'Reference-inspired furnished elementary classroom','classroom_text':False,'school_supplies':PROP_COUNTS,'school_supply_layout':2,'source_units':'1 source unit = 1 Roblox stud','bounds':[73,18.5,85],'avatar_reference_height':5.6,'desk_top_height':3.3285,'chair_seat_top_height':2.0265,'desk_positions':desk_positions,'chair_positions':chair_positions,'orientation':'Whiteboard at negative Z; blinds and cubbies at positive X; storage and student art at negative X','reference':'User supplied classroom photograph; original reconstructed geometry and original wall graphics','vaultable':['All 18 student desks','All 19 chairs','Teacher table','Reading bench']});(OUT/'Classroom-report.json').write_text(json.dumps(report,indent=2))
for group in groups.values():group.hide_render=False;group.hide_viewport=False
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=20;scene.cycles.use_denoising=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.7,.8,.9,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.45
for x in (-24,0,24):
 for z in (-28,-4,20):
  bpy.ops.object.light_add(type='AREA',location=v((x,17.35,z)));o=bpy.context.object;o.data.energy=600;o.data.size=8;o.data.shape='RECTANGLE';o.data.size_y=4;o.data.color=(1,.96,.86)
bpy.ops.object.light_add(type='AREA',location=v((35,11,0)));o=bpy.context.object;o.data.energy=8000;o.data.size=40;o.rotation_euler=(Vector(v((0,4,0)))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=v((8,9,38)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((0,7,-19)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=20;scene.camera=cam
scene.render.resolution_x=1400;scene.render.resolution_y=900;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'Classroom-Reference-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Classroom-Reference.blend'));bpy.ops.render.render(write_still=True)
print('REFERENCE CLASSROOM COMPLETE',report['mesh_count'],sum(m['triangles']for m in report['meshes']),len(colliders),flush=True)
