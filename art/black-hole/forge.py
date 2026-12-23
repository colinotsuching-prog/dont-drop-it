"""Don't Drop It / shot workshop. Blender 5.2, 60 Hz. No dependencies outside Blender.
blender --background --factory-startup -P forge.py -- BlackHole render
Use 'study' to render selected frames, 'build' to save the native scene without rendering.
"""
from pathlib import Path
from math import sin,cos,pi,tau,exp,sqrt,atan2,radians
from mathutils import Vector, Euler
import math, json, sys, random
import bpy as b
ROOT=Path(__file__).resolve().parent
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
shot=args[0] if args else 'BlackHole'
task=args[1] if len(args)>1 else 'build'
dest=ROOT if shot=='BlackHole' else ROOT.parent/'score-v2'/shot
dest.mkdir(parents=True,exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
b.context.preferences.filepaths.save_version=0
s=b.context.scene
s.name=shot+' | 60 fps'
s.frame_start=1
s.frame_end=150
s.render.fps=60
s.render.engine='BLENDER_EEVEE'
s.eevee.taa_render_samples=8 if shot=='BlackHole' else 5
s.render.resolution_percentage=100
s.render.resolution_x=1280
s.render.resolution_y=720
s.render.film_transparent=True
s.render.compositor_device='GPU'
s.render.use_persistent_data=True
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGBA'
s.render.image_settings.color_depth='8'
s.render.image_settings.compression=15
s.view_settings.view_transform='Standard'
s.world=b.data.worlds.new('Vacuum')
s.world.color=(0,0,0)
s.render.filepath='//frames/'
V=Vector
rng=random.Random(9280)
def sat(v):return min(1,max(0,v))
def ease(a,b,t):
 u=sat((t-a)/(b-a));return u*u*(3-2*u)
def rgb(h):
 return tuple(pow(int(h[k:k+2],16)/255,2.2) for k in (0,2,4))+(1.,)
def polar(a,r,z=0):return V((r*cos(a),r*sin(a),z))
def col(name):
 c=b.data.collections.get(name)
 if c is None:
  c=b.data.collections.new(name)
  s.collection.children.link(c)
 return c
def obj(name,data,group):
 o=b.data.objects.new(name,data); col(group).objects.link(o);return o
def mesh(name,vs,fs,mat,group,uv=None):
 m=b.data.meshes.new(name);m.from_pydata(vs,[],fs);m.update()
 if uv:
  l=m.uv_layers.new()
  for loop in m.loops:l.data[loop.index].uv=uv[loop.vertex_index]
 if mat:m.materials.append(mat)
 return obj(name,m,group)
def key(o,attr,values):
 for t,x in values:
  setattr(o,attr,x);o.keyframe_insert(data_path=attr,frame=round(t*60)+1)
def scale(o,ks):
 key(o,'scale',[(t,(max(.00001,x),)*3) for t,x in ks])
def place(o,ks):
 key(o,'location',ks)
def spin(o,angle,tilt=0):
 key(o,'rotation_euler',[(t,(tilt,.04*sin(2*t),x)) for t,x in angle])
def camera(span=13.2,aim=1.08,incline=34,az=0):
 m=b.data.cameras.new('Hero • contact')
 cam=obj('Orthographic • hero',m,'00 | Camera')
 s.camera=cam
 m.type='ORTHO';m.ortho_scale=span
 d=polar(radians(az-90),26*cos(radians(incline)),26*sin(radians(incline)))
 cam.location=d+V((0,0,aim))
 cam.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
 return cam
def node(g,kind,x,y,name=''):
 n=g.nodes.new(kind);n.location=x,y
 if name:n.name=n.label=name
 return n
def plug(g,n,i,x):
 if isinstance(x,b.types.NodeSocket):g.links.new(x,n.inputs[i])
 else:n.inputs[i].default_value=x
def mathop(g,x,y,mode,a,b=None):
 n=node(g,'ShaderNodeMath',x,y);n.operation=mode
 plug(g,n,0,a)
 if b is not None:plug(g,n,1,b)
 return n.outputs[0]
def comp():
 g=b.data.node_groups.new('Bloom | preserve soft opacity','CompositorNodeTree')
 s.compositing_node_group=g
 g.interface.new_socket(name='Image',in_out='OUTPUT',socket_type='NodeSocketColor')
 src=node(g,'CompositorNodeRLayers',-940,250)
 glow=node(g,'CompositorNodeGlare',-690,230,'Bloom • scatter light, protect silhouettes')
 for k,v in {'Type':'Fog Glow','Quality':'High','Threshold':.8,'Strength':.8,'Size':.34,'Smoothness':.28}.items():plug(g,glow,k,v)
 plug(g,glow,0,src.outputs['Image'])
 # RGB-only glare needs matching opacity at the edge of a transparent frame.
 sep=node(g,'CompositorNodeSeparateColor',-430,-100)
 plug(g,sep,0,glow.outputs['Glare'])
 a=mathop(g,-205,-110,'MAXIMUM',sep.outputs[0],sep.outputs[1])
 a=mathop(g,-20,-110,'MAXIMUM',a,sep.outputs[2])
 a=mathop(g,170,-110,'POWER',a,.71)
 a=mathop(g,350,-110,'ADD',a,src.outputs['Alpha']);a.node.use_clamp=True
 over=node(g,'CompositorNodeSetAlpha',570,280,'RGBA • premultiplied radiance')
 plug(g,over,'Type','Replace Alpha');plug(g,over,0,glow.outputs['Image']);plug(g,over,1,a)
 out=node(g,'NodeGroupOutput',790,280);plug(g,out,0,over.outputs[0])
def material(name,color,strength=1,opacity=1,noise=None,beats=None):
 m=b.data.materials.new(name);m.use_nodes=True
 m.diffuse_color=rgb(color);g=m.node_tree;g.nodes.clear()
 em=node(g,'ShaderNodeEmission',220,200,'Hot edge')
 plug(g,em,0,rgb(color));plug(g,em,1,strength)
 if beats:key(em.inputs[1],'default_value',[(t,max(0,f*strength)) for t,f in beats])
 a=opacity
 if noise:
  # Stretch four-dimensional noise down the longitudinal UV axis.
  uv=node(g,'ShaderNodeTexCoord',-1240,60)
  mult=node(g,'ShaderNodeVectorMath',-1030,80);mult.operation='MULTIPLY'
  plug(g,mult,0,uv.outputs['UV']);plug(g,mult,1,(3.3,1.3,1))
  field=node(g,'ShaderNodeTexNoise',-810,180,'Plasma advection')
  field.noise_dimensions='4D'
  plug(g,field,'Vector',mult.outputs[0]);plug(g,field,'Scale',1.7);plug(g,field,'Detail',3.)
  key(field.inputs['W'],'default_value',[(0,0),(.81,.71),(1.6,1.36),(2.15,2.62),(2.5,2.88)])
  ramp=node(g,'ShaderNodeValToRGB',-280,230,'Spectral gradient')
  cr=ramp.color_ramp;cr.interpolation='EASE'
  cr.elements.remove(cr.elements[1])
  for i,(pos,h) in enumerate(noise):
   el=cr.elements[0] if i==0 else cr.elements.new(pos);el.position=pos;el.color=rgb(h)
  plug(g,ramp,0,field.outputs['Fac' if 'Fac' in field.outputs else 0])
  plug(g,em,0,ramp.outputs[0])
  v=mathop(g,-510,-140,'SUBTRACT',field.outputs[0],.25)
  a=mathop(g,-275,-165,'MULTIPLY',v,opacity*3.1);a.node.use_clamp=True
 output=node(g,'ShaderNodeOutputMaterial',715,170)
 surface=em.outputs[0]
 if opacity<1 or noise:
  m.surface_render_method='BLENDED'
  m.use_transparency_overlap=True
  clear=node(g,'ShaderNodeBsdfTransparent',220,-25)
  mix=node(g,'ShaderNodeMixShader',490,180)
  plug(g,mix,0,a);plug(g,mix,1,clear.outputs[0]);plug(g,mix,2,surface)
  surface=mix.outputs[0]
 plug(g,output,0,surface)
 return m
def curve(name,points,mat,width,group='04 | Filigree',radii=None,steps=4):
 data=b.data.curves.new(name,'CURVE');data.dimensions='3D'
 data.resolution_u=steps;data.bevel_depth=width;data.bevel_resolution=1
 sp=data.splines.new('BEZIER');sp.bezier_points.add(len(points)-1)
 for i,(p,co) in enumerate(zip(sp.bezier_points,points)):
  p.co=co;p.handle_left_type='AUTO';p.handle_right_type='AUTO'
  p.radius=radii[i] if radii else max(.001,sin(pi*i/(len(points)-1))**.65)
 data.materials.append(mat)
 return obj(name,data,group)
def blade(name,fn,mat,n=48,group='03 | Tapered sails',poses=()):
 def vertices(t):
  result=[]
  for i in range(n+1):
   p,d=fn(i/n,t)
   result.extend((p-d*.5,p+d*.5))
  return result
 fs=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(n)]
 o=mesh(name,vertices(0),fs,mat,group,[(i/n,k) for i in range(n+1) for k in (0,1)])
 if poses:
  o.shape_key_add(name='Rest')
  for i,t in enumerate(poses):
   k=o.shape_key_add(name='Flow '+str(round(t*60)))
   for p,v in zip(k.data,vertices(t)):p.co=v
   vals=[(poses[i-1] if i else 0,0),(t,1)]
   if i!=len(poses)-1: vals.append((poses[i+1],0))
   key(k,'value',vals)
 return o
