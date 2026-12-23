"""Dont Drop It / Skylight loft. Stud coordinates with Roblox Y up.
Run in Blender background. Optional -- --draft for quick camera proofs.
Design collections and linked mesh data are kept in the editable master.
"""
import bpy, sys, math, json
from pathlib import Path
from mathutils import Vector, Matrix
from random import Random
dest=Path(__file__).resolve().parents[1]/'art'/'reference'; dest.mkdir(exist_ok=True,parents=True)
draft='--draft' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
sc=bpy.context.scene
rng=Random(2026)
C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
mats={}; meshes={}; proxy=[]; cut=[]
def group(n, hide=False):
 global parent
 parent=bpy.data.collections.new(n);sc.collection.children.link(parent)
 if hide: cut.append(parent)
def mat(n,h,rough=.58,metal=.0,glow=.022):
 def lin(v):
  c=v/255
  return c/12.92 if c<.04045 else ((c+.055)/1.055)**2.4
 color=tuple(lin(i) for i in bytes.fromhex(h))+(1.,)
 m=mats[n]=bpy.data.materials.new(n)
 m.diffuse_color=color;m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=color
 p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 p.inputs['Emission Color'].default_value=color;p.inputs['Emission Strength'].default_value=glow
 if n.startswith('glass'):
  p.inputs['Alpha'].default_value=.07;m.diffuse_color=(*color[:3],.07)
 if hasattr(m,'cycles'):m.cycles.emission_sampling='NONE'
for n,h in (('stone','DCCBC3'),('plaster','EBDAD2'),('ivory','FFF7ED'),('snow','FAEDDD'),('indigo','2B314A'),('rail','333745'),('midnight','191C26'),('trim','535871'),('navy','343E68'),('royal','465989'),('linen','D1BFAF'),('wool','E8DACB'),('wicker','B9A797'),('slate','696C82'),('coral','E23A37'),('cherry','BB2224'),('saffron','FFC12D'),('blue','148BC5'),('moss','597236'),('bark','76513A'),('leaf','67AB25'),('lime','8BC731'),('deep','437A20'),('fern','588D22'),('cloud','D9F2FF')):
 mat(n,h)
for n,h in (('oak','D9965B'),('honey','F1B97B'),('maple','ECA969'),('amber','DC9758'),('chestnut','AD6D47'),('walnut','875538'),('golden','FFBC5E')):mat(n,h,.4)
mat('steel','B5B8C3',.3,.55);mat('handle','777B8D',.3,.52);mat('screen','1E1E29',.22,.25)
mat('glass','70BDEF',.24);mat('sky','60BAFF',.9,0,.93);mat('lightwarm','FFE4AE',.42,0,5.0)
def collision(n,p,s,floor=False,trav=False,slide=False,rx=None):
 d=dict(name=n,p=list(p),s=list(s),yaw=0,floor=floor)
 if trav:d.update(traverse=True)
 if slide:d.update(slide=True)
 if rx:d.update(rotation=[rx,0,0])
 proxy.append(d)
