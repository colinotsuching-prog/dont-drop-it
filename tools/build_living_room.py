"""Reference-inspired modern loft. Blender source, GLB, collision proxies and renders.
Authoring coordinates are Roblox x/y-up/z in studs; exported GLB is 1 unit = 1 stud.
"""
from pathlib import Path
import math,json,random,shutil,os
ROOT=Path(__file__).resolve().parents[1]
exec((ROOT/'tools/build_art.py').read_text().split("\nroom('Classroom')")[0])
from mathutils import Matrix
random.seed(182)
backup=OUT/'backups/living-room-before-loft';backup.mkdir(parents=True,exist_ok=True)
for name in ('LivingRoom.glb','LivingRoom-report.json'):
 if (OUT/name).exists() and not (backup/name).exists():shutil.copy2(OUT/name,backup/name)
palette={'plaster':'E9E5DC','ceiling':'F7F3EB','trim':'FCF9F1','oak':'BAA58A','oaklight':'CBB9A1','oakpale':'D2C1AB','oakmid':'B6A28A','oakdark':'A8967E','walnut':'584535','charcoal':'272A2B','steel':'9C9C96','leather':'BE6C2C','leatherlight':'CA7938','leatherdark':'A95721','linen':'D8D5CC','linenlight':'EAE6DE','fabric':'9D9C99','fabriclight':'B4B3AF','fabricdark':'858681','rug':'DAD7CC','rugline':'C7C6BC','stone':'ECE8DE','cabinet':'FAF8EF','glass':'BBD6DF','blackglass':'22292A','leaf':'5A7052','leaflight':'83916A','soil':'55483B','brass':'A88B53','lightwarm':'FFF1D1','lightcool':'D7E7EB'}
COLORS.update(palette)
for name,h in palette.items():
 c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
 mat=M.get(name) or bpy.data.materials.new(name);M[name]=mat;mat.diffuse_color=(*c,1);mat.use_nodes=True
 p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*[srgb(x) for x in c],1)
 p.inputs['Roughness'].default_value=.78 if name.startswith(('fabric','linen','rug')) else .38 if name.startswith('leather') else .48
 if name in ('steel','brass','charcoal'):p.inputs['Metallic'].default_value=.68;p.inputs['Roughness'].default_value=.3
 if name=='blackglass':p.inputs['Roughness'].default_value=.16
 if name=='glass':p.inputs['Transmission Weight'].default_value=1;p.inputs['Roughness'].default_value=.1
 if name.startswith('light'):p.inputs['Emission Color'].default_value=(*[srgb(x) for x in c],1);p.inputs['Emission Strength'].default_value=2
objects=[];colliders=[];groups={};current='Living Room'

def proxy(name,p,s,floor=False,traverse=False,slide=False,yaw=0,rotation=None):
 d={'name':name,'p':list(p),'s':list(s),'yaw':yaw,'floor':floor}
 if traverse:d['traverse']=True
 if slide:d['slide']=True
 if rotation:d['rotation']=list(rotation)
 colliders.append(d)

def beam(name,a,b,r=.06,mat='charcoal',sides=10):
 av,bv=Vector(v(a)),Vector(v(b));delta=bv-av
 bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=r,depth=delta.length,location=(av+bv)/2)
 o=bpy.context.object;o.rotation_euler=delta.to_track_quat('Z','Y').to_euler();return finish(o,name,mat)

def puff(name,p,s,mat,roll=0):
 o=box(name,p,s,mat,.28);o.modifiers['Soft machined edges'].segments=5
 o.rotation_euler.y=roll
 for poly in o.data.polygons:poly.use_smooth=True
 return o

def rail(name,a,b,y):
 length=math.dist(a,b);steps=max(1,math.ceil(length/5))
 for i in range(steps+1):
  t=i/steps;x=a[0]+(b[0]-a[0])*t;z=a[1]+(b[1]-a[1])*t
  box(name+' post',(x,y+1.55,z),(.12,3.1,.12),'charcoal',.015)
 beam(name+' top',(a[0],y+3.13,a[1]),(b[0],y+3.13,b[1]),.075)
 for h in (.45,.9,1.35,1.8,2.25,2.7):beam(name+' tension cable',(a[0],y+h,a[1]),(b[0],y+h,b[1]),.023,sides=6)
 proxy(name+' safety',((a[0]+b[0])/2,y+1.55,(a[1]+b[1])/2),(.16 if a[0]==b[0] else length,3.1,.16 if a[1]==b[1] else length))