def orb(name,mat):
 import bmesh
 bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=80,v_segments=48,radius=1)
 m=b.data.meshes.new(name);bm.to_mesh(m);bm.free();m.materials.append(mat)
 return obj(name,m,'02 | Core')

flights=[]
def flight(o,fallback,color,alpha=1):
 flights.append((o,fallback,color,alpha))
 return o
def shards(mat,reverse=False,count=145):
 # Each point carries one random orbital offset, duration and height.
 g=b.data.node_groups.new('Dynamics | radial drag + orbital shear','GeometryNodeTree')
 g.interface.new_socket(name='Geometry',in_out='INPUT',socket_type='NodeSocketGeometry')
 g.interface.new_socket(name='Geometry',in_out='OUTPUT',socket_type='NodeSocketGeometry')
 def op(kind,a,c=None):
  args=[i for i in (a,c) if isinstance(i,b.types.NodeSocket)]
  x=max((i.node.location.x for i in args),default=-1850)+190
  y=heights.get(x,930);heights[x]=y-220
  return mathop(g,x,y,kind,a,c)
 heights={}
 def mul(a,c):return op('MULTIPLY',a,c)
 def add(a,c):return op('ADD',a,c)
 def xyz(x,y,z,i,j):
  n=node(g,'ShaderNodeCombineXYZ',i,j)
  for k,q in enumerate((x,y,z)):plug(g,n,k,q)
  return n.outputs[0]
 def rand(seed,lo,hi):
  n=node(g,'FunctionNodeRandomValue',-1700,1200-seed*325);n.data_type='FLOAT'
  for k,q in [('Min',lo),('Max',hi),('Seed',seed*373)]:plug(g,n,k,q)
  return n.outputs[0]
 line=node(g,'GeometryNodeMeshLine',740,1280);plug(g,line,'Count',count)
 t=node(g,'GeometryNodeInputSceneTime',-1700,1450).outputs['Seconds']
 u=op('FRACT',add(rand(1,0,1),mul(t,rand(2,.54,1.05))))
 h=op('SINE',mul(u,pi))
 q=mul(u,u)
 a=add(rand(3,0,tau),mul(q,6.85 if reverse else .61))
 r=mul(rand(4,2.65,5.3),add(1,mul(-.85,q)) if reverse else add(.08,mul(u,1.02)))
 position=xyz(mul(r,op('COSINE',a)),mul(r,op('SINE',a)),mul(h,rand(5,-.94,1.28) if reverse else rand(5,.4,4)),820,550)
 p=node(g,'GeometryNodeSetPosition',1080,990)
 plug(g,p,0,line.outputs[0]);plug(g,p,'Position',position)
 rock=node(g,'GeometryNodeMeshIcoSphere',910,170);plug(g,rock,'Subdivisions',1)
 paint=node(g,'GeometryNodeSetMaterial',1120,180);plug(g,paint,0,rock.outputs[0]);plug(g,paint,'Material',mat)
 small=mul(h,rand(6,.006,.034));inst=node(g,'GeometryNodeInstanceOnPoints',1540,980)
 plug(g,inst,'Points',p.outputs[0]);plug(g,inst,'Instance',paint.outputs[0])
 plug(g,inst,'Scale',xyz(mul(small,add(.8,mul(q,4.6))),small,mul(small,.55),1090,-180))
 plug(g,inst,'Rotation',xyz(0,rand(7,-.8,.8),add(a,1.7 if reverse else 0),1110,-410))
 out=node(g,'NodeGroupOutput',1780,980);plug(g,out,0,inst.outputs[0])
 o=mesh('Fragments • orbital shear',[],[],mat,'06 | Dynamics')
 o.modifiers.new('Time field','NODES').node_group=g
 return o