def block(n,p,s,m,b=.04,tag='',rot=(0,0,0),seg=1,disc=False):
 cache=(s,m,disc)
 if cache not in meshes:
  w,h,d=s
  if disc:
   vs=[(w*.5*math.cos(i*math.pi/5),d*.5*math.sin(i*math.pi/5),z*h*.5) for z in (-1,1) for i in range(10)]
   fs=[tuple(reversed(range(10))),tuple(range(10,20))]+[(i,(i+1)%10,(i+1)%10+10,i+10) for i in range(10)]
  else:
   vs=[(w*x*.5,d*y*.5,h*z*.5) for z in (-1,1) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
   fs=[(3,2,1,0),(4,5,6,7)]+[(j,(j+1)%4,(j+1)%4+4,j+4) for j in range(4)]
  me=meshes[cache]=bpy.data.meshes.new(n);me.from_pydata(vs,[],fs);me.update()
  uv=me.uv_layers.new(name='Surface')
  for f in me.polygons:
   axis=max(range(3),key=lambda i:abs(f.normal[i]));u,v=(axis+1)%3,(axis+2)%3
   for li in f.loop_indices:
    co=me.vertices[me.loops[li].vertex_index].co
    uv.data[li].uv=(co[u]/4,co[v]/4)
  me.materials.append(mats[m])
 ob=bpy.data.objects.new(n,meshes[cache]);parent.objects.link(ob)
 ob.location=C@Vector(p)
 ob.rotation_euler=(rot[0],-rot[2],rot[1])
 if b:
  mod=ob.modifiers.new('Softened edges','BEVEL');mod.width=min(b,min(s)*.36);mod.segments=seg;mod.harden_normals=True
  norm=ob.modifiers.new('Flat panels','WEIGHTED_NORMAL');norm.keep_sharp=True
 if tag:collision(n,p,s,'f' in tag,'v' in tag,'s' in tag)
 return ob
def peg(n,p,r,h,m):
 return block(n,p,(r,h,r),m,.0,disc=True)
def studs(n,x,y,z,nx,nz,pitch,m):
 for a in range(nx):
  for b in range(nz):
   peg(n,(x+(a-(nx-1)/2)*pitch,y+.028,z+(b-(nz-1)/2)*pitch),pitch*.47,.056,m)
def lamp(n,p,t,power,size,tint=(1,.72,.43)):
 l=bpy.data.lights.new(n,'AREA');l.energy=power;l.shape='DISK';l.size=size;l.color=tint
 ob=bpy.data.objects.new(n,l);parent.objects.link(ob);ob.location=C@Vector(p)
 ob.rotation_euler=(C@Vector(t)-ob.location).to_track_quat('-Z','Y').to_euler()
 return ob
def sconce(x,y,z):
 block('Bronze base',(x,y,z),(2.3,4.7,.65),'rail',.1)
 block('Frosted shade',(x,y,z+.84),(2.1,3.1,1.5),'lightwarm',.09)
 for i in (-1,1):block('Shade rim',(x,y+1.63*i,z+.84),(2.18,.2,1.59),'rail')
 lamp('Wall amber',(x,y,z+2.25),(x,y+.3,z),230,3)
def frame(x,y,z,w,h):
 for i in (-1,1):
  block('Picture moulding',(x+i*(w-.24)*.5,y,z),(.45,h,.31),'ivory',.06)
  block('Picture moulding',(x,y+i*(h-.45)*.5,z),(w-.68,.45,.31),'ivory',.06)
 block('Warm matte',(x,y,z-.1),(w-.63,h-.88,.07),'stone',0)
def books(x,y,z,count):
 for i in range(count):
  h=rng.uniform(1.74,2.22);m=('blue','saffron','coral','moss','snow')[i%5]
  block('Hardcover',(x+.91*i,y+h/2,z),(.88,h,1.65),m,.055)
  block('Cream pages',(x+.91*i,y+h-.03,z-.06),(.68,.08,1.36),'snow',.015)
def hanging(x,y,z,sz=1):
 block('Hanging planter',(x,y+.72*sz,z),(2.5*sz,1.43*sz,2.4*sz),'moss',.16)
 for i in range(7):
  a=i*math.pi*2/7
  block('Crown',(x+math.cos(a)*sz,y+(1.46+rng.random()*.9)*sz,z+math.sin(a)*sz),(1.15*sz,1.22*sz,1.12*sz),rng.choice(('fern','leaf','lime')),.14,rot=(0,a*.12,0))
 for i,k in enumerate([4,6,3,8,5]):
  for j in range(k):
   px=x+sz*((i-2)*.78+.2*math.sin(j*.8))
   block('Trailing leaf',(px,y+(1.43-j*.72)*sz,z+sz*(1.72+.32*math.sin(j*.53))),(sz*(1.01-j*.065),sz,sz*.76),rng.choice(('leaf','lime','fern')),.14,rot=(.06,0,.25*math.sin(i+j)),seg=2)
def tree(x,y,z,s):
 block('Square branch',(x,y*.5-8,z),(1.9*s,y+16,1.9*s),'bark')
 for i,(a,b,c,d) in enumerate(((0,0,0,7.5),(-2,-1,-2,6),(1,-.5,3,5.5),(0,3,0,5.4))):
  block('Crown',(x+s*a,y+s*b,z+s*c),(d*s,s*d*.73,d*s),('leaf','fern','deep','lime')[i],.16)
def wall(n,p,s):block(n,p,s,'plaster',.04,'x')
group('01 Oak shell')
block('Floor',(0,-.94,0),(72,1.4,70),'indigo',.1,'f')
proxy[-1]['p'][1]=-.82;proxy[-1]['s'][1]=1.64
def planks(x,z,w,d,h,rows):
 for i in range(rows):
  for j in range(4):
   lo=max(-w/2,-w/2+w*(j-(i%2)*.5)/3); hi=min(w/2,-w/2+w*(j+1-(i%2)*.5)/3)
   if hi-lo>.05:block('Quarter sawn plank',(x+(lo+hi)*.5,h-.125,z-d*.5+(i+.5)*d/rows),(hi-lo-.019,.25,d/rows-.018),rng.choice(('maple','maple','amber','honey','oak')),.017)
planks(0,0,72,70,0,35)
wall('Back kitchen wall',(0,16,-34.5),(72,32,1))
block('Rear skirting',(0,.66,-33.94),(71.9,1.32,.35),'rail')
block('Back crown',(0,32,-34.48),(72,2.25,2.2),'indigo',.09)
block('Left crown',(-35.2,32,0),(2.3,2.25,70),'indigo',.09)
group('02 Foldaway shell • solid in game',True)
wall('Right plaster wall',(35.5,16,0),(1,32,70))
wall('Front plaster wall',(0,16,34.5),(72,32,1))
block('Ceiling',(0,32.48,0),(72,.96,70),'snow',.03,'x')
for x in (-21,-3,15,32):
 block('Cross tie',(x,30.9,7),(1.34,2.1,54),'indigo')
for z in (-2,19):
 block('Ceiling spine',(0,30.5,z),(71,1.9,1.45),'indigo')
 for x in (-14,4,22):
  block('Pendent',(x,29.55,z),(.58,2,.58),'rail')
  block('Lamp face',(x,28.39,z),(4.8,.78,3.6),'lightwarm')
  block('Lamp cap',(x,28.95,z),(5,.55,3.82),'rail')
for z in (-28,-15,0,15,28):block('Interior wall post',(34.68,16,z),(.96,32,.9),'stone')
for z in (-24,-8,8,24):
 block('Upper brass rail',(34.77,14,z),(.6,.84,16),'indigo')
 for y in (8,23):
  block('Wainscot',(34.96,y,z),(.16,10,12),'stone')
  for side in (-1,1):
   block('Moulding',(34.83,y+side*5,z),(.29,.32,12.25),'ivory')
   block('Moulding',(34.83,y,z+side*6),(.29,10,.32),'ivory')
block('Entry door',(0,5,33.83),(6.2,10,.33),'navy')
for s in (-1,1):
 block('Door frame',(3.28*s,5.04,33.69),(.42,10.08,.46),'ivory')
 for x in (11,22,31):
  frame(x*s,8,33.69,6.8,6)
 sconce(s*7,7,32)
block('Door header',(0,10.22,33.69),(7,.42,.46),'ivory')
block('Door handle',(-2,4.4,33.45),(.5,2.15,.46),'steel')
block('Long skirting',(34.82,.6,0),(.45,1.2,69),'rail')
block('Entry skirting',(0,.6,33.8),(70,1.2,.45),'rail')
group('03 Double-height windows')
collision('Left window boundary',(-35.5,16,0),(1,32,70))
for y,h in ((1.24,2.48),(16.05,1.6),(29,5.9)):
 block('West lintel',(-35.5,y,0),(1,h,70),'plaster')
for z in (-34.45,33.63):block('Corner pier',(-35.54,16,z),(1.35,32,2.75),'plaster')
block('Window skirting',(-34.89,.74,0),(.3,1.48,69),'rail')
for y,h in ((8.82,12.9),(21.53,9.45)):
 glass=block('West glazing',(-35.56,y,-.5),(.13,h,65.5),'glass',0);glass.visible_shadow=False
 for z in range(7):block('Window upright',(-35.27,y,z*10.9-33.2),(.66,h,.41),'rail')
 for dy in (-h/2,0,h/2):block('Mullion',(-35.27,y+dy,-.5),(.66,.38,65.5),'rail')
# Scenic backdrop behind the sealed panes, isolated from the playing volume.
group('04 View • block park')
sky=block('Sky',(-62,10,-7),(.5,83,199),'sky',0);sky.visible_shadow=False
for i in range(9):
 z=-59+i*15; h=rng.uniform(5,25)
 for k in (-1,0,1):block('Cloud bank',(-61,h+(k==0)*.5,z+3*k),(.4,.9+(k==0),5),'cloud',.15)
for i,h in enumerate((10,21,10,13,6,19,9)):tree(-46-i%2*5,h,-40+i*13,rng.uniform(.87,1.42))
group('05 Mezzanine')
block('Floor mezzanine rear',(0,15.3,-25),(70,1.6,18),'ivory',.05,'f')
planks(0,-25,70,18,16.133,10)
for i in range(15):
 block('Gallery fascia',(-20.92+3.86*i,15.26,-15.88),(3.85,1.56,.32),'coral' if i%2 else 'ivory',.05)
for x in (-20.9,7,32.6):block('Kitchen column',(x,7.25,-17.25),(2.1,14.5,2.5),'plaster',.05,'x')
for x in (-21,-3,15,32):block('Exposed rafter',(x,30.9,-27),(1.34,2.1,14),'indigo',.055)
for x in (-28,-10,8,26):
 block('Pendent',(x,29.65,-21),(.58,2,.58),'rail')
 block('Lamp cap',(x,28.94,-21),(5,.55,3.82),'rail')
 block('Lamp face',(x,28.36,-21),(4.8,.78,3.6),'lightwarm')
 lamp('Pendent light',(x,27.82,-21),(x,14,-22),850,4)
for x in (-31,30):sconce(x,23.5,-33.67)
for x in (-9.9,4):frame(x,23,-33.69,11.4,6.5)
block('Bedroom door',(-22.3,21.5,-33.83),(6.5,10.8,.4),'indigo')
for i in (-1,1):block('Lintel',(-22.3+i*3.39,21.5,-33.78),(.41,10.8,.52),'ivory')
block('Lintel',(-22.3,27,-33.78),(7.21,.48,.52),'ivory')
block('Door pull',(-20.15,20.75,-33.39),(.43,2.16,.5),'steel')
block('Gallery settee',(4,17.56,-31.7),(10,2.92,4.3),'navy',.21,'v',seg=2)
block('Cushion',(4,19,-31.7),(10.12,.51,4.35),'royal',.14,seg=2)
block('Tall gallery bookcase',(19.4,20.5,-33.8),(11,8.8,.35),'rail')
collision('Gallery bookcase',(19.4,20.5,-32.29),(11,8.8,3.38))
for i in (-1,1):block('Bookcase cheek',(19.4+i*5.21,20.5,-32.27),(.55,8.8,3.44),'rail')
for i in range(4):
 block('Shelf',(19.4,16.35+2.77*i,-32.32),(10.35,.5,3.52),'rail')
 if i<3:books(15.21+i%2*1.95,16.62+2.77*i,-31.82,5+i)
hanging(23.4,24.94,-31.5,1.35)
# Recessed light sockets extend from the ceiling header to the four loft pendants.
for x in (-28,-10,8,26):
 block('Pendent suspension',(x,30.63,-27.33),(.68,.62,13.35),'indigo')
group('06 Gallery handrails')
for i in range(9):block('Newel',(-22+i*7.05,18,-16.4),(.6,4,.57),'rail',.045)
for h in (17.22,18.76,20):
 block('Rail',(6.2,h,-16.4),(57,.68 if h==20 else .24,.69 if h==20 else .29),'rail')
collision('Rear gallery rail safety',(6.2,18.08,-16.4),(57,4,.66))
# The launcher in Loft.lua replaces the stairs in the original Blender scene.
group('08 Kitchen • pantry')
block('Refrigerator',(-17,5,-30.91),(6,10,6.05),'handle',.19,'x',seg=2)
for i in (-1,1):
 for y,h in ((2.22,4.3),(7.21,5.46)):
  block('Brushed door',(-17+i*1.51,y,-27.72),(2.94,h,.58),'steel',.09,seg=2)
  block('Long pull',(-17+i*.62,4.42+(1.42 if y>5 else -1.42),-27.22),(.23,2.09,.28),'handle',.046)
for i in range(5):
 x=-12+i*4
 block('Back cabinet',(x,2,-31.61),(3.98,4,4.69),'indigo',.055,'x')
 block('Drawer',(x,3.08,-29.26),(3.93,1.25,.22),'trim')
 block('Door',(x,1.34,-29.26),(3.93,2.11,.22),'navy')
 block('Pull',(x,3.2,-29.04),(1.25,.17,.24),'handle')
 block('Wall cupboard',(x,10.97,-32.23),(3.98,4.97,3.5),'navy',.04,'x')
 block('Upper pull',(x-1.32,9.45,-30.39),(.17,1.26,.18),'handle')
block('Worktop',(-4,4.05,-30.815),(20.46,.48,6.38),'ivory',.065,'v')
block('Task lighting',(-4,8.47,-30.59),(19.42,.2,.22),'lightwarm')
lamp('Task lighting',(-4,8.1,-30.35),(-4,3,-31),720,11)
for x in (-12,-10.4,-8.8):
 h=1.96-.32*(x+12)
 block('Kitchen tin',(x,4.3+h/2,-31.8),(1.42,h,1.33),'oak',.08)
 block('Lid',(x,4.33+h,-31.8),(1.52,.19,1.42),'honey',.05)
for x in (-5.2,.4):
 block('Inlay',(x,4.32,-30.94),(4.3,.09,3.32),'steel',.028)
 block('Basin',(x,4.36,-30.94),(3.93,.06,2.9),'handle',.024)
block('Faucet',(.4,5.13,-32.67),(.33,1.61,.33),'steel')
block('Tap',(.4,5.9,-32.07),(.35,.38,1.48),'steel')
block('Island body',(-5,1.85,-18.6),(16,3.7,4.8),'indigo',.08,'x')
block('Island countertop',(-5,3.95,-18.6),(17,.42,5.5),'ivory',.11,'v')
def legs(x,z,s,d,h,m,w=.32):
 for i in (-1,1):
  for j in (-1,1):
   block('Support',(x+i*s,h/2,z+j*d),(w,h,w),m)
for x in (-10.4,-5,.4):
 block('Molded chair seat',(x,2.42,-13.98),(3.42,.82,2.82),'snow',.14,'v',seg=2)
 legs(x,-13.98,1.19,.94,2.16,'rail')
 for i in (-1,1):block('Foot rest',(x,.9,-13.98+i*.93),(2.6,.25,.32),'rail')
group('09 Media console')
block('Low cabinet',(19.95,1.75,-18.455),(21.9,3.5,5.59),'rail',.11,'v')
for i in range(4):
 x=11.92+i*5.34
 block('Media drawer',(x,1.85,-15.6),(5.22,2.91,.28),'navy')
 block('Pull',(x,2.71,-15.33),(1.36,.22,.25),'handle')
block('Studio display',(20,7.05,-18.43),(12.3,6.12,.45),'midnight',.13,'x')
block('Screen',(20,7.05,-18.18),(11.72,5.63,.12),'screen')
block('Stand',(20,3.8,-18.53),(5.48,.61,2.1),'rail')
for x in (11.8,28.1):
 block('Lamp base',(x,4.16,-18.67),(2.43,1.32,2.21),'rail')
 block('Lamp shade',(x,6.11,-18.67),(2.25,2.6,2.13),'lightwarm',.065)
 lamp('Ambient lamp',(x,6.11,-17.27),(x,3,-16.21),138,2.5)
block('Interior partition',(20.75,7.2,-27.395),(28.48,14.4,13.18),'stone',.025,'x')
block('Return post',(33.42,7.25,-18.35),(3.16,14.5,5.08),'plaster',.045,'x')
block('Floating shelf',(20,11.39,-19.23),(18,.84,3.17),'rail',.055,'x')
books(13.21,11.84,-19,4);hanging(26.52,11.84,-18.85,1.04)
for x in (-14,1,17):lamp('Soffit',(x,14.13,-20),(x,0,-18),930,6)
group('10 Floor textile')
block('Binding',(0,.069,8.65),(33,.13,33),'indigo')
block('Woven carpet',(0,.148,8.65),(32,.062,32),'wool',.025)
for i in (-1,1):
 for k in range(31):
  block('Blanket stitch',(i*15.23,.19,k-6.33),(.28,.039,.64),'linen',0)
 for k in range(28):
  block('Blanket stitch',(k-13.5,.19,i*15.3+8.65),(.64,.039,.28),'linen',0)
def sofa(x,z,w,m,c,t):
 group('11 Sofa • '+m)
 block('Recessed foot',(x,.48,z),(w-.72,.71,5.48),'rail',.07)
 block('Sofa base',(x,1.18,z),(w,.96,6.1),m,.136,'v',seg=2)
 block('Sofa back',(x,2.85,z-2.51*t),(w,3.28,1.15),m,.132,'v',seg=2)
 for i in (-1,1):
  block('Sofa rolled arm',(x+i*(w/2-.85),2.04,z+.38*t),(1.7,2.82,5.22),m,.14,'v',seg=2)
  block('Seat cushion',(x+i*(w-3.56)/4,2.12,z+.52*t),((w-3.62)/2,1.03,4.78),c,.19,'v',seg=3)
  block('Lumbar cushion',(x+i*(w-3.56)/4,3.46,z-1.65*t),((w-3.6)/2,2.66,.81),c,.18,rot=(-.08*t,0,0),seg=3)
  block('Pillow',(x+i*(w/2-3.64),3.76,z-.45*t),(2.85,2.85,1.19),'slate' if t==1 else 'snow',.28,rot=(-.33*t,i*.23,i*.19),seg=3)
  if t==1 and i==1:block('Pillow',(x+3.18,3.74,z-.27),(2.64,2.64,1.14),'wool',.22,rot=(-.31,.11,-.14),seg=3)
 for i in range(3):
  block('Upholstered back',(x+(i-1)*w/3,2.62,z-3.042*t),(w/3-.085,3.82,.47),m,.1,seg=2)
sofa(3.1,-4.32,19.5,'wool','snow',1)
sofa(-1.8,19.6,22.4,'navy','navy',-1)
group('12 Coffee table')
block('Coffee table',(0,2.34,5),(13.4,.54,5.84),'walnut',.071,'vs')
for x in (-5.93,5.93):block('Coffee table side',(x,1.16,5),(.95,1.97,4.83),'walnut',.077,'x')
block('Ceramic pot',(-1,3.36,5),(2.14,1.55,2.14),'ivory',.11)
for i in (-1,1):
 for j in (-1,1):block('Topiary',(-1+i*.81,4.72,5+j*.67),(1.57,1.39,1.33),'leaf' if i==j else 'deep',.087)
block('Topiary',(-1,5.87,5),(1.78,1.25,1.66),'fern',.079)
studs('Stud foliage',-1,6.495,5,2,2,.71,'fern')
group('13 Breakfast nook',True)
block('Dining tabletop',(29,3.2,-6),(6,.4,10),'walnut',.083,'vs')
for i in (-1,1):
 for j in (-1,1):
  block('Dining leg',(29+2.56*i,1.5,-6+4.31*j),(.45,3,.45),'walnut',.045,'x')
  x=29+4.42*i;z=-6+3.43*j
  block('Dining seat',(x,1.9,z),(2.48,.45,2.56),'wool',.1,'v')
  block('Dining back',(x+1.08*i,2.93,z),(.42,2.22,2.56),'rail',.07,'v')
  legs(x,z,.92,.96,1.76,'rail')
block('Molded chair seat',(-14,1.98,-7),(3.8,.7,3.6),'wool',.167,'v',seg=2)
block('Chair back',(-14,2.9,-8.5),(3.8,2.1,.65),'wool',.174,'v',seg=2)
legs(-14,-7,1.5,1.44,1.75,'walnut')
group('14 Lighting and cameras')
sc.world=bpy.data.worlds.new('Skylight');sc.world.use_nodes=True
bg=sc.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.88,.88,1,1);bg.inputs[1].default_value=1.14
for z in (-12,13):lamp('Window fill',(-33.3,18,z),(0,1,z-7),3800,19,(.74,.85,1))
for x in (-14,4,22):
 for z in (-2,19):lamp('Softbox',(x,27.77,z),(x,0,z),2390,7,(.883,.899,1))