def frame_window(x,y,z,w,h,plane='back'):
 if plane=='back':
  box('Window glazing',(x,y,z),(w,h,.06),'glass',0)
  for xx in (x-w/2,x+w/2):box('Window outer jamb',(xx,y,z+.12),(.18,h+.3,.25),'charcoal',.015)
  for yy in (y-h/2,y+h/2):box('Window frame',(x,yy,z+.12),(w,.18,.25),'charcoal',.015)
  for xx in (x-w/6,x+w/6):box('Window mullion',(xx,y,z+.12),(.12,h,.24),'charcoal',.01)
  box('Window cross rail',(x,y,z+.13),(w,.10,.24),'charcoal',.01)
 else:
  box('Window glazing',(x,y,z),(.06,h,w),'glass',0)
  for zz in (z-w/2,z+w/2):box('Window outer jamb',(x+.12,y,zz),(.25,h+.3,.18),'charcoal',.015)
  for yy in (y-h/2,y+h/2):box('Window frame',(x+.12,yy,z),(.25,.18,w),'charcoal',.015)
  for zz in (z-w/6,z+w/6):box('Window mullion',(x+.12,y,zz),(.24,h,.12),'charcoal',.01)
  box('Window cross rail',(x+.13,y,z),(.24,.1,w),'charcoal',.01)

# Pale oak planks and a complete collision shell, with real glazed openings.
box('Floor',(0,-.3,0),(80,.6,80),'oak',.02)
proxy('Floor',(0,-.3,0),(80,.6,80),True)
for row in range(40):
 z=-39+row*2
 for j in range(5):
  x=-32+j*16+(8 if row%2 else 0);lo=max(-40,x-8);hi=min(40,x+8)
  if hi>lo:box('Individual oak floor plank',((lo+hi)/2,.018,z),(hi-lo-.035,.035,1.97),random.choice(['oaklight','oakpale','oakmid','oakdark']),.005)
 if row%2:box('Staggered end plank',(-36,.018,z),(7.965,.035,1.97),'oaklight',.005)
# Front and right walls enclose the playable room; wide windows bring sunlight.
for n,p,s in [('Right plaster wall',(40,15,0),(1,30,80)),('Front plaster wall',(0,15,40),(80,30,1)),('Back kitchen wall',(7,15,-40),(66,30,1)),('Left upper wall',(-40,27,0),(1,6,80)),('Left sill wall',(-40,1.5,0),(1,3,80))]:
 box(n,p,s,'plaster',.03);proxy(n,p,s)
proxy('Left window boundary',(-40,15,0),(.3,30,80))
proxy('Rear window boundary',(-33,15,-40),(14,30,.3))
for z in (-30,-10,10,30):
 box('Window pier',(-40,14,z-10),(1,22,1.2),'plaster',.02)
 frame_window(-39.95,13.5,z,18.4,21,'side')
frame_window(-33,14.8,-39.95,12,26)
for x in (-39.4,39.4):box('Oak skirting',(x,.4,0),(.15,.8,79),'trim',.025)
for z in (-39.4,39.4):box('Oak skirting',(0,.4,z),(79,.8,.15),'trim',.025)
box('High ceiling',(0,30.25,0),(81,.5,81),'ceiling',.02);proxy('Ceiling',(0,30.25,0),(81,.5,81))
for x in (-28,28):box('Dark ceiling beam',(x,29.4,0),(.9,1.2,80),'walnut',.05)