def wave(at,dt,hot,cool,radius=5.1):
 for k in range(15):
  a=rng.uniform(0,tau);span=rng.uniform(.48,2.1);w=rng.uniform(.026,.16)
  rr=radius*rng.uniform(.86,1.03)
  def stroke(u,t):
   th=a+u*span
   rad=rr*(1+.015*sin(th*4.3+3*t)+.026*sin(th*7-4*t))-.32*u
   wd=w*sin(pi*u)**.55*(1+.32*sin(u*28+t*7))
   return polar(th,rad,.05+.024*cos(th*3)),polar(th,wd,wd*.22)
  o=blade('Pressure edge',stroke,hot if k%4==0 else cool,32,'05 | Ground',(at,at+dt*.55,at+dt))
  scale(o,[(at,0),(at+dt*.32,.68),(at+dt*.7,.94),(at+dt,1.06)])
  spin(o,[(at,0),(at+dt,.20)])
  # Contract edge along its own normals by keying the end-of-life thickness.
  final=o.data.shape_keys.key_blocks[-1]
  for j in range(0,len(final.data),2):
   p,q=final.data[j],final.data[j+1]
   mid=(p.co+q.co)*.5;p.co=q.co=mid
  key(o,'hide_render',[(0,True),(at,False),(at+dt,True)])
def cracks(hot,shadow,at=.38):
 for i in range(15):
  a=(i+rng.random())*tau/15
  r=rng.uniform(2.5,5.1)
  pts=[polar(a+rng.uniform(-.135,.135),r*j/7,.012) for j in range(8)]
  for n,ps in enumerate((pts,[pts[4],pts[4]+polar(a+.86,.4),pts[4]+polar(a+.86,.4)+polar(a+.43,.67)])):
   for j,paint in enumerate((shadow,hot)):
    o=curve('Fracture',ps,paint,(.064 if not j else .016)/(1+n),'05 | Ground',steps=1)
    o.location.z=j*.064
    delay=at+rng.uniform(0,.08)+.09*n
    key(o.data,'bevel_factor_end',[(0,0),(delay,0),(delay+.21,1)])
    key(o.data,'bevel_factor_start',[(1.43+rng.uniform(0,.41)-.19*j,0),(2.41-.16*j,1)])
def flare(at,height,hot,tint):
 for j in range(16):
  a=tau*(j+.25*rng.random())/16
  length=(5 if j%8==0 else (2 if j%4==0 else rng.uniform(.5,1.8)))
  end=V((cos(a)*length,sin(a)*length*.4,sin(a)*length*.9))
  cross=V((-sin(a),0,cos(a)))
  o=blade('Diffraction',lambda u,t:(end*u,cross*(1-u)**3*(.28 if j%4==0 else .083)),hot if j%2==0 else tint,10,'07 | Snap')
  o.location.z=height
  scale(o,[(at-.045,0),(at+.011,1),(at+.09,.58),(at+.24,0)])
