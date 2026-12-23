"""Rebuild the five original queue cards from the club's gym in Blender.
Run with Blender 5 --background --factory-startup --python tools/match_cards.py
Pass -- --draft to render the game-resolution proofs, or -- --only 5 to isolate a camera.
The original gym stays untouched. All figures and the balloon remain editable.
"""
import bpy, math, random, sys
from pathlib import Path
from math import pi,cos,sin,tau,radians
from mathutils import Matrix,Vector as V, Euler
root=Path(__file__).resolve().parents[1]
out=root/'art/matchmaking'
out.mkdir(parents=True,exist_ok=True)
draft='--draft' in sys.argv
only=int(sys.argv[sys.argv.index('--only')+1]) if '--only' in sys.argv else 0
bpy.ops.wm.open_mainfile(filepath=str(root/'art/reference/Gym.blend'))
bpy.context.preferences.filepaths.save_version=0
sc=bpy.context.scene
sc.render.resolution_percentage=100
sc.cycles.samples=4 if draft else 19
sc.cycles.use_denoising=True
sc.view_settings.look='AgX - Very High Contrast'
sc.view_settings.exposure=.18
sc.render.image_settings.file_format='PNG'
sc.render.threads_mode="FIXED";sc.render.threads=6

# A cleaner blue sports hall backdrop for the game mode portraits.
for col in sc.collection.children:
 if col.name.startswith("10 "):
  for ob in col.objects:
   if ob.type!='LIGHT':ob.hide_render=True
for ob in sc.objects:
 if ob.type=='LIGHT':
  ob.data.color=(.67,.79,1)
  ob.data.energy*=.77
def srgb(h):
 def lin(x):return ((x+.055)/1.055)**2.4 if x>.04045 else x/12.92
 return tuple(lin(v/255) for v in bytes.fromhex(h))+(1,)
for name,h in [('Upper wall','9CAEC5'),('Seam','92A0B6'),('Steel','293C5C'),('Roof','44536D')]:
 bpy.data.materials[name].node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=srgb(h)
bpy.data.materials['light • warm white'].node_tree.nodes.get('Principled BSDF').inputs['Emission Color'].default_value=srgb('EFF4FF')

def shade(name,h,rough=.48,metal=0,emit=0,coat=0):
 c=srgb(h)
 m=bpy.data.materials.new(name)
 m.use_nodes=True
 m.diffuse_color=c
 b=m.node_tree.nodes.get("Principled BSDF")
 b.inputs["Base Color"].default_value=c
 b.inputs["Roughness"].default_value=rough
 b.inputs["Metallic"].default_value=metal
 b.inputs["Emission Color"].default_value=c
 b.inputs["Emission Strength"].default_value=emit
 b.inputs["Coat Weight"].default_value=coat
 b.inputs["Coat Roughness"].default_value=.12
 return m

white=shade("Snow cotton","ECF5FF",.69)
dark=shade("Midnight cotton","182133",.64)
sapphire=shade("League blue","2675E3",.42,.12)
cherry=shade("Ember orange","FF4A36",.42,.10)
gold=shade("Honey seam","FFB034",.40,.18)
black=shade("Mesh lining","111722",.65)
sole=shade("Track sole","DDE6EE",.65)
rubber=shade("Natural rubber","263042",.77)
eye=shade("Eyes","14121A",.42)
lip=shade("Smile","42171F",.52)
skin=[shade("Skin "+str(i),h,.55) for i,h in enumerate(["FCC898","C38160","FFDBB0","925537"])]
locks=[shade('Locks '+str(i),h,.38,.14) for i,h in enumerate(['171C2A','212C41','502E28','6C3A25','42232D','252338','E9DAC2','C2A57C'])]
ballmat=shade("Scarlet latex","D90023",.235,.12,.17,.18)
knot=shade("Rubber collar","B3001D",.35)
highlight=shade("Reflected skylight","FFF4E0",.12,.02,2.1)
# Fade light at the perimeter into a brighter scarlet rim.
nt=ballmat.node_tree
p=nt.nodes.get("Principled BSDF")
p.inputs["Specular IOR Level"].default_value=.32
p.inputs["Emission Color"].default_value=(1,.0,.014,1)
edge=nt.nodes.new("ShaderNodeLayerWeight"); edge.location=(-640,-90)
edge.inputs['Blend'].default_value=.5
ramp=nt.nodes.new('ShaderNodeValToRGB');ramp.location=(-430,-130)
ramp.color_ramp.elements[0].position=.27
ramp.color_ramp.elements[0].color=(.064,.064,.064,1)
ramp.color_ramp.elements[1].position=.98
ramp.color_ramp.elements[1].color=(.69,.69,.69,1)
nt.links.new(edge.outputs['Facing'],ramp.inputs[0]);nt.links.new(ramp.outputs[0],p.inputs["Emission Strength"])
materials=(white,dark,sapphire,cherry,gold,black,sole,rubber)