# L-shaped mezzanine: rear gallery, left return and the white kitchen volume.
box('Mezzanine rear deck',(0,15.55,-33.5),(79,1.1,13),'oaklight',.03);proxy('Floor mezzanine rear',(0,15.55,-33.5),(79,1.1,13),True)
box('Mezzanine left deck',(-35,15.55,0),(9,1.1,54),'oaklight',.03);proxy('Floor mezzanine left',(-35,15.55,0),(9,1.1,54),True)
box('Gallery white fascia',(0,15.25,-26.65),(79,1.7,.45),'trim',.02)
box('Gallery left fascia',(-30.3,15.25,0),(.45,1.7,54),'trim',.02)
rail('Rear gallery rail',(-30.1,-26.4),(-28,-26.4),16.1)
rail('Rear gallery rail',(-20,-26.4),(-14,-26.4),16.1)
rail('Left gallery rail',(-30.1,-26.4),(-30.1,27),16.1)
rail('Left gallery end',(-39,27),(-30.1,27),16.1)
# Closed white upper volume over the kitchen, as in the photograph.
box('Upper kitchen volume',(12.5,23.1,-26.75),(53,13.8,.65),'plaster',.03);proxy('Upper kitchen wall',(12.5,23.1,-26.75),(53,13.8,.65))
box('Kitchen ceiling soffit',(12.5,15.25,-30),(53,1.5,20),'trim',.03);proxy('Kitchen soffit',(12.5,15.25,-30),(53,1.5,20))
for x in (-14,39):box('Kitchen opening trim',(x,7.2,-20.1),(.65,14.4,.9),'trim',.025);proxy('Kitchen column',(x,7.2,-20.1),(.65,14.4,.9))

# Open-riser steel and oak stair, straight to the gallery (no normal jump needed).
rise=16.1/28;run=27/28
for i in range(28):
 y=(i+1)*rise;z=-i*run
 box('Floating oak stair tread',(-24,y-.13,z),(7,.26,run+.08),'oakmid',.03)
 proxy('Floor stair '+str(i+1),(-24,y-.14,z),(7,.28,run+.10),True)
box('Stair gallery landing',(-24,15.96,-26.9),(7,.28,1.2),'oakmid',.02)
proxy('Floor stair landing',(-24,15.96,-26.9),(7,.28,1.2),True)
for x in (-27.2,-20.8):
 beam('Steel stair stringer',(x,.2,.35),(x,15.85,-26.5),.18,'charcoal',8)
 beam('Stair handrail',(x,3.3,.25),(x,19.2,-26.5),.075)
 for i in range(0,29,4):
  t=min(i,27);y=(t+1)*rise;z=-t*run
  box('Stair rail upright',(x,y+1.5,z),(.12,3,.12),'charcoal',.015)
 for h in (.6,1.15,1.7,2.25,2.8):beam('Stair cable',(x,h+.35,.25),(x,15.9+h,-26.5),.023,sides=6)
 proxy('Stair safety rail',(x,11.35,-13.1),(.15,3.1,31.2),rotation=(math.atan2(16,27),0,0))

# Double entry doors, handles and a slim console on the left side.
box('Entry dark frame',(-38.9,5.5,18),(.45,11.3,8),'charcoal',.04)
for z in (16.1,19.9):
 box('Entry frosted pane',(-38.6,5.7,z),(.06,9.7,3.3),'linenlight',.02)
 for yy in (1,10.4):box('Door cross trim',(-38.5,yy,z),(.12,.18,3.4),'charcoal',.01)
 beam('Long door pull',(-38.3,4.4,z+(.9 if z<18 else -.9)),(-38.3,6.3,z+(.9 if z<18 else -.9)),.055,'brass')
box('Entry console',(-33,2.5,30),(9,.35,2.5),'walnut',.05)
for x in (-36.8,-29.2):box('Console leg',(x,1.2,30),(.25,2.4,2.1),'charcoal',.025)

