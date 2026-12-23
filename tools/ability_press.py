"""Blender source for the club's mechanical ability dispenser. Roblox stud units."""
import bpy, bmesh, math, sys
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
base=Path(__file__).resolve().parents[1]
out=base/'art/station'
out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
ink='1C2839'; blue='405E80'; trim='859EB6'; cream='F2EADF'; gold='D79C45'; honey='F3C66E'; black='101A2A'
ice='C6E9F7'; lamp='FFF2C1'; glass='A9DEF5'; red='D85C50'
def convert(c):
 def lin(t):return ((t+.055)/1.055)**2.4 if t>.04045 else t/12.92
 return tuple(lin(i/255)for i in bytes.fromhex(c))+(1,)
def mat(c):
 if c in bpy.data.materials:return bpy.data.materials[c]
 m=bpy.data.materials.new(c);m.diffuse_color=convert(c);m.use_nodes=True
 n=m.node_tree.nodes.get('Principled BSDF')
 n.inputs['Base Color'].default_value=convert(c)
 n.inputs['Metallic'].default_value=.55 if c in (gold,honey,trim) else .08
 n.inputs['Roughness'].default_value=.26 if c in (red,blue,trim) else .39
 if c==glass:n.inputs['Alpha'].default_value=.17
 if c in (lamp,ice):
  n.inputs['Emission Color'].default_value=convert(c)
  n.inputs['Emission Strength'].default_value=2
 return m
def group(label):
 global folder
 folder=bpy.data.collections.new(label);scene.collection.children.link(folder)
def vec(x,y,z):return Vector((x,-z,y))
def finish(name,c,bevel=0,smooth=False):
 o=bpy.context.object;o.name=name
 for col in list(o.users_collection):col.objects.unlink(o)
 folder.objects.link(o);o.data.materials.append(mat(c))
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 if bevel:
  b=o.modifiers.new('Molded chamfer','BEVEL');b.width=bevel;b.segments=3 if bevel>.11 else 2;b.harden_normals=True
  n=o.modifiers.new('Weighted normals','WEIGHTED_NORMAL');n.keep_sharp=True
 if smooth:
  for f in o.data.polygons:f.use_smooth=True
 return o
native=[]
def record(name,shape,pos,dims,c):
 native.append('{"%s","%s",Vector3.new(%s),Vector3.new(%s),"%s"}'%(name,shape,','.join('%.4g'%v for v in pos),','.join('%.4g'%v for v in dims),c))
def box(name,pos,dims,c,b=.08):
 record(name,'Block',pos,dims,c)
 bpy.ops.mesh.primitive_cube_add(size=1,location=vec(*pos))
 o=bpy.context.object;o.scale=(dims[0],dims[2],dims[1])
 return finish(name,c,b)
def disk(name,pos,r,h,c,front=False,b=.035,n=32):
 if name!='Handle':record(name,'Front' if front else ('Axle' if name=='Axle' else 'Post'),pos,(h,2*r,2*r),c)
 bpy.ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=h,location=vec(*pos),rotation=(pi/2 if front else 0,0,0))
 return finish(name,c,b,True)
def arch(name,pos,r,t,c,front=True):
 bpy.ops.mesh.primitive_torus_add(major_segments=40,minor_segments=8,major_radius=r,minor_radius=t,location=vec(*pos),rotation=(pi/2 if front else 0,0,0))
 return finish(name,c,0,True)
def bulb(name,pos,dims,c):
 record(name,'Ball',pos,[2*v for v in dims],c)
 bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=14,location=vec(*pos));o=bpy.context.object;o.scale=(dims[0],dims[2],dims[1])
 return finish(name,c,0,True)
def bar(name,a,b,r,c):
 d=vec(*b)-vec(*a);v=(vec(*a)+vec(*b))*.5
 o=disk(name,(v.x,v.z,-v.y),r,d.length,c,b=.025,n=16);o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
def crest(x,y,z,s):
 # Extruded custom balloon emblem with crimp, flared knot and enamel glint.
 bulb("Emblem • envelope",(x,y,z),(.42*s,.48*s,.11*s),honey)
 disk("Crimp",(x,y-.48*s,z),.078*s,.108*s,gold,b=.008,n=12)
 bpy.ops.mesh.primitive_cone_add(vertices=12,radius1=.129*s,radius2=.05*s,depth=.16*s,location=vec(x,y-.56*s,z))
 finish('Seal',gold,.009)
 bulb("Polish",(x+.15*s,y+.17*s,z+.096*s),(.066*s,.119*s,.021*s),cream)