def group(name):
 global col
 col=bpy.data.collections.new(name);sc.collection.children.link(col)
 return col
def add(name,data,loc=(0,0,0),parent=None):
 o=bpy.data.objects.new(name,data)
 col.objects.link(o)
 o.parent=parent
 o.location=loc
 return o
def mesh(parent,name,m,loc,verts,faces,smooth=False):
 me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
 if smooth:me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
 me.materials.append(m)
 return add(name,me,loc,parent)
def box(parent,name,loc,size,m,b=.07,rot=(0,0,0)):
 a,bh,c=V(size)/2
 vs=[(i*a,j*bh,k*c)for k in(-1,1)for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 o=mesh(parent,name,m,loc,vs,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
 if b:
  md=o.modifiers.new('Piped edges','BEVEL');md.width=min(b,min(size)*.43);md.segments=3
  o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
 o.rotation_euler=rot
 return o
def revolve(parent,name,loc,m,profile,n=32):
 # (z, radius X, radius Y, centre Y)
 vs,fs=[],[]
 for j,(z,w,d,cy) in enumerate(profile):
  for i in range(n):
   a=tau*i/n
   vs.append((w*cos(a),cy+d*sin(a),z))
   if j:
    p=(j-1)*n+i;q=(j-1)*n+(i+1)%n
    fs.append((p,q,q+n,p+n))
 fs.append(tuple(reversed(range(n))));fs.append(tuple(range(len(vs)-n,len(vs))))
 return mesh(parent,name,m,loc,vs,fs,True)
def oval(parent,name,loc,r,m,n=24):
 profile=[]
 for i in range(15):
  a=-1.568+i*3.136/14
  profile.append((sin(a)*r[2],cos(a)*r[0],cos(a)*r[1],0))
 return revolve(parent,name,loc,m,profile,n)
def tube(parent,name,m,path,radii):
 # Cubic swept tufts with a broad middle and a tapered end.
 v,f=[],[]
 for j,p in enumerate(path):
  direction=(V(path[min(j+1,len(path)-1)])-V(path[max(j-1,0)])).normalized()
  if j==0:
   u=direction.cross(V((0,0,1)) if abs(direction.z)<.94 else V((0,1,0))).normalized()
  else:
   u=(u-direction*direction.dot(u)).normalized()
  w=direction.cross(u)
  for i in range(9):
   a=tau*i/9
   v.append(V(p)+(u*cos(a)+w*sin(a))*radii[j])
   if j:
    a=(j-1)*9+i;b=(j-1)*9+(i+1)%9
    f.append((a,b,b+9,a+9))
 f.append(tuple(reversed(range(9))));f.append(tuple(range(len(v)-9,len(v))))
 return mesh(parent,name,m,(0,0,0),v,f,True)

def hairstyle(head,index,style,trim):
 rng=random.Random(index+34)
 m=locks[style]
 oval(head,'Swept fringe',(0,-.025,.47),(.94,.83,.48),m)
 box(head,'Back fringe',(0,-.638,.322),(1.44,.23,.48),m,.14)
 for sign in (-1,1):
  box(head,'Temple',(sign*.75,.05,.22),(.22,.85,.55),m,.10)
 for j in range(19):
  a=tau*(j+.3)/19
  bend=(.10+rng.random()*.30) * (-1 if index%2 else 1)
  height=abs(sin(a))
  fall=.42 if sin(a)>.1 else .78
  reach=.95+rng.random()*.23
  tuft=[]
  for k in range(7):
   t=k/6
   q=a+bend*t
   r=.45+t*(reach-.45)
   z=.76-.08*t-(fall+.21*(j%2)+rng.uniform(0,.025))*t*t
   tuft.append((r*cos(q),r*sin(q)*.90,z))
  tube(head,'Tuft',locks[style+(j%5==1)],tuft,[.2,.24,.25,.236,.185,.12,.012])
 for j in range(12):
  a=tau*j/12
  offs=rng.uniform(.04,.25)
  tuft=[]
  for k in range(7):
   t=k/6
   q=a+.38*t
   r=.21+t*1.01
   z=.69+sin(t*2.86)*.16+t*(.17+offs-.5*(j%2))
   tuft.append((r*cos(q),r*sin(q)*.88,z))
  tube(head,'Crown',locks[style+(j%4==2)],tuft,[.17,.22,.2,.18,.138,.083,.007])
 if index%4==2:
  profile=[(.125,.869,.76,0),(.145,.89,.78,0),(.31,.89,.78,0),(.33,.868,.76,0)]
  revolve(head,"Band", (0,0,0),trim,profile)
 if index%3==1:
  for sign in [-1,1]:
   oval(head,"Headphone",(sign*.87,.03,-.009),(.19,.35,.39),black)
   oval(head,"Headphone trim",(sign*1.003,.03,-.009),(.1,.29,.30),trim)
   oval(head,"Headphone cap",(sign*1.085,.03,-.009),(.04,.19,.20),dark)

def character(parent,index,away,x,y,yaw,pose,style=0):
 # The camera faces +Y. Home players wear white, opponents wear navy.
 rng=random.Random(index+150)
 shirt,trim,pants=(dark,cherry,black) if away else (white,sapphire,dark)
 flesh=skin[[0,1,2,3,0][index%5]]
 lean,tilt,reachL,reachR,stride={
 'hit':(-10,-18,(-.45,-.25,-.7),(.78,.5,.90),.32),
 'jump':(-14,-9,(-.67,.21,.61),(.43,.42,.93),-.5),
 'ready':(-4,4,(-.55,.42,-.83),(.52,.40,-.82),.14),
 'run':(-10,7,(-.45,.72,-.5),(.37,-.67,-.64),-.64),
 'sprint':(-13,-7,(-.48,-.6,-.64),(.28,.88,-.42),.56),
 'guard':(-4,2,(-.76,.29,-.49),(.65,.26,-.44),.1),
 }[pose]
 base=add(("Away" if away else "Home")+" athlete "+str(index+1),None,(x,y,2.06+(.65 if pose=='jump' else 0)),parent)
 base.rotation_euler.z=radians(yaw+(180 if away else 0))
 torso=add("Chest",None,(0,0,0),base)
 torso.rotation_euler=(radians(lean),radians(tilt),radians(-8 if stride>0 else 6))
 box(torso,'Jersey',(0,0,1.025),(2.02,1.1,2.03),shirt,.12)
 box(torso,'Waist trim',(0,0,.12),(2.02,1.12,.12),trim,.03)
 for side in (-1,1):
  box(torso,'Side insert',(side*.982,-.018,.845),(.112,1.05,1.54),trim,.046)
  box(torso,'Fold',(side*.837,-.536,.971),(.05,.042,1.26),trim,.014)
 box(torso,'Neckband',(0,0,1.96),(.99,1.123,.15),trim,.05)
 # A stitched compass star as the team emblem.
 for face in (-1,1):
  points=[(cos(a)*r,face*.557,sin(a)*r+1.09)for k in range(8)for a,r in [(k*pi/4,.429 if k%2==0 else .152)]]
  mesh(torso,'Compass badge',trim,(0,0,0),points,[tuple(range(8))])
  box(torso,'Pin',(0,face*.567,1.09),(.135,.03,.135),white,.01,(0,pi/4,0))
 head=add("Head",None,(0,.04,2.664),torso)
 head.rotation_euler=(radians(22),radians(-tilt*.52),radians(20 if not away else -4))
 box(head,'Face',(0,0,0),(1.57,1.35,1.39),flesh,.32)
 hairstyle(head,index,style,trim)
 for sign in (-1,1):
  oval(head,'Eye',(sign*.253,.675,.004),(.066,.065,.143),eye,16)
  oval(head,'Catchlight',(sign*.253-.012,.733,.07),(.019,.022,.024),white,12)
 tube(head,"Smile",lip,[(.21*cos(pi*i/12),.679,-.216-.13*sin(pi*i/12)) for i in range(13)],[.023]*13)
 for side,d in [(-1,reachL),(1,reachR)]:
  shoulder=add("Arm",None,(side*1.34,0,1.66),torso)
  shoulder.rotation_euler=V(d).normalized().to_track_quat('-Z','Y').to_euler()
  box(shoulder,'Sleeve',(0,0,-.108),(.93,1.064,1.006),shirt,.1)
  box(shoulder,'Cuff',(0,0,-.535),(.922,1.06,.149),trim,.055)
  box(shoulder,'Arm',(0,0,-1.198),(.866,.969,1.344),flesh,.125)
  if side==1 and index%2==0:
   box(shoulder,'Wristband',(0,0,-1.19),(.899,1,.285),trim,.074)
   box(shoulder,'Centre stripe',(0,0,-1.21),(.911,1.009,.067),white,.025)
  thigh=add("Leg",None,(side*.51,0,.007),base)
  thigh.rotation_euler=(stride*side,radians(-side*11),radians(-side*3))
  box(thigh,'Shorts',(0,0,-.53),(.967,1.06,1.16),pants,.115)
  box(thigh,'Shorts band',(0,0,-.985),(.979,1.071,.14),trim,.05)
  box(thigh,'Sock',(0,0,-1.392),(.821,.91,.705),shirt,.076)
  box(thigh,'High top',(0,.092,-1.775),(.94,1.27,.48),rubber,.103)
  box(thigh,'Sole',(0,.092,-1.962),(.984,1.288,.138),sole,.055)
  box(thigh,'Shoe tab',(0,-.551,-1.765),(.642,.044,.18),trim,.019)
 return base

def balloon(parent,center,R):
 root=add('Scarlet balloon',None,center,parent);root.scale=(R,R,R)
 root.rotation_euler=(radians(-6),radians(13),radians(2))
 profile=[(-1.235,.046,.046,0),(-1.1,.098,.098,0),(-1.04,.206,.206,0)]
 for k in range(44):
  a=-1.35+k*2.92/43
  w=cos(a)*(1+.104*sin(a))
  profile.append((sin(a)*1.068,w,w,0))
 revolve(root,"Pear balloon", (0,0,0),ballmat,profile,72)
 revolve(root,"Collar",(0,0,0),knot,[(-1.227,.072,.072,0),(-1.2,.093,.093,0),(-1.16,.075,.075,0),(-1.15,.06,.06,0)])
 revolve(root,"Flared knot",(0,0,0),ballmat,[(-1.345,.132,.132,0),(-1.322,.144,.144,0),(-1.20,.049,.049,0)])
 # Tight arcs of the reflected clerestory lights on the glossy shell.
 for q,span,start,end in [(-.60,.065,.06,.178)]:
  pts=[]
  for k in range(20):
   a=start+(end-start)*k/19
   w=cos(a)*(1+.104*sin(a))+.003
   pts.append(V((sin(q)*w,-cos(q)*w,sin(a)*1.068)))
  tube(root,'Specular ribbon',highlight,pts,[max(.006,span*(sin(pi*k/19)**.46)*.42) for k in range(20)])
 return root

def light(parent,name,loc,target,color,energy,r,shape='DISK'):
 data=bpy.data.lights.new(name,'AREA')
 data.energy=energy;data.color=srgb(color)[:3];data.shape=shape;data.size=r
 o=add(name,data,loc,parent)
 o.rotation_euler=(V(target)-V(loc)).to_track_quat('-Z','Y').to_euler()
 return o
# Eye height, pitch, camera yaw, focal length, balloon screen location and radius.
shots={
 1:(4.16,3,-37,22,(.564,.209,.084,9.6),
    [(-2.06,7.13,-10,'ready',0)],[(5.22,15.7,14,'guard',0)]),
 2:(4.14,2.8,48,22,(.535,.20,.085,10.1),
    [(-2.93,8.17,-18,'ready',0),(3.76,9.45,13,'sprint',2)], [(-1.69,16.8,-7,'ready',2),(2.62,16.23,8,'sprint',0)]),
 3:(4.31,2.6,-46,22,(.558,.186,.08,11.3),
    [(-.86,8.49,-4,'ready',0),(-7.03,13.14,-21,'run',2),(7.8,14.06,20,'ready',4)], [(-5.58,19.4,-12,'ready',6),(3.24,17.96,16,'sprint',0),(7.1,19.5,15,'guard',2)]),
 4:(5.27,1.0,33,20,(.616,.218,.082,11.4),
    [(-1.49,9.31,-7,'sprint',0),(3.32,10.45,18,'ready',2),(-10.24,14.1,-24,'run',4),(11.21,15.69,37,'run',0)],
    [(-9.71,21.2,-27,'ready',0),(-6.33,21.3,-3,'guard',2),(1.29,21.4,7,'guard',6),(10.1,20.42,26,'sprint',0)]),
 5:(3.11,17.5,-55,21.5,(.682,.267,.175,5.9),
    [(-1.47,4.33,-8,'hit',0)],[(7.04,15.8,11,'ready',0),(-7.03,25.5,-9,'guard',2),(2,28,2,'run',0)]),
}
sets={}
for n in [5,1,2,3,4]:
 if only and n!=only:continue
 c=group(f"{n}v{n} • Match portraits")
 sc.camera.data.clip_end=700
 root3=add("Lineup",None)
 eyeZ,tilt,turn,lens,B,home,away=shots[n]
 pitch=radians(tilt)
 root3.rotation_euler.z=radians(turn)
 root3.location=V((0,-16,0));root3.location.rotate(Euler((0,0,radians(turn))))
 for i,(x,y,yaw,pose,hair) in enumerate(home):character(root3,i,False,x,y,yaw,pose,hair)
 for i,(x,y,yaw,pose,hair) in enumerate(away):character(root3,i+5,True,x,y,yaw,pose,hair)
 cam=add(f"{n}v{n} • Camera",bpy.data.cameras.new(f"{n}v{n}"),(0,0,eyeZ),root3)
 cam.rotation_euler=(pi/2+pitch,0,0)
 cam.data.lens=lens;cam.data.clip_end=400
 cam.data.dof.use_dof=True;cam.data.dof.focus_distance=5.09 if n==5 else 9.5
 cam.data.dof.aperture_fstop=.29 if n==5 else .265
 W,H=(378,356) if n==5 else (312,192)
 x,y,r,d=B
 width=36/lens*d;dx=(x-.5)*width;dz=(.5-y)*width*H/W
 loc=(dx,d*cos(pitch)-dz*sin(pitch),eyeZ+d*sin(pitch)+dz*cos(pitch))
 balloon(root3,loc,width*r)
 light(root3,"Key",(-4.4,.12,11),(0,7,3),"E5F4FF",530,4)
 light(root3,"Rim",(5,10,10),(-1.3,5,4),"FFE3B4",980,5)
 light(root3,"Fill",(-6,12,5),(0,6,4),"80B3FF",910,4)
 light(root3,"Red rim",(8,7,3),(-1,7,3.5),"FF5757",535,4)
 light(root3,"Away wash",(3,14,9),(3,19,3.5),"CEE4FF",530,5)
 sets[n]=(c,cam,W,H)
for n,(c,cam,W,H) in sets.items():
 for k,data in sets.items():
  data[0].hide_render=k!=n
  data[0].hide_viewport=k!=n
 sc.camera=cam
 mult=1 if draft else 2
 sc.render.resolution_x=W*mult;sc.render.resolution_y=H*mult
 sc.render.filepath=str(out/(f'Mode{n}'+('-draft' if draft else '')+'.png'))
 if not draft and n==5 and not only:
  bpy.ops.wm.save_as_mainfile(filepath=str(out/'Lineups.blend'),compress=True)
 bpy.ops.render.render(write_still=True)