def sofa(x,z,width,mat,flip=False,chaise=False):
 first=len(objects);firstC=len(colliders)
 box('Sofa plinth',(x,.65,z),(width-.8,.45,4.2),'walnut',.09)
 puff('Sofa tailored base',(x,1.25,z),(width,1,4.65),mat)
 proxy('Sofa base',(x,1.25,z),(width,1,4.65),traverse=True)
 for i in range(3):
  xx=x+(i-1)*(width-1.7)/3
  puff('Separate sofa seat cushion',(xx,2,z+.24),((width-1.8)/3-.06,.65,3.8),mat+'light' if mat=='leather' else 'fabriclight')
  puff('Sofa back cushion',(xx,3.03,z-1.65),((width-1.8)/3-.04,2.0,.8),mat)
  beam('Upholstery back seam',(xx-(width-1.8)/6+.15,3.86,z-1.2),(xx+(width-1.8)/6-.15,3.86,z-1.2),.023,mat+'dark' if mat=='leather' else 'fabricdark')
 proxy('Seat cushion',(x,2,z+.24),(width-1.8,.65,3.8),traverse=True)
 proxy('Sofa back',(x,3.03,z-1.65),(width-1.5,2,.8),traverse=True)
 for dx in (-width/2+.38,width/2-.38):
  puff('Sofa squared arm',(x+dx,2.2,z),(.8,2.2,4.8),mat)
  proxy('Sofa rolled arm',(x+dx,2.2,z),(.8,2.2,4.8),traverse=True)
 for i,(dx,col) in enumerate([(-width*.3,'linenlight'),(width*.3,'fabricdark' if mat=='fabric' else 'leatherlight')]):
  p=puff('Loose sofa pillow',(x+dx,3.0,z-.8),(1.7,1.65,.6),col,(-.14 if i else .13));p.rotation_euler.x=.15
 if chaise:
  xx=x+width/2-2.5
  puff('Sectional chaise base',(xx,1.25,z+3.4),(4.6,1,5),'fabric')
  puff('Sectional chaise cushion',(xx,2,z+3.4),(4.5,.65,4.9),'fabriclight')
  proxy('Sofa base',(xx,1.45,z+3.4),(4.6,1.7,5),traverse=True)
 if flip:
  center=Vector(v((x,0,z)));T=Matrix.Translation(center)@Matrix.Rotation(math.pi,4,'Z')@Matrix.Translation(-center)
  for o in objects[first:]:o.matrix_world=T@o.matrix_world
  for c in colliders[firstC:]:c['p'][0]=2*x-c['p'][0];c['p'][2]=2*z-c['p'][2]

# Conversational living area; low furniture is sized for a 5.6-stud avatar.
box('Large woven living rug',(1,.07,7),(31,.11,24),'rug',.06)
for z in (-4.5,18.5):
 for d in (0,.28,.55):box('Rug stitched border',(1,.132,z+d if z<0 else z-d),(30,.012,.045),'rugline',0)
for x in (-14,16):box('Rug end border',(x,.132,7),(.06,.012,22),'rugline',0)
sofa(4,-7,14,'leather')
sofa(9,16,17,'fabric',True,True)
# Dark rectangular coffee table with oak waterfall cheeks and inset sections.
box('Coffee table top',(0,2.45,4),(9,.32,5),'walnut',.06);proxy('Coffee table',(0,2.45,4),(9,.32,5),traverse=True,slide=True)
for x in (-4.2,4.2):
 box('Coffee table oak side',(x,1.24,4),(.55,2.48,5),'oakdark',.04);proxy('Coffee table side',(x,1.24,4),(.55,2.48,5))
box('Coffee table inset panel',(2.4,2.62,4),(2.7,.035,4.7),'oakmid',.015)
box('Coffee table open shelf',(0,.28,4),(8,.24,4.6),'walnut',.03)
proxy('Coffee table lower shelf',(0,.28,4),(8,.24,4.6))
for i,col in enumerate(('linen','charcoal')):box('Coffee table art book',(-1.8,2.73+i*.17,4.1),(2,.16,1.4),col,.03)
cyl('Ceramic tray',(.8,2.73,3.6),.65,.12,'stone',32)

def armchair(x,z):
 puff('Ivory lounge seat',(x,1.98,z),(3.8,.7,3.6),'linenlight')
 puff('Ivory lounge back',(x,2.9,z-1.5),(3.8,2.1,.65),'linen')
 proxy('Molded chair seat',(x,1.98,z),(3.8,.7,3.6),traverse=True)
 proxy('Chair back',(x,2.9,z-1.5),(3.8,2.1,.65),traverse=True)
 for dx in (-2.1,2.1):
  box('Lounge wood arm',(x+dx,2.75,z),(.28,.22,3.9),'walnut',.05)
  for dz in (-1.6,1.6):box('Lounge chair leg',(x+dx,1.36,z+dz),(.24,2.72,.24),'walnut',.025)
  box('Lounge sled foot',(x+dx,.2,z),(.25,.25,3.8),'walnut',.025)
