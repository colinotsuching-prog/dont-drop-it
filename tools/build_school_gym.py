"""Original school gym reconstructed in Blender from the supplied photograph."""
from pathlib import Path
import math,json,random
ROOT=Path(__file__).resolve().parents[1]
exec((ROOT/'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
from mathutils import Matrix
random.seed(89)
palette={'maple':'DDB67B','maplelight':'E6C18B','mapledark':'CCA36B','navycourt':'193D63','seatblue':'244C7B','padblue':'28618A','wallwhite':'E7E7DF','roofwhite':'C9D0CE','roofdark':'868F8C','railmetal':'596469','aluminium':'A5AFB3','netblack':'2B3033','netwhite':'E7E6D9','courtwhite':'F4EDDC','rimorange':'D66427','glass':'C3D6D9','lightcool':'F2F9FF','doorwood':'C4A448','scoreblack':'172837','scoregold':'F1D565','linetone':'9E7C4D'}
COLORS.update(palette)
for name,h in palette.items():
 c=[int(h[i:i+2],16)/255 for i in(0,2,4)];m=bpy.data.materials.new(name);M[name]=m;m.diffuse_color=(*c,1);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*[srgb(x)for x in c],1);p.inputs['Roughness'].default_value=.24 if name.startswith('maple')or name=='navycourt'else .47
 if name in('roofwhite','railmetal','aluminium'):p.inputs['Metallic'].default_value=.6
 if name=='glass':p.inputs['Alpha'].default_value=.23;m.surface_render_method='DITHERED'
 if name=='lightcool':p.inputs['Emission Color'].default_value=(.85,.93,1,1);p.inputs['Emission Strength'].default_value=3
objects=[];colliders=[];groups={};current='Gym'
# Direct mesh authoring avoids context-dependent operators for repeated architecture.
def geom(n,verts,faces,mat):
 me=bpy.data.meshes.new(n);me.from_pydata(verts,[],faces);me.update();o=bpy.data.objects.new(n,me);bpy.context.collection.objects.link(o);return finish(o,n,mat)
def box(n,p,s,mat='wallwhite',bevel=0):
 verts=[(sx*s[0]/2,sz*s[2]/2,sy*s[1]/2)for sx,sz,sy in[(-1,-1,-1),(-1,-1,1),(-1,1,-1),(-1,1,1),(1,-1,-1),(1,-1,1),(1,1,-1),(1,1,1)]]
 o=geom(n,verts,[tuple(reversed(f))for f in [(0,4,6,2),(1,3,7,5),(0,1,5,4),(2,6,7,3),(0,2,3,1),(4,5,7,6)]],mat);o.location=v(p)
 if bevel:
  b=o.modifiers.new('Soft edges','BEVEL');b.width=min(bevel,min(s)*.25);b.segments=2;o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
 return o
def proxy(n,p,s,traverse=False,floor=False):
 d={'name':n,'p':list(p),'s':list(s),'yaw':0,'floor':floor}
 if traverse:d['traverse']=True
 colliders.append(d)
def bar(n,a,b,r=.06,mat='railmetal',sides=8):
 av,bv=Vector(v(a)),Vector(v(b));delta=bv-av;verts=[]
 for z in(-delta.length/2,delta.length/2):
  for k in range(sides):t=k*math.tau/sides;verts.append((r*math.cos(t),r*math.sin(t),z))
 faces=[tuple(range(sides-1,-1,-1)),tuple(range(sides,2*sides))]+[(i,(i+1)%sides,(i+1)%sides+sides,i+sides)for i in range(sides)]
 o=geom(n,verts,faces,mat);o.location=(av+bv)/2;o.rotation_euler=delta.to_track_quat('Z','Y').to_euler();return o
def arc(n,center,r,start=0,end=math.tau,width=.13,mat='navycourt',steps=80):
 verts=[];faces=[];cx,y,cz=center
 for k in range(steps+1):
  a=start+(end-start)*k/steps
  for radius in(r-width/2,r+width/2):verts.append(v((cx+math.cos(a)*radius,y,cz+math.sin(a)*radius)))
 for k in range(steps):faces.append((2*k+2,2*k+3,2*k+1,2*k))
 return geom(n,verts,faces,mat)
def label(n,p,body,size,mat='courtwhite',rotation=(math.pi/2,0,0)):
 bpy.ops.object.text_add(location=v(p));o=bpy.context.object;o.data.body=body;o.data.align_x='CENTER';o.data.size=size;o.data.extrude=.002;o.data.resolution_u=2;o.rotation_euler=rotation;bpy.ops.object.convert(target='MESH');return finish(bpy.context.object,n,mat)
# Full-height enclosed school gym; clear center court and two side bleacher banks.
box('Floor foundation',(0,-.36,0),(112,.7,100),'mapledark');proxy('Floor',(0,-.36,0),(112,.7,100),floor=True)
for j in range(100):
 z=-49.5+j
 for k in range(7):
  x=-48+k*16
  box('Individual maple plank',(x,.003,z),(15.975,.018,.985),random.choice(['maple','maple','maplelight','mapledark']))
# Dark blue perimeter paint and regulation-inspired basketball lines.
for z in(-29.7,29.7):box('Navy court sideline band',(0,.022,z),(103,.022,2.8),'navycourt')
for x in(-50.2,50.2):box('Navy court baseline band',(x,.024,0),(2.8,.024,62),'navycourt')
for z in(-28.05,28.05):box('White sideline',(0,.041,z),(97.6,.012,.14),'courtwhite')
for x in(-48.6,48.6):box('White baseline',(x,.041,0),(.14,.012,56.2),'courtwhite')
box('Half court line',(0,.042,0),(.13,.012,56),'navycourt');arc('Center circle',(0,.048,0),6)
# Original geometric center crest, rather than copied school branding.
verts=[v((0,.052,-4.3)),v((3.9,.052,0)),v((0,.052,4.3)),v((-3.9,.052,0))];geom('Center diamond crest',verts,[(3,2,1,0)],'navycourt');arc('Center crest ring',(0,.057,0),2.4,width=.18,mat='courtwhite')
for side in(-1,1):
 x=side*40.2
 box('Painted key',(x,.029,0),(16.6,.016,14),'mapledark')
 for z in(-7,7):box('Key border',(x,.044,z),(16.6,.012,.13),'navycourt')
 box('Free throw line',(side*31.9,.045,0),(.13,.012,14),'navycourt')
 arc('Free throw circle',(side*31.9,.048,0),7,width=.13)
 # Three-point arcs bow toward midcourt.
 arc('Three point arc',(side*43,.049,0),20.2,(-math.pi/2 if side<0 else math.pi/2),(math.pi/2 if side<0 else math.pi*1.5),.14)
 for zz in(-20.2,20.2):box('Corner three line',(side*45.8,.046,zz),(5.7,.012,.14),'navycourt')
 for zz in(-8.1,8.1):
  for xx in(35,38,41,44):box('Lane tick',(side*xx,.05,zz),(.15,.01,1.1),'navycourt')
# Padded lower walls, painted masonry above and high clerestory windows.
for n,p,s in [('West wall',(-56,17.5,0),(.6,35,100)),('East wall',(56,17.5,0),(.6,35,100)),('North wall',(0,17.5,-50),(112,35,.6)),('South wall',(0,17.5,50),(112,35,.6))]:box(n,p,s,'wallwhite');proxy(n,p,s)
box('Corrugated roof',(0,35.15,0),(112,.3,100),'roofdark');proxy('Ceiling',(0,35.15,0),(112,.3,100))
for side in(-1,1):
 for z in range(-46,47,4):
  if abs(z-26)<5:continue
  box('Blue padded wall panel',(side*55.5,4.5,z),(.4,8.6,3.75),'padblue',.08)
 box('Wall navy stripe',(side*55.55,11,0),(.06,2,99),'navycourt')
 for z in(-33,-13,7,27):
  box('High frosted window',(side*55.55,26,z),(.08,5,13),'glass')
  for yy in(23.4,28.6):box('Window frame',(side*55.35,yy,z),(.22,.18,13.4),'aluminium')
  for zz in(z-6.6,z,z+6.6):box('Window frame',(side*55.35,26,zz),(.22,5.4,.16),'aluminium')
 # Gold double gym doors, pushbars and frames.
 box('Exit frame',(side*55.45,4.1,26),(.3,8.2,7.5),'navycourt')
 for z in(24.2,27.8):
  box('Double exit door',(side*55.22,3.9,z),(.15,7.7,3.3),'doorwood')
  box('Door wired glass',(side*55.1,5.5,z),(.06,2.5,1.3),'glass')
  bar('Door pushbar',(side*55,3.7,z-1.25),(side*55,3.7,z+1.25),.06,'aluminium')
for z in(-49.6,49.6):
 box('Bleacher wall stripe',(0,11,z),(111,2,.08),'navycourt')
 for x in range(-50,51,4):box('End wall padding',(x,4.5,z),(3.75,8.6,.3),'padblue',.06)
# Retractable bleachers, eight-foot sections split by three walkable aisles.
for side in(-1,1):
 for tier in range(6):
  z=side*(35.6+tier*2.15);level=(tier+1)*.52
  box('Aluminium bleacher tread',(0,level-.09,z),(96,.18,2.16),'aluminium')
  proxy('Bleacher terrace',(0,level-.15,z),(96,.3,2.16),floor=True)
  for x in(-43,-34,-25,-12,-3,6,19,28,37):
   box('Blue bleacher seat',(x,level+.48,z+side*.35),(8.4,.24,1.25),'seatblue',.08)
   proxy('Bleacher bench',(x,level+.3,z+side*.35),(8.4,.6,1.25),traverse=True)
   for xx in(x-3,x+3):bar('Seat bracket',(xx,level,z+side*.35),(xx,level+.36,z+side*.35),.08,'railmetal')
  # Short rise steps in every aisle, allowing walking without normal jumps.
  for x in(-18,12,44):
   box('Aisle half step',(x,level-.26,z-side*.72),(3.1,.18,.7),'aluminium')
   proxy('Bleacher aisle step',(x,level-.35,z-side*.72),(3.1,.18,.7),floor=True)
 for x in(-19.9,10.1,46):
  for tier in(0,2,4):
   z=side*(35.6+tier*2.15);level=(tier+1)*.52
   bar('Bleacher handrail post',(x,level,z),(x,level+2.5,z),.08)
  bar('Bleacher diagonal handrail',(x,3.02,side*35.6),(x,5.1,side*44.2),.09)
 # Open safety railing behind the last row; never blocks access aisles.
 for x in range(-48,49,8):bar('Rear guardrail post',(x,3.12,side*48),(x,6,side*48),.08)
 for y in(4.4,6):bar('Rear guardrail',( -48,y,side*48),(48,y,side*48),.09)
 proxy('Rear bleacher guardrail',(0,4.5,side*48),(96,3,.18))
# Roof trusses with triangular web members and purlins.
for z in(-44,-22,0,22,44):
 for y in(29.5,33.6):bar('Truss chord',(-55,y,z),(55,y,z),.17,'roofwhite')
 for x in range(-55,55,10):
  bar('Truss diagonal',(x,29.5,z),(x+5,33.6,z),.105,'roofwhite')
  bar('Truss diagonal',(x+5,33.6,z),(x+10,29.5,z),.105,'roofwhite')
for x in range(-50,51,10):bar('Roof purlin',(x,34.2,-49),(x,34.2,49),.11,'roofwhite')
# LED high bays and suspension rods align with Roblox's shadow-casting fixtures.
for x in(-36,-12,12,36):
 for z in(-25,0,25):
  bar('Light suspension',(x,33.5,z),(x,29.2,z),.035,'railmetal')
  box('High bay housing',(x,29,z),(4.4,.38,2.3),'railmetal',.06)
  box('High bay diffuser',(x,28.78,z),(4,.05,1.9),'lightcool')
# Folded divider curtain mesh and black roof cables above the playing volume.
for zz in(-16,16):
 bar('Divider support cable',(-52,28,zz),(52,28,zz),.07,'netblack')
 for x in range(-52,53,4):
  for y in range(25,29):bar('Folded divider mesh',(x,y,zz),(min(52,x+4),y-.45,zz),.018,'netblack',6)
  bar('Divider net vertical',(x,25,zz),(x,28,zz),.018,'netblack',6)
# Suspended glass basketball backboards, orange rims and laced white nets.
for side in(-1,1):
 x=side*46.6
 for z in(-2.4,2.4):
  bar('Hoop suspension',(side*51,29.5,z),(x,12.8,z),.16,'netblack')
  bar('Hoop support brace',(side*42,29.5,z),(x,12.8,z),.12,'netblack')
 box('Backboard perimeter',(x,11.9,0),(.25,4.5,7.4),'courtwhite',.03)
 box('Glass basketball backboard',(x-side*.17,11.9,0),(.06,4.1,7),'glass')
 for z in(-3.5,3.5):box('Backboard white border',(x-side*.22,11.9,z),(.06,4.1,.10),'courtwhite')
 for y in(9.85,13.95):box('Backboard white border',(x-side*.22,y,0),(.06,.10,7.1),'courtwhite')
 for z in(-1.25,1.25):box('Target rectangle',(x-side*.25,10.95,z),(.06,1.5,.1),'courtwhite')
 for y in(10.2,11.7):box('Target rectangle',(x-side*.25,y,0),(.06,.1,2.6),'courtwhite')
 rimx=x-side*1.18
 bar('Rim mounting bracket',(x-side*.2,10.15,0),(rimx,10.15,0),.1,'rimorange')
 for i in range(40):
  a=i*math.tau/40;b=(i+1)*math.tau/40
  bar('Basketball rim',(rimx+math.cos(a)*.9,10.15,math.sin(a)*.9),(rimx+math.cos(b)*.9,10.15,math.sin(b)*.9),.055,'rimorange')
 for i in range(12):
  a=i*math.tau/12;b=a+math.tau/12
  for sign in(-1,1):bar('Laced basket net',(rimx+math.cos(a)*.88,10.1,math.sin(a)*.88),(rimx+math.cos(a+sign*math.pi/6)*.46,8.65,math.sin(a+sign*math.pi/6)*.46),.018,'netwhite',6)
# Original neutral school scoreboard and championship-style banners.
box('Scoreboard frame',(17,18,-49.48),(17,8,.32),'aluminium',.08);box('Scoreboard face',(17,18,-49.25),(16.6,7.6,.12),'scoreblack')
label('Scoreboard heading',(17,20.5,-49.12),'HOME     AWAY',.75)
label('Scoreboard timer',(17,18.1,-49.12),'08:00',1.55,'scoregold')
label('Scoreboard zero scores',(17,16,-49.12),'00    00',1.4,'scoregold')
for x in(-28,-22,-16,-10):
 box('Athletic banner',(x,21,-49.5),(3.7,6,.06),'navycourt')
 box('Banner inset',(x,21.3,-49.43),(3.05,4.5,.03),'courtwhite')
 label('Banner star',(x,21,-49.39),'★',1.7,'navycourt')
# Recenter absolute-coordinate meshes before spatial batching.
for o in objects:
 if o.type=='MESH'and o.data.vertices:
  center=sum((Vector(c)for c in o.bound_box),Vector())/8
  o.data.transform(Matrix.Translation(-center));o.matrix_world=o.matrix_world@Matrix.Translation(center)
export('Gym')
report=json.loads((OUT/'Gym-report.json').read_text());report.update({'style':'Reference-inspired school basketball gym','bounds':[112,35.3,100],'avatar_reference_height':5.6,'original_geometry':True,'bleacher_benches':108,'reference':'User supplied school gym photograph; original unbranded court and scoreboard'})
(OUT/'Gym-report.json').write_text(json.dumps(report,indent=2))
for g in groups.values():g.hide_render=False;g.hide_viewport=False
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.5
for x in(-36,-12,12,36):
 for z in(-25,0,25):
  bpy.ops.object.light_add(type='AREA',location=v((x,28.6,z)));o=bpy.context.object;o.data.energy=1800;o.data.size=5
for side in(-1,1):
 bpy.ops.object.light_add(type='AREA',location=v((side*55,25,0)));o=bpy.context.object;o.data.energy=18000;o.data.shape='RECTANGLE';o.data.size=70;o.data.size_y=6;o.rotation_euler=(Vector(v((0,4,0)))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=v((44,14,43)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((-8,9,-8)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=22;scene.camera=cam
scene.render.resolution_x=1600;scene.render.resolution_y=1000;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast';scene.view_settings.exposure=.6
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'Gym-School-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Gym-School.blend'));bpy.ops.render.render(write_still=True)
print('SCHOOL GYM COMPLETE',report['mesh_count'],sum(x['triangles']for x in report['meshes']),len(colliders),flush=True)
