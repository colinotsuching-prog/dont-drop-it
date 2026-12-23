"""Riptide and Stormforge. Loaded by forge.py inside Blender.
Units in arena radii / 5. All playback meshes are in world space, no parents.
"""
def duo_palette():
 cache={}
 def paint(h,power=1,alpha=1):
  if (h,power,alpha) not in cache:
   cache[h,power,alpha]=material(shot+' • '+h,h,power,alpha)
  return cache[h,power,alpha]
 return paint

class DuoShape:
 """Batch separate cut facets into one transform track."""
 def __init__(self):
  self.verts=[];self.faces=[];self.paints=[]
 def face(self,coords,shade=0):
  k=len(self.verts)
  self.verts.extend(coords)
  self.faces.append(tuple(k+i for i in range(len(coords))))
  self.paints.append(shade)
 def tube(self,rings,colors=(0,),closed=True):
  k=len(self.verts);n=len(rings[0])
  for ring in rings:
   self.verts.extend(ring)
  for i in range(len(rings)-1):
   for j in range(n):
    p=k+i*n+j;q=k+i*n+(j+1)%n
    self.faces.append((p,q,q+n,p+n))
    self.paints.append(colors[j%len(colors)])
  if closed:
   self.faces.extend([tuple(range(k+n-1,k-1,-1)),tuple(range(len(self.verts)-n,len(self.verts)))])
   self.paints.extend([0,0])
 def horn(self,line,radii,colors=(0,),n=5):
  path=list(map(V,line))
  rings=[]
  for i,(p,r) in enumerate(zip(path,radii)):
   u=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
   normal=V((0,1,0)) if abs(u.y)<.88 else V((0,0,1))
   a=u.cross(normal).normalized()
   d=u.cross(a)
   rings.append([p+r*(a*cos(tau*j/n)+d*sin(tau*j/n)) for j in range(n)])
  self.tube(rings,colors)
 def make(self,name,mats,group='02 | Hero'):
  o=mesh(name,self.verts,self.faces,mats[0],group)
  for m in mats[1:]:o.data.materials.append(m)
  for p,i in zip(o.data.polygons,self.paints):p.material_index=i
  return o

def duo_contact(foam,deep,hot,water):
 """Breaking wavelets for Riptide; pitched slashes for Stormforge."""
 crest=material('Crest | animated marbling',foam,1.85,.85,
  [(0,deep),(.42,deep),(.56,foam),(.64,hot),(.8,hot)])
 edge=material('Curl | cutting edge',hot,3,.94)
 for i in range(7):
  a=tau*i/7-.42
  height=(1.55+.57*cos(4*a)) if water else .52
  if sin(a)<0:height*=.56
  def roll(u,t):
   w=sin(pi*u)**.8
   phase=a+(1.31 if water else .98)*u
   swell=sin(9*u+5*t+2*i)*w
   r=3.75+.52*sin(phase*3+2.1*t)+.44*u+.07*swell
   h=height*(.02+w*(.78+.19*sin(10*u+2*t)))+.11*swell
   return polar(phase,r,h*.55+.045),polar(phase,-w*(.52+.34*cos(i)),h)
  motion=[(.05,.003),(.31,.23),(.4,.46),(.66,1),(.98,1.08),(1.44,.94),(1.78,.93),(2.01,1.07),(2.39,.003)]
  alt=[(.04,.01),(.39,.13),(.59,1),(.78,1.1),(1.05,.9),(1.58,.97),(1.84,.8),(2.17,.025)]
  tracks=motion if water else alt
  for rim in [False,True]:
   def stroke(u,t):
    p,d=roll(u,t)
    if not rim:return p,d
    return p+.52*d+V((0,0,.016)),polar(a+u,.11*sin(pi*u),.057*sin(pi*u))
   o=blade('Whitecap' if rim else 'Banked wake',stroke,edge if rim else crest,36 if rim else 24,
    '03 | Refracted tide',poses=(.42,.8,1.21,1.7,2.07,2.45))
   scale(o,tracks)
   spin(o,[(0,0),(.39,.13),(.81,.88),(1.38,1.33),(1.8,1.98),(2.4,3.84)])
   if not rim and i%2==0:flight(o,'Scythe',foam,.74)
 for j,birth in enumerate((.37,.52,1.85)):
  for i in range(3):
   def rim(u,t):
    angle=i*tau/3+u*2.48
    w=sin(pi*u)**.45
    return polar(angle,4.87+.16*sin(angle*7)+.24*u,.089),polar(angle,w*(.3+.15*sin(19*u)),.048*w)
   o=blade('Contact wake • %02d'%j,rim,edge if i%2==0 else crest,44,'03 | Refracted tide')
   scale(o,[(0,.001),(birth,.004),(birth+.17,.72),(birth+.4,1.01),(birth+.6,1.03)])
   key(o,'rotation_euler',[(birth,(0,0,0)),(birth+.6,(0,0,1.82))])
   # Narrow to a glint instead of reversing the expanding splash.
   k=o.shape_key_add(name='Rest')
   k=o.shape_key_add(name='Break')
   for n in range(0,len(k.data),2):
    mid=(k.data[n].co+k.data[n+1].co)*.5
    k.data[n].co=mid;k.data[n+1].co=mid
   key(k,'value',[(birth+.16,0),(birth+.49,1)])