group('01  |  Porcelain console')
box('Shadow plinth',(0,.24,0),(8.35,.44,4.56),black,.18)
box('Lower bumper',(0,.54,0),(8.7,.43,4.88),blue,.17)
box('Cabinet shell',(0,1.55,0),(8.35,2.17,4.6),cream,.31)
box('Inlaid face',(0,1.53,2.29),(7.35,1.58,.14),ink,.068)
box('Table edge',(0,2.65,0),(8.85,.46,4.96),ink,.17)
box('Brass reveal',(0,2.89,0),(8.47,.10,4.79),gold,.048)
box('Rail',(0,2.99,0),(8.47,.16,4.7),blue,.07)
box('Delivery slot',(0,1.49,2.43),(2.64,1.27,.29),gold,.13)
box('Delivery shadow',(0,1.51,2.59),(2.35,1,.14),black,.069)
box('Delivery flap',(0,1.69,2.65),(2.16,.53,.13),blue,.055)
box('Grip',(0,1.55,2.74),(1.16,.075,.13),trim,.03)
crest(2.32,1.55,2.44,.99)
disk('Token escutcheon',(-2.3,1.57,2.39),.51,.13,trim,True)
disk('Token receiver',(-2.3,1.57,2.5),.39,.14,gold,True)
box('Token slit',(-2.3,1.57,2.59),(.11,.54,.08),black,.034)
for side in (-1,1):
 for j in range(3):
  box('Side fins',(side*3.16,1.22+j*.31,2.38),(.47,.105,.08),trim,.03)
 for j in range(4):
  box('Louvers',(side*4.18,1.38+j*.22,0),(.067,.093,2.42),blue,.016)
group('02  |  Stamped carousel')
for y,r,c,h in [(3.16,2.28,black,.21),(3.38,2.16,gold,.24),(3.57,2.05,cream,.16),(3.69,1.92,lamp,.11)]:
 disk('Pedestal',(0,y,-.12),r,h,c,b=.04)
disk('Velvet stage',(0,3.75,-.12),1.75,.11,ink,b=.035)
disk('Projector',(0,3.84,-.12),.93,.12,blue,b=.036)
arch('Projector trim',(0,3.92,-.12),.74,.042,ice,False)
disk('Enamel roundel',(0,5.74,-1.09),2.33,.5,ink,True,.12,48)
disk('Recessed backing',(0,5.74,-.8),2.14,.16,blue,True,.067,48)
arch('Brushed bezel',(0,5.74,-.664),2.19,.115,gold)
arch('Warm inset',(0,5.74,-.657),1.89,.048,lamp)
for j in range(20):
 a=j*2*pi/20
 disk('Rivet',(2.045*cos(a),5.74+2.045*sin(a),-.63),.051,.052,honey,True,.006,10)
# A clear front half dome keeps the floating printed cards readable.
bulb('Optical dome',(0,5.57,.02),(2.05,2.11,1.87),glass)
disk('Canopy mount',(0,7.62,0),.7,.19,gold)
disk('Top cap',(0,7.77,0),.56,.20,blue)
bulb('Beacon',(0,7.94,0),(.3,.25,.3),lamp)
group('03  |  Flanking projectors')
for side in [-1,1]:
 x=side*3.22
 for y,r,h,c in [(3.16,.84,.22,ink),(3.35,.7,.21,trim),(3.5,.56,.11,lamp)]:
  disk('Optic',(x,y,.5),r,h,c,b=.036)
 box('Pylon',(x,4.67,-1.08),(1.68,3.5,.95),blue,.23)
 for j in range(3):
  box('Signal',(x,5.15+.29*j,-.58),(.95,.125,.11),honey if j!=1 else lamp,.04)
 for j in range(2):
  disk('Riser',(x,3.79+j*.24,-.56),.105,.155,trim,True,.018,16)
group('04  |  Lever')
disk('Axle',(-4.21,2.1,-.04),.56,.95,blue).rotation_euler[1]=pi/2
bar('Handle',(-4.6,2.09,-.04),(-5.32,4.54,.06),.109,honey)
bulb('Hub',(-4.6,2.09,-.04),(.36,.36,.36),gold)
bulb('Knob',(-5.32,4.54,.06),(.478,.478,.478),red)
for obj in scene.objects:
 if obj.type!='MESH' or obj.data.uv_layers:continue
 uv=obj.data.uv_layers.new()
 for loop in obj.data.loops:
  co=obj.data.vertices[loop.vertex_index].co;uv.data[loop.index].uv=(co.x*.33,co.z*.33)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
for ob in scene.objects: ob.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(out/'AbilityPress.glb'),export_format='GLB',use_selection=True,export_apply=True,export_yup=True)
world=bpy.data.worlds.new("Slate");scene.world=world;world.color=(.23,.27,.35)
(base/'src/server/PressSurfaces.lua').write_text('-- Generated from the same parts for devices without editable mesh support.\nreturn {\n '+',\n '.join(native)+'\n}\n')
def look(o,at):o.rotation_euler=(vec(*at)-o.location).to_track_quat('-Z','Y').to_euler()
for pos,pow,size in [((5,13,6),1150,6),((-7,8,4),840,6),((3,9,-5),1230,4)]:
 bpy.ops.object.light_add(type='AREA',location=vec(*pos));o=bpy.context.object;o.data.energy=pow;o.data.shape='DISK';o.data.size=size;look(o,(0,4,0))
bpy.ops.object.camera_add(location=vec(9.2,8,22));scene.camera=bpy.context.object;look(scene.camera,(0,4.12,0))
scene.camera.data.type='ORTHO';scene.camera.data.ortho_scale=14.15
scene.render.resolution_x=1050;scene.render.resolution_y=816;scene.render.resolution_percentage=100
scene.render.engine='CYCLES';scene.cycles.samples=9;scene.cycles.max_bounces=4;scene.cycles.use_denoising=True
scene.render.film_transparent=False
scene.render.filepath=str(out/'Press.png')
bpy.ops.wm.save_as_mainfile(filepath=str(out/'AbilityPress.blend'))
bpy.ops.render.render(write_still=True)