def arc(points,mat,w,at,life):
 o=curve('Discharge',points,mat,w,steps=1)
 key(o.data,'bevel_factor_end',[(0,0),(at,0),(at+.05,1)])
 key(o.data,'bevel_factor_start',[(at+life*.3,0),(at+life,1)])
 return o
def jet(ph,power):
 return [(0,ph),(.3,ph+.35*power),(.82,ph+2.1*power),(1.5,ph+4.64*power),(1.8,ph+6.38*power),(2.1,ph+10.4*power)]
def blackhole():
 camera(13.9,1.27,32)
 core=orb('Umbra • event horizon',material('Singularity','000000',0))
 inner=material('Lens • violet cusp','A124FC',1.8,.92,[(.24,'5518EB'),(.44,'AE04FF'),(.6,'F31BCE'),(.74,'FFE7FF')])
 gauze=material('Absorption layer','510AC1',1.1,.64,[(.21,'170242'),(.45,'490691'),(.61,'9D0AC8'),(.74,'EE10FC')])
 current=material('Shearing plasma','D813CA',1.8,.88,[(.21,'3C03B2'),(.445,'A202B0'),(.585,'FF0AB6'),(.74,'FFF0FF')],[(0,.45),(.32,.75),(.53,1.5),(.8,.93),(1.45,1.07),(1.98,1.45),(2.13,0)])
 hot=material('Cherenkov • caustics','FF95FC',4.5,.96)
 fine=material('Magenta rim','FB08B9',2.3,.87)
 trace=material('Intake','8007FD',1.45,.52)
 rise=[(0,.39),(.29,.68),(.67,1.45),(.91,1.51),(1.37,1.62),(1.62,1.56),(1.96,1.42),(2.1,1.17),(2.5,1.17)]
 radius=[(0,.02),(.23,.28),(.35,.41),(.71,1.13),(.92,1.09),(1.31,1.13),(1.62,1.08),(1.87,.77),(2.063,.15),(2.10,0)]
 place(core,[(t,(0,0,z)) for t,z in rise]);scale(core,radius)
 envelope=[(0,0),(.14,.1),(.32,.22),(.64,.98),(.8,1.04),(1.04,.976),(1.38,1.035),(1.63,.98),(1.9,.64),(2.08,.08),(2.12,0)]
 def wrap(o,phase,speed,tilt,ks=envelope):
  scale(o,ks);place(o,[(t,(0,0,z)) for t,z in rise]);spin(o,jet(phase,speed),tilt)
 poses=[k/60 for k in range(8,132,8)]
 # Concentric lens edge is broken into offset slivers, nearly tangent to the black core.
 for k in range(7):
  def rim(u,t):
   a=u*(2.8+.7*sin(t*6+k));w=sin(pi*u)**.48
   return polar(a,1.14+.08*u+.028*sin(a*5+t*5),.06*sin(3*a+5*t)),polar(a,(.041 if k%3==0 else .165)*w)
  o=blade('Lensing • inner lip',rim,hot if k%3==0 else inner,48,poses=poses)
  scale(o,[(t,v/1.11) for t,v in radius]);place(o,[(t,(0,0,z)) for t,z in rise])
  key(o,'rotation_euler',[(t,(.977+.035*cos(7*t+k),.025*sin(t*4),0)) for t,_ in rise])
  for block in o.data.shape_keys.key_blocks:
   for v in block.data:v.co=Euler((0,0,k*.95)).to_matrix()@v.co
  for v in o.data.vertices:v.co=Euler((0,0,k*.95)).to_matrix()@v.co
 for k in range(12):
  layer=k%3;phase=k*2.39996+.16*sin(k)
  speed=[1.14,.91,1.49][layer]*(1+.24*cos(4*k))
  outer=[4.77,3.9,2.46][layer]*(1+.083*sin(2*k))
  end=[2.2,1.51,1.08][layer]
  swing=[3.1,4.37,3.3][layer]+.46*cos(k*2)
  width=[.54,.78,.39][layer]*(1+.35*sin(k*1.2))
  tilt=.106*sin(3.89*k)+.024
  def tail(u,t,edge=0):
   a=swing*u+.071*sin(9*u+t*5+k)+.18*sin(3*t+2*u+k)
   r=outer-(outer-end)*u**.84+.139*sin(10*u-t*6+k)+.067*cos(16*u+5*t)
   z=.25*sin(1.4*a+4*t+k)+.19*(u-.65)+.085*sin(3.4*a+5*t)-.21
   w=(sin(u*pi)**.61)*width*(.99+.26*sin(u*19+t*7)+.11*sin(u*33-t*8+k))
   d=polar(a,w,.44*w*cos(11*u+t*4))
   return polar(a,r,z)+edge*d,d
  for j,mat in enumerate(([gauze,current,fine],[gauze,inner,hot],[current,fine,hot])[layer]):
   def fn(u,t):
    p,d=tail(u,t,[-.32,.13,.51][j])
    return p,d*[1.93,.85,.054+.042*sin(17*u+k+t*6)][j]
   o=blade('Intake %02d • '%k+['veil','blade','glint'][j],fn,mat,60,poses=poses)
   wrap(o,phase,speed,tilt)
   if j==1:bands.append((o,['9410F3','E716DC','FF61F2'][layer],[.65,.93,.86][layer]))
  pts=[tail(i/14,.8,.86)[0] for i in range(15)]
  o=curve('Razor filament',pts,hot if k%4==0 else trace,.009 if k%4==0 else .024)
  wrap(o,phase+.1,speed*1.06,tilt)
 for j in range(28):
  a=rng.random()*tau;t=rng.uniform(.31,1.96)
  ps=[polar(a+.096*i+rng.uniform(-.05,.05),3.65-.21*i+rng.uniform(-.21,.21),1.45+sin(i*.32+a)*.43+rng.uniform(-.14,.14)) for i in range(12)]
  arc(ps,hot,rng.uniform(.008,.021),t,.15)
 debris=shards(hot,True,212);wrap(debris,0,.27,0)
 for k in range(8):
  def floor(u,t):
   a=-3.46*u+.08*sin(u*6+3*t);r=4.6-u*3.6+.15*sin(a*4+3*t+k)
   return polar(a,r,.05+.21*u),polar(a,sin(pi*u)**.6*(.22+.16*cos(t*7+k+a*3)),0)
  o=blade('Returning current',floor,trace if k%3 else current,54,'05 | Ground',poses)
  scale(o,envelope);key(o,'rotation_euler',[(t,(0,0,x)) for t,x in jet(tau*k/8,.36+.1*sin(k))])
 wave(.31,.57,fine,trace);wave(2.085,.404,hot,inner,5.55);wave(2.145,.344,fine,trace,4.37)
 flare(2.10,1.17,hot,fine)
 return core