armchair(-10,-7);armchair(-17,-7)  # Keep both seats clear of the stair flight and its safety rail.
# Low upholstered bench at the left, with tuft buttons.
puff('Tufted ivory bench',(-19,2.0,7),(5.2,.85,9),'linen');proxy('Bench seat',(-19,2,7),(5.2,.85,9),traverse=True)
for xx in (-20.5,-17.5):
 for zz in (4,6,8,10):ellipsoid('Bench tuft button',(xx,2.43,zz),(.10,.022,.10),'fabric')
for xx in (-21,-17):
 for zz in (3.5,10.5):box('Bench dark foot',(xx,.8,zz),(.3,1.6,.3),'walnut',.03)

# Built-in kitchen backdrop: panel fronts, black island and four stools.
for i in range(10):
 x=-7+i*4.4
 box('Lower cabinet carcass',(x,2,-37),(4.3,4,4.3),'cabinet',.035)
 proxy('Back cabinet',(x,2,-37),(4.3,4,4.3))
 box('Shaker cabinet panel',(x,2,-34.79),(4.05,3.65,.12),'trim',.03)
 box('Inset cabinet face',(x,2,-34.69),(3.4,2.95,.06),'cabinet',.015)
 beam('Cabinet pull',(x-.6,3.37,-34.55),(x+.6,3.37,-34.55),.035,'steel')
 if i not in (0,1,5):
  box('Upper cabinet',(x,10.4,-38),(4.25,4.6,2.8),'cabinet',.04)
  box('Upper inset door',(x,10.4,-36.52),(3.8,4.15,.10),'trim',.025)
  if i>7:
   box('Glass cabinet inset',(x,10.65,-36.43),(3.1,3.4,.05),'glass',.01)
   for h in (9.4,11.1):box('Glass cabinet shelf',(x,h,-36.25),(3.1,.1,.4),'oaklight',.01)
box('Back stone counter',(12.8,4.17,-36.8),(44,.3,4.7),'stone',.05)
box('Tile backsplash',(12.8,6.3,-39.35),(44,3.8,.15),'stone',.02)
for y in (5.1,6.3,7.5):box('Backsplash grout',(12.8,y,-39.24),(44,.025,.015),'rugline',0)
for x in range(-8,35,3):box('Backsplash tile joint',(x,6.3,-39.24),(.02,3.8,.015),'rugline',0)
box('Tall fridge housing',(-10.5,6.7,-37.1),(6,13.4,4.8),'cabinet',.05)
for dx in (-1.4,1.4):
 box('Brushed steel fridge door',(-10.5+dx,7.4,-34.58),(2.7,10,.16),'steel',.05)
 beam('Fridge handle',(-10.5+dx+(.9 if dx<0 else -.9),6,-34.37),(-10.5+dx+(.9 if dx<0 else -.9),9,-34.37),.06,'charcoal')
box('Freezer drawer',(-10.5,1.6,-34.58),(5.5,2.3,.16),'steel',.04)
box('Built-in oven',(0,2.5,-34.5),(3.3,2.5,.15),'blackglass',.08)
beam('Oven handle',(-1.3,3.35,-34.2),(1.3,3.35,-34.2),.06,'steel')
box('Cooktop',(0,4.35,-36.7),(4,.12,3),'blackglass',.04)
for x in (-1,1):
 for z in (-37.5,-36):cyl('Cooktop burner',(x,4.43,z),.45,.025,'charcoal',24)