def riptide():
 camera(15.44,1.27,22,0)
 paint=duo_palette()
 deep,reef,jade,ice,rim='062065','006ABA','00C5CD','45FFF6','C4FFFF'
 f,p,t,e,w=[paint(x,q) for x,q in zip((deep,reef,jade,ice,rim),(1,1,1.15,1.65,2.6))]
 g=paint('FFCE37',3)
 duo_contact(ice,reef,rim,True)
 # The coiled back compresses before springing. The head whips against the
 # turn, briefly hangs in the air, then tips forward and plunges after its wake.
 beats=[(0,.0001,0,-1.9,.15),(.32,.0001,0,-1.75,.1),(.41,.22,0,-1.45,.25),
        (.58,.73,.03,-.64,.03),(.86,1,.16,.02,-.08),(1.1,.96,.12,.23,-.01),
        (1.4,.92,.06,.09,.06),(1.67,1.01,.13,-.28,-.11),(1.88,.84,.05,-.62,.18),
        (2.06,.55,.01,-1.68,.33),(2.34,.002,0,-3.2,.15),(2.5,.0001,0,-3.2,.15)]
 pivot=V((.18,0,3.61))
 def swim(o,color=None,id='Fang',region='',alpha=1):
  pos=[];rot=[];sc=[]
  for time,z,up,yaw,tip in beats:
   roll=0.
   if region:
    roll=tip
    if region=='jaw':roll+=.09-.36*ease(.95,1.34,time)*ease(1.66,1.39,time)
   r=Euler((0,roll,yaw));mat=r.to_matrix()
   offset=V((0,0,up))+z*(Euler((0,0,yaw)).to_matrix()@pivot-mat@pivot)
   pos.append((time,offset));rot.append((time,r));sc.append((time,z))
  place(o,pos);key(o,'rotation_euler',rot);scale(o,sc)
  if color:flight(o,id,color,alpha)
 def stroke(name,coords,mat,width,region='head'):
  swim(curve(name,coords,mat,width),region=region)
 # Catmull-Rom sampling keeps the cross-sections continuous at the two bends.
 controls=[(-3.8,.51,.3,.035),(-2.15,.12,.45,.36),(-.36,.18,.48,.55),(.53,.48,1.13,.58),
           (-.02,.62,1.78,.56),(-1.23,.36,2.37,.53),(-1.16,.04,3.21,.49),(-.4,0,3.69,.5),(.5,0,3.61,.55)]
 def section(u):
  a=min(len(controls)-2,int(u));v=u-a
  q=[V(controls[max(0,min(a+i,len(controls)-1))]) for i in (-1,0,1,2)]
  return .5*(2*q[1]+v*(q[2]-q[0])+v*v*(2*q[0]-5*q[1]+4*q[2]-q[3])+v**3*(3*q[1]-q[0]-3*q[2]+q[3]))
 def point(u,angle,scale=1):
  p=section(u);d=section(min(8,u+.004))-section(max(0,u-.004))
  normal=V((-d.z,0,d.x)).normalized()
  return p.xyz+p.w*scale*(normal*cos(angle)+V((0,-sin(angle),0)))
 body=DuoShape()
 body.tube([[point(u/3,j*tau/8) for j in range(8)] for u in range(25)],(1,2,0,3,2,1,0,2))
 swim(body.make('Leviathan | living coil',[f,p,t,e]),reef,'Helix')
 stripes=DuoShape();spines=DuoShape()
 for i in range(15):
  a=.84+i*.445
  stripes.face([point(a,.42,1.06),point(a+.23,1.58,1.055),point(a-.06,2.65,1.055),point(a+.37,1.57,1.068)],i%2)
  if i>=4:
   root=point(a,0,.91)
   apex=point(a-.42,0,1.96+.47*sin(a*4))
   mid=point(a-.1,.2,1.48)
   spines.face([root,mid,apex]);spines.face([mid,point(a+.27,0,.92),root],1)
   spines.face([mid,apex,point(a+.27,0,.92)],2)
 swim(stripes.make('Pearl chevrons',[e,w]),ice)
 swim(spines.make('Serrated dorsal sail',[t,p,e]),jade)
 for k in (.5,1.05,2.05,2.54):
  stroke('Hydraulic ridgeline',[point(i/3,k,1.03) for i in range(25)],w if k<1 else e,.021,'')
 # Fluted muzzle and split jaw. Stacked carved ridges give the face a snarl.
 for lower in (False,True):
  shape=DuoShape()
  snout=[(-.37,.42,.47,3.56,0),(.33,.65,.58,3.57,0),(.85,.53,.39,3.53,-.13),
         (1.45,.34,.23,3.40,-.32),(1.91,.37,.27,3.40,-.5),(2.06,.24,.14,3.35,-.56)]
  jaw=[(.24,.34,.17,3.22,0),(.84,.39,.16,3.0,-.11),(1.64,.32,.13,2.72,-.33),(1.88,.1,.08,2.85,-.44)]
  rings=[[V((x,y+ry*cos(j*pi/4),z+rz*sin(j*pi/4))) for j in range(8)] for x,ry,rz,z,y in (jaw if lower else snout)]
  shape.tube(rings,(1,3,2,1,0,2,1,0))
  swim(shape.make('Jaw | undertow' if lower else 'Leviathan | snout',[f,p,t,e]),jade if lower else reef,'Fang','jaw' if lower else 'head')
 for side in (-1,1):
  def cheek(x,y,z):return (x,side*y-max(0,x-.45)*.34,z)
  eyes=DuoShape();brows=DuoShape()
  eyes.face([cheek(.29,.661,3.75),cheek(.92,.538,3.57),cheek(.69,.607,3.51),cheek(.5,.67,3.55)])
  brows.face([cheek(-.53,.71,4.37),cheek(.27,.712,3.72),cheek(1,.55,3.56),cheek(.75,.56,3.83)])
  brows.face([cheek(-.53,.71,4.37),cheek(.75,.56,3.83),cheek(.19,.34,4.12)],1)
  brows.face([cheek(-1.21,1.22,3.15),cheek(.39,.71,3.45),cheek(-.19,.85,3.67)],2)
  brows.face([cheek(-.88,1.11,2.87),cheek(.48,.68,3.29),cheek(.12,.85,3.47)],1)
  swim(eyes.make('Eyes | molten gold',[g]),'FFCD3C','Crystal','head')
  swim(brows.make('Blade of the cheek',[e,t,p]),ice,'Fang','head')
  antler=DuoShape()
  antler.horn([cheek(.17,.42,3.86),cheek(-.37,.58,4.28),cheek(-1.4,.82,4.61),cheek(-2.05,1.06,5.05)],[.24,.19,.114,.003],(0,2,1,0,1))
  antler.horn([cheek(-.83,.7,4.4),cheek(-1,.76,4.74),cheek(-1.02,.78,5.08)],[.115,.07,.001],(0,1,2))
  swim(antler.make('Antler | sea glass',[e,p,w]),ice,'Fang','head')
  teeth=DuoShape()
  for x,delta in ((1.08,.25),(1.33,.17),(1.7,.37)):
   teeth.horn([cheek(x,.26,3.22),cheek(x-.035,.25,3.22-delta)],[.087,.002],(0,),4)
  swim(teeth.make('Fangs',[w]),rim,'Fang','head')
  stroke('Jawline',[cheek(.3,.42,3.24),cheek(.8,.47,3.19),cheek(1.53,.32,3.21),cheek(1.91,.29,3.26)],w,.034)
  stroke('Nostril',[cheek(1.71,.28,3.52),cheek(1.86,.33,3.49),cheek(1.94,.29,3.44)],f,.053)
  stroke('Whiskers | long',[(1.78,side*.3-.48,3.36),(2.31,side*.81-.25,3.55),(2.9,side*1.25,4.11),(3.73,side*1.67,3.94),(3.87,side*2.04,3.3),(3.46,side*2.21,3.22)],w,.038)
  stroke('Whiskers | short',[(1.77,side*.23-.4,3.4),(2.62,side*.9,3.12),(3.51,side*1.53,3.71)],e,.028)
 for i in range(3):
  def comb(u,time):
   amp=sin(pi*u)
   return V((-.36-u*(2.47+.54*i),.28+.21*i,3.84-.45*i+.36*sin(7*u+time*3)*u+.41*u)),V((.25,0,.36))*amp
  o=blade('Billowing fins',comb,[t,e,p][i],22,'02 | Hero',(.52,.89,1.31,1.78,2.29))
  swim(o,region='head')
 # A crest behind the head that curls back on itself, leaving foam at the tip.
 lr=material("Lucent brine",reef,1.45,.95,[(.1,deep),(.49,reef),(.55,jade),(.65,ice),(.8,rim)])
 for j in range(3):
  def breaker(u,t):
   ang=-pi/2+u*5.28
   r=2.10*(1-u**4)
   bulge=sin(pi*u)**.8
   d=V((cos(ang),0,sin(ang)))
   return V((2.23,1.8+.21*j,1.98))+d*(r+.26*j+.17*sin(12*u+5*t)*bulge),d*bulge*(.85-j*.31)
  o=blade('Spiral breaker',breaker,[lr,t,w][j],40,'03 | Refracted tide',(.63,1.15,1.64,2.08))
  scale(o,[(0,.001),(.46,.02),(.86,.87),(1.14,1.04),(1.52,.99),(1.88,.88),(2.32,.002)])
  spin(o,[(.4,-.58),(1,.01),(1.46,.05),(1.96,.56),(2.44,2.4)])
  flight(o,'Helix',[reef,jade,rim][j],.85)
 # Perspective streaks nest around the body before the returning surge.
 for i in range(8):
  def spiral(u,time):
   a=i*tau/8+u*3.11
   x=sin(pi*u)**.78
   return polar(a,.39+u*(2.97+.36*sin(i))+.13*sin(time*6+13*u),.16+.3*u+.14*x*sin(11*u+time*6)),polar(a,.25*x,.13*x)
  o=blade('Seabed stream',spiral,[e,p,lr,w][i%4],30,'03 | Refracted tide',(.46,1.12,1.74,2.2))
  scale(o,[(0,.001),(.22,.81),(.4,.25),(.62,1.19),(1.5,1),(1.85,1.35),(2.39,.001)])
  spin(o,[(0,1),(.4,-3),(.84,-6.6),(1.6,-10),(2.45,-16)])
  if i%3==0:flight(o,'Scythe',ice,.68)
 for i in range(30):
  a=i*2.49
  h=.8+1.8*rng.random()
  d=rng.uniform(3.35,5)
  bend=.15+.5*rng.random()
  if sin(a)<-.3:h*=.5
  def spray(u,t):
   return polar(a+bend*u,d*(.62+.48*u),.24+h*sin(2*u)),polar(a+bend*u,.18*sin(pi*u)**.7,.12*sin(pi*u))
  o=blade('Spindrift',spray,[lr,e,w][i%3],17,'04 | Filigree')
  birth=.39+i*.043
  scale(o,[(0,.001),(birth,.001),(birth+.29,.93),(birth+.52,1.12)])
  key(o,'rotation_euler',[(birth,(0,0,0)),(birth+.56,(0,0,.4))])
  o.shape_key_add(name='Drop');k=o.shape_key_add(name='Spray')
  for n in range(0,len(k.data),2):
   middle=(k.data[n].co+k.data[n+1].co)*.5
   middle.z=.07
   k.data[n].co=middle;k.data[n+1].co=middle
  key(k,'value',[(birth+.24,0),(birth+.66,1)])