bands=[]
def do_study():
 if task=='study':
  comp()
  for n in (args[2:] or ['64']):
   s.frame_set(int(n));s.render.filepath=str(dest/('study'+n+'.png'))
   b.ops.render.render(write_still=True)
  sys.exit(0)
if shot=='BlackHole':
 core=blackhole()
 do_study()

# Bake local coordinates as right-handed Y-up transforms. Preserve the original
# contact, not the centroid, when matching server-reported landing positions.
def number(x):
 n=round(float(x),4)
 return str(int(n)) if n==int(n) else str(n)
def coord(p):return (p[0],p[2],-p[1])
def extent(p):return (p[0],p[2],p[1])
def lua(x):
 if isinstance(x,(list,tuple)):return '{'+','.join(map(lua,x))+'}'
 if isinstance(x,dict):return '{'+','.join(k+'='+lua(v) for k,v in x.items())+'}'
 if isinstance(x,str):return json.dumps(x)
 return number(x)
def module(data):
 path=ROOT.parents[1]/'src/client'/(shot+'Motion.lua')
 code='-- Generated with art/black-hole/forge.py. Contact-local Y-up coordinates.\nreturn '+lua(data).replace('},{','},\n{')+'\n'
 assert len(code)<196000,len(code)
 path.write_text(code)
 print(path,len(code))
def black_bake():
 frames=[];items=[dict(Color=c,Alpha=a,Frames=[]) for o,c,a in bands]
 for f in range(1,152,3):
  s.frame_set(f);dg=b.context.evaluated_depsgraph_get();t=(f-1)/60
  def pressure(at,d,r):
   p=sat((t-at)/d)
   return [r*(1-(1-p)**3),ease(at-.018,at+.03,t)*(1-ease(at+d*.37,at+d,t))]
  frames.append([core.location.z,core.scale.x,ease(0,.34,t)*(1-ease(1.97,2.115,t)),*pressure(.31,.57,5.1),*pressure(2.1,.40,5.55)])
  for item,(o,_,_) in zip(items,bands):
   eo=o.evaluated_get(dg);row=[];w=.0
   for j in range(0,121,20):
    p,q=[eo.matrix_world@eo.data.vertices[k].co for k in (j,j+1)]
    row.extend(coord((p+q)*.5));w=max(w,(p-q).length)
   item['Frames'].append(row+[w])
 module(dict(Rate=20,Frames=frames,Ribbons=items))
def flight_bake():
 s.frame_set(52)
 rows=[];centers=[];times=[]
 for o,fallback,color,opacity in flights:
  m=o.data;m.calc_loop_triangles()
  p=[v.co.copy() for v in m.vertices]
  lo=V([min(v[i] for v in p) for i in range(3)])
  hi=V([max(v[i] for v in p) for i in range(3)])
  mid=(lo+hi)*.5;centers.append(mid)
  fs=[[i+1 for i in tri.vertices] for tri in m.loop_triangles]
  rows.append(dict(V=[coord(v-mid) for v in p],F=fs,Size=extent(hi-lo),Fallback=fallback,Color=color,Alpha=opacity,Keys=[]))
  if len(m.materials)>1:
   def tint(mat):
    return ''.join('%02X'%round(sat(v)**(1/2.2)*255) for v in mat.diffuse_color[:3])
   rows[-1]['C']=[tint(m.materials[t.material_index]) for t in m.loop_triangles]
  # Pack displacement keys independently from the rigid object tracks.
  # One signed byte per component keeps the mesh library small on mobile.
  if m.shape_keys and len(m.shape_keys.key_blocks)>1:
   import base64
   morph=[]
   for block in list(m.shape_keys.key_blocks)[1:]:
    if not block.name.startswith('Flow '):continue
    delta=[v for vert,rest in zip(block.data,p) for v in coord(vert.co-rest)]
    extent_delta=max(map(abs,delta))
    if extent_delta<.001:continue
    packed=base64.b64encode(bytes(round(x*127/extent_delta)+128 for x in delta))
    morph.append([int(block.name.split()[1])/60,extent_delta,packed.decode('ascii')])
   if morph:rows[-1]['Morph']=morph
  frames={1,151}
  if o.animation_data and o.animation_data.action:
   for l in o.animation_data.action.layers:
    for st in l.strips:
     for bag in st.channelbags:
      for fc in bag.fcurves:
       frames.update(round(pt.co.x) for pt in fc.keyframe_points if 1<=pt.co.x<=151)
  times.append(frames)
 for f in range(1,152):
  s.frame_set(f)
  for j,((o,_,_,opacity),mid,row) in enumerate(zip(flights,centers,rows)):
   if f not in times[j] and (f-1)%6:continue
   mat=o.matrix_world;loc,q,sc=mat.decompose()
   a=0 if o.hide_render else opacity*sat(min(sc)*24)
   row['Keys'].append([(f-1)/60,*coord(mat@mid),q.x,q.z,-q.y,q.w,*extent(sc),a])
 for row in rows:
  keys=row['Keys']
  row['Keys']=[k for i,k in enumerate(keys) if i in (0,len(keys)-1) or not (keys[i-1][-1]==0 and k[-1]==0 and keys[i+1][-1]==0)]
 module(rows)