box('Minimal range hood',(0,10,-38.4),(6,1,2.6),'steel',.05)
box('Range hood flue',(0,12.1,-39),(3,3.2,1.2),'cabinet',.04)
box('Island charcoal body',(12,1.85,-21.8),(20,3.7,5.8),'charcoal',.055);proxy('Island body',(12,1.85,-21.8),(20,3.7,5.8))
box('Island waterfall top',(12,3.95,-21.8),(21,.4,6.8),'stone',.075);proxy('Island countertop',(12,3.95,-21.8),(21,.4,6.8))
for x in (1.7,22.3):box('Island stone end',(x,1.9,-21.8),(.4,3.8,6.8),'stone',.04)
box('Inset island sink',(8,4.17,-22.5),(3,.06,2),'steel',.04)
box('Sink basin',(8,4.21,-22.5),(2.6,.025,1.65),'charcoal',.06)
tube('Arched tap',[(8,4.25,-23.5),(8,5.4,-23.5),(8,5.65,-23.15),(8,5.3,-22.75)],.07,'steel')
for x in (5,9.5,14,18.5):
 puff('Island stool seat',(x,2.45,-16.8),(2.2,.42,2.15),'fabricdark')
 puff('Island stool back',(x,3.2,-15.9),(2.2,1.35,.35),'fabricdark')
 proxy('Molded chair seat',(x,2.45,-16.8),(2.2,.42,2.15),traverse=True)
 proxy('Chair back',(x,3.2,-15.9),(2.2,1.35,.35),traverse=True)
 for dx in (-.85,.85):
  for dz in (-.8,.8):box('Stool leg',(x+dx,1.2,-16.8+dz),(.12,2.4,.12),'charcoal',.01)
 beam('Stool footrest',(x-.9,.85,-15.95),(x+.9,.85,-15.95),.05)

# Dining alcove, modest props, shelves and plant arrangements.
box('Oak dining tabletop',(29,3.2,-6),(6,.4,10),'oakmid',.12);proxy('Dining tabletop',(29,3.2,-6),(6,.4,10),traverse=True,slide=True)
for x in (26.5,31.5):
 for z in (-9.5,-2.5):box('Dining leg',(x,1.5,z),(.35,3,.35),'walnut',.04);proxy('Dining leg',(x,1.5,z),(.35,3,.35))
for x in (24,34):
 for z in (-9,-3):
  puff('Dining upholstered seat',(x,1.9,z),(2.8,.45,2.8),'fabricdark');proxy('Dining seat',(x,1.9,z),(2.8,.45,2.8),traverse=True)
  bx=x+(-1.2 if x<29 else 1.2)
  puff('Dining upholstered back',(bx,2.9,z),(.4,2.1,2.8),'fabricdark');proxy('Dining back',(bx,2.9,z),(.4,2.1,2.8),traverse=True)
  for dx in (-1,1):
   for dz in (-1,1):box('Dining chair leg',(x+dx,.9,z+dz),(.16,1.8,.16),'walnut',.015)
for y in (7.1,10.1):
 box('Floating oak kitchen shelf',(30.5,y,-38),(12,.24,2.2),'oaklight',.04)
 for i in range(5):cyl('Shelf ceramic vessel',(26+i*2.1,y+.65,-37.8),.32,.95,('linen','brass','stone','charcoal','linen')[i],16)

def arrangement(x,y,z,scale=1):
 cyl('Ceramic vase',(x,y+.42*scale,z),.45*scale,.84*scale,'stone',20)
 for i in range(7):
  a=i*2.4;dx=math.cos(a)*.75*scale;dz=math.sin(a)*.65*scale;top=y+(1.5+i%3*.25)*scale
  beam('Eucalyptus stem',(x,y+.6*scale,z),(x+dx,top,z+dz),.025*scale,'leaf',6)
  ellipsoid('Eucalyptus leaf',(x+dx,top,z+dz),(.3*scale,.1*scale,.5*scale),'leaflight')
arrangement(29,3.43,-6,1.1);arrangement(18,4.18,-22,1);arrangement(-33,2.7,30,.9)
for x,z in [(-29,9),(25,17)]:
 cyl('Side table foot',(x,.13,z),1.1,.26,'charcoal',24);cyl('Side table stem',(x,1.35,z),.18,2.5,'charcoal',16);cyl('Side table top',(x,2.6,z),1.35,.2,'walnut',32)