lamp('Key',(29,54,44),(-12,0,-17),17800,42,(1,.94,1))
def camera(n,p,t,lens,orth=False):
 c=bpy.data.cameras.new(n);o=bpy.data.objects.new(n,c);parent.objects.link(o)
 o.location=C@Vector(p);o.rotation_euler=(C@Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
 if orth:c.type='ORTHO';c.ortho_scale=lens
 else:c.lens=lens
 return o
hero=camera('Loft • cutaway',(163,104,282),(0,13,0),111)
card=camera('Loft • inside',(21,12.85,31),(-10,8,-11),26)
sc.camera=card
sc.render.engine='CYCLES';sc.cycles.samples=4 if draft else 12;sc.cycles.max_bounces=5;sc.cycles.use_denoising=True;sc.cycles.transparent_max_bounces=5
sc.render.threads_mode='FIXED';sc.render.threads=5
sc.view_settings.view_transform='Khronos PBR Neutral'
sc.render.resolution_percentage=50 if draft else 100
sc.render.resolution_x=1360;sc.render.resolution_y=1136
sc.render.filepath=str(dest/'LivingRoom-card.png')
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.shading.color_type='MATERIAL'
bpy.context.view_layer.update()
(dest/'LivingRoom-collision.json').write_text(json.dumps(proxy,indent=1)+'\n')
if not draft:
 bpy.ops.wm.save_as_mainfile(filepath=str(dest/'LivingRoom.blend'),compress=True)
 bpy.ops.export_scene.gltf(filepath=str(dest/'LivingRoom.glb'),export_format='GLB',export_apply=True,export_yup=True,export_cameras=False,export_lights=False,export_animations=False)
if '--model' in sys.argv:sys.exit(0)
bpy.ops.render.render(write_still=True)
sc.camera=hero;sc.render.resolution_x=1560;sc.render.resolution_y=1080
sc.render.filepath=str(dest/'LivingRoom.png')
for folder in cut:folder.hide_render=True
# A masked vista through the actual glass, framed by the cutaway walls.
for ob in bpy.data.collections['04 View • block park'].objects:ob.visible_camera=False
m=mats['glass'];nt=m.node_tree
thin=nt.nodes.new('ShaderNodeBsdfRefraction');thin.inputs['IOR'].default_value=1.;thin.inputs['Roughness'].default_value=0
nt.links.new(thin.outputs[0],nt.nodes.get('Material Output').inputs[0])
sc.cycles.transmission_bounces=4
sc.cycles.max_bounces=8
for ob in bpy.data.collections['04 View • block park'].objects:
 ob.visible_diffuse=False;ob.visible_shadow=False;ob.visible_glossy=False
group('Preview studio')
block('Studio floor',(0,-1.88,0),(700,.3,700),'ivory',0).visible_transmission=False
bpy.ops.render.render(write_still=True)