def export():
 s.frame_set(55);dg=b.context.evaluated_depsgraph_get()
 folder=dest/'meshes';folder.mkdir(exist_ok=True)
 sources=[o for o,_,_,_ in flights] if flights else [core]+[o for o,_,_ in bands]
 copies=[]
 b.ops.object.select_all(action='DESELECT')
 for o in sources:
  m=b.data.meshes.new_from_object(o.evaluated_get(dg))
  temp=obj(o.name+' • export',m,'99 | Transport')
  temp.matrix_world=o.matrix_world
  if o==globals().get('core'):
   temp.modifiers.new('Reduce','DECIMATE').ratio=.105
  temp.select_set(True);copies.append(temp)
 b.ops.export_scene.fbx(filepath=str(folder/(shot+'.fbx')),use_selection=True,object_types={'MESH'},bake_anim=False,add_leaf_bones=False,use_mesh_modifiers=True,axis_forward='-Z',axis_up='Y')
 for o in copies:
  m=o.data;b.data.objects.remove(o,do_unlink=True);b.data.meshes.remove(m)
 b.data.collections.remove(col('99 | Transport'))
def finish():
 comp()
 if shot=='BlackHole':black_bake()
 else:flight_bake()
 export()
 for f,name in [(1,'Gather'),(20 if shot=='BlackHole' else 25,'Strike'),(56,'Crest'),(98,'Falloff'),(127,'Release')]:
  s.timeline_markers.new(name,frame=f)
 s.frame_set(55);s.render.filepath='//frames/'
 for script in [Path(__file__),ROOT/'duo.py',ROOT/'pack.py',ROOT/'soundtrack.py']:
  if script.is_file():b.data.texts.load(str(script),internal=True)
 b.ops.wm.save_as_mainfile(filepath=str(dest/(shot+'.blend')))
 if task=='render':
  (dest/'frames').mkdir(exist_ok=True)
  if len(args)>2:s.frame_start=int(args[2])
  b.ops.render.render(animation=True)
if shot=='BlackHole':finish()