# Warm lantern objects and recessed ceiling apertures match the photo.
for x,z in [(-35,11),(-17,-30)]:
 box('Floor lantern base',(x,.15,z),(1,.3,1),'brass',.04)
 for dx in (-.45,.45):
  for dz in (-.45,.45):beam('Lantern frame',(x+dx,.2,z+dz),(x+dx,2,z+dz),.035,'brass')
 box('Lantern top',(x,2.05,z),(1.1,.18,1.1),'brass',.05);cyl('Lantern candle',(x,.85,z),.24,1.2,'lightwarm',16)
light_positions=[]
for x in (-10,10,30):
 for z in (-32,-23):
  cyl('Kitchen downlight trim',(x,14.44,z),.3,.05,'steel',24)
  cyl('Kitchen downlight',(x,14.4,z),.23,.04,'lightwarm',24);light_positions.append([x,14.35,z])
for x in (-28,-8,12,32):
 for z in (-9,14,32):
  cyl('Recessed ceiling trim',(x,29.96,z),.32,.04,'steel',24)
  cyl('Recessed ceiling light',(x,29.91,z),.25,.04,'lightwarm',24)

# Localize mesh origins before spatial batching so narrow cable groups stay local.
for obj in objects:
 if obj.type=='MESH' and obj.data.vertices:
  center=sum((Vector(corner) for corner in obj.bound_box),Vector())/8
  obj.data.transform(Matrix.Translation(-center));obj.matrix_world=obj.matrix_world@Matrix.Translation(center)
export('Living Room')
report=json.loads((OUT/'LivingRoom-report.json').read_text())
report.update({'style':'Reference-inspired contemporary double-height loft','source_units':'1 source unit = 1 Roblox stud','bounds':[80,30.5,80],'avatar_reference_height':5.6,'seating_height':2.325,'coffee_table_top_height':2.61,'dining_table_top_height':3.4,'mezzanine_floor_height':16.1,'stair_rise':rise,'stair_tread':run,'light_fixtures':light_positions,'orientation':'Kitchen at negative Z; stair at negative X; orange sofa north of coffee table; gray sectional south','reference':'User supplied living-room photograph; original reconstructed geometry, no photo texture or downloaded assets'})
(OUT/'LivingRoom-report.json').write_text(json.dumps(report,indent=2))
for group in groups.values():group.hide_render=False;group.hide_viewport=False
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=True
scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.7,.8,.95,1);scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.45
for pos,power,size,target,col in [((-38,19,8),13000,20,(3,3,-8),(1,.94,.83)),((6,28,8),6500,24,(0,1,0),(1,.97,.93)),((12,14,-26),4000,18,(12,2,-28),(1,.91,.79))]:
 bpy.ops.object.light_add(type='AREA',location=v(pos));light=bpy.context.object;light.data.energy=power;light.data.size=size;light.data.color=col;light.rotation_euler=(Vector(v(target))-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN',location=v((-40,30,20)));sun=bpy.context.object;sun.data.energy=1.7;sun.data.angle=.1;sun.rotation_euler=(Vector(v((12,0,-14)))-sun.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=v((26,10.5,28)));cam=bpy.context.object;cam.rotation_euler=(Vector(v((-7,9,-18)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=22;scene.camera=cam
scene.render.resolution_x=1400;scene.render.resolution_y=920;scene.render.resolution_percentage=100;scene.view_settings.view_transform='AgX';scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(OUT/'LivingRoom-Loft-preview.png');bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'LivingRoom-Loft.blend'))
if not os.environ.get("DONTDROP_SKIP_RENDER"):bpy.ops.render.render(write_still=True)
cam.location=v((15,6.5,22));cam.rotation_euler=(Vector(v((-7,6,-12)))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=21;scene.render.filepath=str(OUT/'LivingRoom-Loft-detail.png')
if not os.environ.get("DONTDROP_SKIP_RENDER"):bpy.ops.render.render(write_still=True)
print('LIVING ROOM LOFT COMPLETE',report['mesh_count'],sum(m['triangles'] for m in report['meshes']),len(colliders),flush=True)