def stormforge():
 camera(15.28,1.25,22,0)
 paint=duo_palette()
 ink,violet,light,hot,bronze,gold,silver='130F35','452399','AC44FF','FFDEFF','B2531B','FFB327','FFFFBC'
 m,v,l,w,bz,g,h=[paint(x,i) for x,i in zip((ink,violet,light,hot,bronze,gold,silver),(1,1,1.65,3.6,1,1.35,2.3))]
 duo_contact(light,violet,hot,False)
 # Impact pivot lies beneath the striking face. The first rebound
 # is taller; subsequent shocks impart a progressively smaller kick.
 slam=[(0,.001,4.6,-.74,-.82,-.42),(.12,.39,3.1,-.62,-.55,-.22),
       (.23,.63,2.46,-.41,-.35,.1),(.32,.79,1.72,-.16,-.07,.18),
       (.4,1.0,.08,0,.23,.03),(.45,1,.06,0,.26,-.05),
       (.67,1.03,.86,.35,.5,-.27),(.84,1,.64,.23,.35,-.20),
       (.99,1,.17,.1,.15,.03),(1.17,.96,.46,.11,.22,.16),
       (1.48,1.01,.29,.05,.38,.29),(1.68,.97,.52,.13,.5,.03),
       (1.82,1,.06,0,.25,-.15),(1.96,.99,.36,.04,.35,-.31),
       (2.18,.61,1.72,.27,.76,-.64),(2.38,.002,3.68,.61,1.68,-1.1)]
 def slam_path(o,color=None,id='Rock'):
  scale(o,[(t,k) for t,k,z,x,r,a in slam])
  place(o,[(t,(x-.95*k,0,z+.093*k)) for t,k,z,x,r,a in slam])
  key(o,'rotation_euler',[(t,(.035*sin(5*t),r,a)) for t,k,z,x,r,a in slam])
  if color:flight(o,id,color,1)
  return o
 # Custom octagonal forgings. Bevels at both ends catch the gold.
 def die(shape,x0,x1,size,cy=0,cz=1.27,bevel=.11):
  profile=((-.74,-1),(.74,-1),(1,-.73),(1,.73),(.74,1),(-.74,1),(-1,.73),(-1,-.73))
  rings=[]
  for x,r in ((x0,size-bevel),(x0+bevel,size),(x1-bevel,size),(x1,size-bevel)):
   rings.append([(x,cy+r*a*.89,cz+r*b) for a,b in profile])
  shape.tube(rings,(0,1,2,3,2,1,0,3))
 def rod(shape,stack,n=8):
  shape.tube([[polar(j*tau/n,r,z) for j in range(n)] for z,r in stack],(0,2,1,0,2,1,0,3))
 shaft=DuoShape()
 rod(shaft,[(1.52,.29),(2.46,.27),(2.7,.18),(4.36,.17),(4.6,.29),(4.71,.19),(4.86,.03)])
 slam_path(shaft.make('Galvanic haft',[m,v,l,g]),ink,'Fang')
 band=DuoShape()
 for z,r in ((2.29,.46),(2.52,.29),(2.78,.26),(4.26,.26),(4.47,.39)):
  rod(band,[(z-.087,r*.86),(z,r),(z+.098,r*.8)])
 slam_path(band.make('Electrum binding',[g,bz,h,bz]),gold,'Crystal')
 for i in range(8):
  z=2.88+i*.16
  o=curve('Counter-wound grip',[polar(-j*tau/12,.196,z+.15*j/12) for j in range(13)],g if i%2==0 else l,.022)
  slam_path(o)
 anvil=DuoShape()
 die(anvil,-1.45,1.45,.89)
 slam_path(anvil.make('Hammer | obsidian core',[m,v,l,v]),violet)
 slats=DuoShape()
 for side in [-1,1]:
  cheek=DuoShape()
  die(cheek,*sorted((side*1.23,side*1.82)),1.01)
  slam_path(cheek.make('Striking face | broken amethyst',[m,l,v,m]),ink)
  for x in (.98,1.275,1.755):
   die(slats,x*side-.072,x*side+.072,1.04 if x>1 else .94,bevel=.035)
  # Three chasing teeth crown each outer plate.
  claws=DuoShape()
  for i in range(3):
   y=(i-1)*.4
   claws.horn([(side*1.38,y,2.01),(side*1.62,y,2.36),(side*(2.29-.22*abs(i-1)),y,2.73-.14*abs(i-1))],[.27,.2,.006],(2,0,1,0),4)
  slam_path(claws.make('Forked crown',[g,bz,h]),gold,'Fang')
 slam_path(slats.make('Forged gold shoulders',[bz,g,h,g]),gold)
 bezel=DuoShape();jewel=DuoShape();rune=DuoShape()
 for side in (-1,1):
  def gem(shape,y,r,d):
   rings=[[(x,side*(y+j),1.27+z) for x,z in ((0,s),(s,0),(0,-s),(-s,0))] for j,s in [(0,r*.9),(.11,r),(d,r*.72)]]
   shape.tube(rings,(0,1,2,3))
  gem(bezel,.73,1.12,.27)
  gem(jewel,.93,.82,.24)
  pts=[(.22,.6),(-.4,-.06),(-.096,-.04),(-.26,-.56),(.39,.1),(.1,.06)]
  for ids in [(0,1,2),(0,2,5),(3,4,5),(3,5,2)]:
   rune.face([(pts[i][0],side*1.184,1.27+pts[i][1]) for i in ids])
  for c in (-1,1):
   for j in (-1,1):
    o=curve('Runic engraving',[(.31*c,.815*side,1.27+.82*j),(.68*c,.824*side,1.27+.62*j),(.88*c,.85*side,1.27+.33*j)],h,.04)
    slam_path(o)
 slam_path(bezel.make('Northstar | bezel',[g,bz,g,h]),gold,'Crystal')
 slam_path(jewel.make('Northstar | gemstone',[m,l,v,l]),ink,'Crystal')
 slam_path(rune.make('Rune of fulguration',[w]),silver,'Star')
 # Branched ground-to-cloud discharges. Shape keys fray and narrow each
 # arc to nothing after the return stroke. All branches share the root.
 def shock(i,start,duration,end,width,registered):
  bolt=DuoShape()
  center=V((0,0,.09))
  axis=V(end)-center
  pivots=[]
  def flash(a,b,n,r,fork):
   c=(b-a).cross(V((0,1,0))).normalized()
   line=[a]
   for j in range(1,n):
    q=j/n
    line.append(a+(b-a)*q+c*(rng.uniform(-.3,.3)+.06*(-1)**j)*min(1.3,(b-a).length/4))
   line.append(b)
   for j in range(n):
    r1=r*(1-j/n)**.72
    r2=r*(1-(j+1)/n)**.72
    pivots.extend((line[j],line[j],line[j+1],line[j+1]))
    bolt.face([line[j]-c*r1,line[j]+c*r1,line[j+1]+c*r2,line[j+1]-c*r2],j%3==0)
   if fork:
    for i in (4,9):
     flash(line[i],line[i]+.34*(b-a)+c*rng.choice((-1.8,1.8)),7,r*.44,False)
  flash(center,center+axis,14,width,True)
  o=bolt.make('Thunderhead | live filament',[w,h] if i%3==0 else [w,l],'04 | Fulgurite')
  scale(o,[(0,.001),(start,.001),(start+.073,.86),(start+.123,1),(start+duration*.63,.97),(start+duration,.001)])
  o.shape_key_add(name='Strike')
  for j in range(2):
   k=o.shape_key_add(name='Branch '+str(j))
   for n,vert in enumerate(k.data):
    q=pivots[n]
    vert.co.x+=.21*sin(4.4*q.z+1.6*q.x+j*2)
    vert.co.z+=.09*cos(3.5*q.x+1.7*q.z+j*2)
   key(k,'value',[(start,0),(start+.082+j*.081,1),(start+.163+j*.081,0)])
  if registered:flight(o,'Fang',silver if i%3==0 else light,.98)
 for i in range(18):
  side=(-1)**i
  pos=(side*rng.uniform(3.29,5.01),rng.uniform(-1.27,1.46),rng.uniform(2.14,4.48))
  shotTime=(.37,.87,1.36,1.8)[i//5]+.052*(i%5)
  shock(i,shotTime,.38+rng.random()*.17,pos,.057+rng.random()*.034,i%2==0 and i not in (8,12))
 for i in range(11):
  a=tau*i/11
  def slash(u,t):
   return polar(a+.52*u,4.96*u,.18+sin(pi*u)*.35),polar(a+pi/2,.37*sin(pi*u)**1.5,.1*sin(pi*u))
  o=blade('Fulgurite • ground slash',slash,[l,g,l,w][i%4],18,'04 | Fulgurite')
  scale(o,[(0,.001),(.38,.035),(.53,1),(.94,.002),(1.76,.002),(1.95,.95),(2.38,.001)])
  spin(o,[(0,-.1),(.48,0),(.96,.45),(1.8,.46),(2.4,.84)])
 for i in range(4):
  def rush(u,t):
   a=i*pi/2+u*3.9
   return polar(a,2.9-.42*u,.15+u*1.78+.3*sin(4*t+7*u)),V((0,0,.18*sin(pi*u)))
  o=blade('Eddy current',rush,[h,l,g,w][i],34,'04 | Fulgurite',(.45,.93,1.55,2.04))
  scale(o,[(0,.001),(.37,.02),(.63,1.12),(1.22,.91),(1.79,.45),(1.99,1.11),(2.36,.001)])
  spin(o,[(0,0),(.42,1.2),(.89,4.23),(1.7,7.63),(2.39,13)])
  flight(o,'Helix',gold if i%2==0 else light,.8)

if shot=='Riptide':riptide()
elif shot=='Stormforge':stormforge()