def solar():
 camera(14.1,1.19,22)
 ivory=material('Sunfire • lance','FFF3AB',4.1)
 gold=material('Solar filament','FFAC1B',2.8,.93)
 scarlet=material('Oxblood','98082E',1.2,.86)
 ember=material('Fourfold flame','FF4523',1.68,.97,[(.23,'84051E'),(.42,'F72A08'),(.56,'FF8804'),(.71,'FFFC50')],[(0,.32),(.41,1.71),(.77,.96),(1.25,1.24),(1.7,.8),(2.23,.12)])
 quill=material('Corona','FFCE35',2.4,.94,[(.2,'FF0301'),(.44,'FF9A10'),(.56,'FFE252'),(.73,'FFFFC8')])
 coal=material('Afterburn','320824')
 # The strike is preceded by a single spearpoint hanging point-down.
 for i in range(4):
  side=i%2
  def point(u,t):
   a=u*3.8+t*1.48+i*2.1
   return polar(a,(.06 if i==0 else .48+.14*i)*sin(pi*u)**.69,u*(4.81-.44*i)),V((.17 if i==0 else .33,.19,0))*sin(pi*u)**.51
  o=blade('Blade of dawn',point,ivory if i%2==0 else quill,24,poses=[.33,.7,.97,1.27,1.63])
  place(o,[(0,(0,0,3.4)),(.22,(0,0,2.8)),(.40,(0,0,0)),(.62,(0,0,.07)),(1.4,(0,0,.3)),(1.86,(0,0,2.36))])
  scale(o,[(0,0),(.26,.41),(.4,1.06),(.63,.89),(.89,1),(1.37,.62),(1.74,0)])
  spin(o,[(0,0),(.4,1.6),(1.58,7.1)])
  flight(o,'Fang','FFED90' if not side else 'FF8116')
 # A pair of wings opens feather by feather and rolls back with a travelling delay.
 for side in [-1,1]:
  for j in range(7):
   a=j/6;delay=.4+.036*j
   L=5.21-1.56*a+.18*sin(j*2.35)
   def feather(u,t):
    x=side*L*(u**.96)
    z=u*(2.93-3.83*a)+(1-a)*.98*sin(pi*u*1.84)*(.4+.61*cos(4*t+2*a))+.71*sin(pi*u)-.37*sin((2.8+.33*a)*pi*u)+.31*sin(6*u-4*t+2*a)*u
    y=(a-.42)*1.6*u+.62*sin(u*pi+.3)*u+.06*sin(t*9+u*4)
    wd=(.73-.17*a)*sin(pi*u)**.65*(1.06+.14*cos(u*11+t*3))
    return V((x,y,z)),V((-side*.14*wd,.28*wd,wd))
   def choreography(o):
    place(o,[(delay,(0,0,.68)),(delay+.24,(0,0,1.66)),(1.23,(0,0,1.96)),(1.55+a*.1,(0,0,1.32)),(1.98+a*.18,(side*(2.15+a),.68*a,3.92-a*2.5))])
    key(o,'rotation_euler',[(q,(.14*sin(q*4),side*ang,side*.1*cos(q*3))) for q,ang in [(delay,-.61),(delay+.3,-.058),(1.12,.056),(1.41,.15),(1.7,-.10),(2.13,-.41)]])
    scale(o,[(delay,0),(delay+.32,1.045),(delay+.54,.97),(1.38,1.026),(1.66+.1*a,.81),(1.96+a*.22+.075*sin(j*2.35),0)])
   for k,paint in enumerate([scarlet,ember,quill]):
    def crest(u,t):
     p,d=feather(u,t)
     return p+d*[-.29,0,.33][k]+V((0,.065-.09*k,0)),d*[1.1,.98,.23][k]
    o=blade('Pinion %02d'%j,crest,paint,21,poses=[.41,.77,1,1.43,1.7,2.1])
    choreography(o)
    if k==1 or (k==2 and j%2==0):flight(o,'Scythe',('FF5319' if j%2==0 else 'F22007') if k==1 else 'FFEC67',.94)
   o=curve('Plume • gold leaf',[feather(i/12,.75)[0]+V((0,-.27,.049)) for i in range(13)],ivory if not j%3 else gold,.023)
   choreography(o)
 for j in range(12):
  angle=j*2.4
  def peel(u,t):
   th=angle+u*1.87+.11*sin(u*12+6*t);r=.36+4.66*u
   return polar(th,r,.1+sin(pi*u)**2*.23+u**5*(.58+j%4*.38)),polar(th,-.46*sin(pi*u),.24*sin(pi*u))
  o=blade('Sunspot • echo',peel,ember if j%2 else gold,29,poses=[.41,.87,1.27,1.71])
  scale(o,[(.4+j*.018,0),(.81+.05*(j%4),1),(1.38,1.06),(1.78+.03*j,0)])
  spin(o,[(.4,0),(.8,1.68),(1.6,2.48),(2.1,3.25)])
 for j in range(42):
  t=rng.uniform(.42,1.5)
  angle=rng.random()*tau
  r=rng.uniform(1.1,5)
  top=rng.uniform(.74,2.91)
  p=polar(angle,r)
  pts=[polar(angle-.65*(1-u),r*(.6+.39*u),top*u*u) for u in [i*.125 for i in range(9)]]
  o=curve('Ascending ember',pts,gold if j%3 else ivory,rng.uniform(.008,.04))
  key(o.data,'bevel_factor_end',[(t,0),(t+.32,1)])
  key(o.data,'bevel_factor_start',[(t+.077,0),(t+.48,1)])
 cracks(gold,coal);wave(.39,.97,gold,ember);flare(.40,.48,ivory,gold)
 return ivory
def spray(mat):
 o=shards(mat,False,165)
 key(o,'scale',[(.38,(0,)*3),(.77,(.82,.82,1.03)),(1.35,(1.,1.,.95)),(1.96,(.79,.79,.56)),(2.4,(0,)*3)])
if shot=='SolarVerdict':
 spray(solar());do_study();finish()

def winter():
 camera(15.25,1.28,23)
 sapphire=material('Deep refraction','07145A')
 cobalt=material('Cold caustic','0D44BF',1.32)
 mid=material('Marbled blue','167EFF',1.21,.96,[(.3,'0B2988'),(.465,'0C61C4'),(.64,'25ABFF'),(.72,'ADFFFF')])
 ref=material('Clear facet','29BCFF',1.36,.83)
 aqua=material('Aqua facet','58ECFF',1.64)
 edge=material('Rime','B6FFFF',2.48)
 core=material('Silver vein','F0FFFF',4.35,.96)
 ice=[sapphire,cobalt,mid,ref,aqua,edge]
 def splinter(j,origin,a,lean,length,wide,birth):
  # Cleave each spear in asymmetrical tiers. Incline alternate tips.
  m=5;twist=rng.random()
  pts=[];faces=[];shades=[];uv=[]
  for tier,(w,h) in enumerate([(.31,0),(1,.53),(.73,.77),(.02,1)]):
   for i in range(m):
    th=i*tau/m+twist+.15*tier
    v=polar(th,w*wide*(1+.13*sin(i*3.9+j)),length*(h+(.065*cos(i*2+j) if tier in [1,2] else 0)))
    v.x+=wide*(.18*sin(j)*h+.16*tier*h)
    pts.append(v);uv.append((i/m,h))
    if tier:
     d=(tier-1)*m+i;q=(tier-1)*m+(i+1)%m
     faces.extend([(d,q,q+m),(d,q+m,d+m)])
     shades.extend([(i*2+j+tier)%4, min(5,(i+j*2)%4+tier-1)])
  o=mesh('Shard %02d'%j,pts,faces,sapphire,'02 | Frost choir',uv)
  for mat in ice[1:]:o.data.materials.append(mat)
  for f,v in zip(o.data.polygons,shades):f.material_index=v
  e=1.39+.32*rng.random();k=rng.uniform(-.08,.08)
  def ride(sh):
   scale(sh,[(birth,0),(birth+.19,1.07),(birth+.29,.94),(birth+.43,1),(e,1.02),(e+.13,.85),(e+.47,0)])
   place(sh,[(birth,origin),(e,origin),(e+.4,origin+polar(a,1.1,1.41))])
   key(sh,'rotation_euler',[(birth,(k,lean-.17,a-.26)),(birth+.22,(k,lean+.02,a)),(birth+.44,(k,lean,a)),(e,(k,lean,a+.04)),(e+.48,(k+.33,lean+.45,a+.36))])
  ride(o);flight(o,'Crystal',['0B63EC','237CCD','0FB7FF','4DD8F9'][j%4],.99)
  for i in range(5):
   o=curve('Glacier • bright bevel',[pts[i+m*l]*1.008 for l in range(4)],edge if (i+j)%3 else core,.014 if j<10 else .008,steps=1)
   ride(o)
  for n in range(3):
   pts2=[]
   for k2 in range(10):
    z=k2*.097
    pts2.append(polar(n*2.094+rng.uniform(-.12,.12),wide*(.48+.67*sin(pi*z))*rng.uniform(.83,1.18),length*z+rng.uniform(-.06,.06)))
   o=curve('Veins • fractal',pts2,edge,.011,steps=1)
   ride(o)
   key(o.data,'bevel_factor_end',[(birth,0),(birth+.49,1)])
 splinter(0,V((0,.08,0)),0,-.1,5.23,.61,.4)
 for j in range(1,12):
  a=tau*(j-1)/11+.04*rng.random()
  lean=.32+.62*rng.random()+(.27 if sin(a)<-.24 else 0)
  length=rng.uniform(3.18,4.54)
  splinter(j,polar(a,.5,0),a,lean,length,rng.uniform(.32,.54),.42+.018*j)
 for j in range(12,24):
  a=tau*(j-12)/12+.22
  splinter(j,polar(a,.99,0),a,rng.uniform(.93,1.34),rng.uniform(1.85,3.5),rng.uniform(.19,.32),.52+.024*(j-12))
 # A falling prism anticipates the upward fracture.
 for i in range(5):
  pts=[polar(i*tau/5,.29,.74),polar((i+1)*tau/5,.29,.74),V((0,0,1.24)),V((0,0,0))]
  o=mesh('Seed facet',pts,[(0,1,2),(1,0,3)],ice[i+1],'01 | Intake')
  place(o,[(0,(0,0,1.1)),(.2,(0,0,2.1)),(.4,(0,0,.02))])
  spin(o,[(0,0),(.24,1.4),(.4,3.91)])
  scale(o,[(0,0),(.21,1.15),(.38,.91),(.44,0)])
  flight(o,'Crystal',['1E8FEF','1BBCFF','A6F9FF','50DEFF','218AEF'][i])
 for i in range(15):
  a=tau*i/15
  def gust(u,t):
   th=a+u*1.5+t*.24;r=4.49-.88*u+.22*sin(u*4+t*5+i)
   return polar(th,r,.32+.34*sin(u*5+6*t+i)*sin(pi*u)),polar(th,.27*sin(u*pi),.16*sin(u*pi))
  o=blade('Drifting snow',gust,ref if i%2 else edge,32,poses=[.45,1,1.43,1.96,2.33])
  scale(o,[(.42+.033*i,0),(.79+.036*i,1),(1.64,.91),(1.96+.03*i,0)])
  spin(o,[(.39,0),(1.07,2.1),(1.72,2.66),(2.4,5.3)])
 for j in range(45):
  a=rng.random()*tau;birth=.53+rng.random()*.42
  p=polar(a,rng.uniform(1.65,4.86),rng.uniform(.6,2.41))
  tip=V((0,0,rng.uniform(.14,.52)))
  o=mesh('Diamantine spray',[tip,-tip*.42,V((.071,0,0)),V((-.068,0,0)),V((0,.06,0))],[(0,2,4),(1,2,3),(0,2,3),(1,4,3)],aqua if j%3 else core,'06 | Dynamics')
  place(o,[(birth,p*.2),(birth+.4,p+V((0,0,1.49))),(birth+1.14,p*1.1)])
  spin(o,[(birth,a),(birth+1.2,a+6.1)],a*.81)
  scale(o,[(birth,0),(birth+.31,1),(birth+1.14,0)])
 cracks(edge,sapphire);wave(.39,.72,core,mid);wave(1.45,1.01,edge,ref,4.83);flare(.39,.41,core,ref)
 return edge
if shot=='GlacierChoir':
 spray(winter());do_study();finish()
if shot in ('Riptide','Stormforge'):
 exec((ROOT/'duo.py').read_text(),globals())
 spray(material('Atomized spray','B0FFFF' if shot=='Riptide' else 'FFE9A6',2.7))
 if shot=='Stormforge':cracks(material('Fissures','F6BB44',2.51),material('Vitrified','16082E'))
 do_study();finish()
