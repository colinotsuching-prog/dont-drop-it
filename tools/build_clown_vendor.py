"""Original Pip balloon seller. Blender source, GLB, FBX and local mesh manifest."""
import bpy, math, json
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'art'
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def v(p):return Vector((p[0],-p[2],p[1]))
palette={'cream':'FFF5DE','teal':'49B9BC','purple':'8F75CB','yellow':'FFD25B','red':'EE566C','ink':'30364C','white':'FFFFFF','rose':'F7A5AF','blue':'69C9EF','mint':'82DBAC'}
materials={};parts=[]
def linear(x):return x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4
for name,hex in palette.items():
 c=[int(hex[i:i+2],16)/255 for i in (0,2,4)]
 m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*map(linear,c),1);p.inputs['Roughness'].default_value=.32
 materials[name]=m
def finish(o,name,group,mat):
 o.name=group+'__'+name;o['group']=group;o.data.materials.append(materials[mat]);parts.append(o)
 for p in o.data.polygons:p.use_smooth=True
 return o
def oval(name,p,s,mat,group='Body',segments=20,rings=12):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,location=v(p))
 o=bpy.context.object;o.scale=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 return finish(o,name,group,mat)
def block(name,p,s,mat,group='Body',bevel=.16):
 bpy.ops.mesh.primitive_cube_add(size=1,location=v(p));o=bpy.context.object;o.scale=(s[0],s[2],s[1]);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
 mod=o.modifiers.new('Soft tailored edges','BEVEL');mod.width=bevel;mod.segments=3;bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=mod.name)
 return finish(o,name,group,mat)
def tube(name,points,radius,mat,group='Body'):
 c=bpy.data.curves.new(name,'CURVE');c.dimensions='3D';c.resolution_u=8;c.bevel_depth=radius;c.bevel_resolution=2;c.use_fill_caps=True
 spline=c.splines.new('BEZIER');spline.bezier_points.add(len(points)-1)
 for b,p in zip(spline.bezier_points,points):b.co=v(p);b.handle_left_type='AUTO';b.handle_right_type='AUTO'
 o=bpy.data.objects.new(name,c);bpy.context.collection.objects.link(o);bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.convert(target='MESH');o.select_set(False)
 return finish(o,name,group,mat)
def limb(name,a,b,r,mat,group):
 o=oval(name,tuple((Vector(a)+Vector(b))*.5),(r,(Vector(a)-Vector(b)).length*.5+r*.4,r),mat,group)
 o.rotation_euler=(v(b)-v(a)).to_track_quat('Z','Y').to_euler();return o
# Deliberately readable at normal Roblox avatar scale: 5.6 studs to the hairline.
block('overalls',(0,3.15,0),(1.78,1.85,1.02),'purple',bevel=.32)
block('sunshine shirt',(0,3.9,0),(1.72,.6,.95),'yellow',bevel=.22)
for x in (-.48,.48):
 block('trouser leg',(x,1.55,0),(.78,1.75,.82),'teal',bevel=.22)
 block('cuff',(x,.84,0),(.86,.28,.9),'cream',bevel=.1)
 oval('oversized shoe',(x,.36,-.29),(.53,.32,.88),'red','Feet')
 block('shoe sole',(x,.15,-.29),(1.02,.17,1.66),'ink','Feet',.08)
 for z in (-.51,-.32,-.13):tube('shoe lace',[(x-.24,.62,z),(x,.67,z-.025),(x+.24,.62,z)],.035,'cream','Feet')
 block('suspender',(x,3.45,-.52),(.18,1.38,.1),'cream',bevel=.07)
 oval('brass button',(x,3.15,-.6),(.11,.11,.055),'yellow',segments=12,rings=8)
block('pocket',(0,2.88,-.55),(.7,.43,.12),'teal',bevel=.12)
for y in (2.38,3.65):oval('pom pom',(0,y,-.62),(.18,.18,.17),'red',segments=16,rings=10)
# A raised waving hand and a relaxed hand holding the balloon bouquet.
limb('right sleeve',(1,3.9,0),(1.5,4.25,0),.37,'yellow','Wave')
limb('right forearm',(1.5,4.25,0),(1.86,4.85,-.02),.29,'cream','Wave')
oval('glove',(1.99,5.1,-.02),(.33,.4,.22),'white','Wave')
for i in range(4):oval('glove finger',(1.76+i*.14,5.42,-.02),(.085,.25,.14),'white','Wave',12,8)
oval('glove thumb',(2.32,5.1,-.04),(.21,.13,.15),'white','Wave',12,8)
limb('left sleeve',(-1,3.9,0),(-1.38,3.5,0),.37,'yellow','Body')
limb('left forearm',(-1.38,3.5,0),(-1.65,3.05,-.15),.28,'cream','Body')
oval('holding glove',(-1.68,2.93,-.2),(.29,.31,.23),'white')
# Sculpted ruff, bow tie and a cheerful, painted face.
for i in range(16):
 a=i*math.tau/16;oval('ruff petal',(math.cos(a)*.7,4.16+math.sin(a*2)*.035,math.sin(a)*.55),(.24,.13,.21),'cream','Head',12,8)
for x in (-.3,.3):oval('bow wing',(x,4.12,-.7),(.34,.23,.13),'teal','Head')
oval('bow knot',(0,4.12,-.78),(.14,.15,.12),'yellow','Head')
oval('face',(0,4.97,0),(.78,.76,.64),'cream','Head',32,20)
oval('muzzle',(0,4.67,-.55),(.5,.28,.15),'white','Head')
for x in (-.3,.3):
 oval('eye',(x,5.12,-.59),(.105,.16,.07),'ink','Head',16,12)
 oval('eye glint',(x-.025,5.17,-.65),(.032,.047,.025),'white','Head',12,8)
 oval('cheek',(x*1.65,4.79,-.51),(.16,.11,.05),'rose','Head',16,10)
 tube('eyebrow',[(x-.13,5.36,-.54),(x,5.4,-.58),(x+.13,5.36,-.54)],.035,'purple','Head')
oval('red nose',(0,4.99,-.77),(.205,.19,.2),'red','Head')
tube('smile',[(-.27,4.63,-.689),(0,4.52,-.711),(.27,4.63,-.689)],.036,'ink','Head')
for side in (-1,1):
 for i in range(7):
  a=(i-3)*.37;oval('cotton candy curl',(side*(.71+.09*math.cos(a)),5.03+math.sin(a)*.48,.1+math.cos(a)*.12),(.23,.25,.26),'red','Head',16,10)
oval('hat brim',(-.13,5.66,.04),(.55,.11,.48),'teal','Head')
block('hat crown',(-.13,5.94,.04),(.72,.5,.64),'teal','Head',.12)
block('hat ribbon',(-.13,5.8,-.29),(.73,.13,.08),'cream','Head',.04)
oval('hat pom',(-.13,6.26,.04),(.17,.17,.17),'yellow','Head',16,10)
for i,(p,col) in enumerate([((-2.5,7.35,-.1),'red'),((-1.45,8.3,.3),'yellow'),((-3.4,8.25,.4),'blue'),((-2.48,9.05,.65),'mint')]):
 oval('balloon '+str(i),p,(.56,.75,.56),col,'Balloons',24,16)
 oval('balloon knot '+str(i),(p[0],p[1]-.77,p[2]),(.09,.12,.07),col,'Balloons',12,8)
 tube('balloon silk '+str(i),[(-1.68,2.96,-.2),(-1.8-i*.1,4.4,-.1),(p[0]-.13,6,p[2]),(p[0],p[1]-.8,p[2])],.018,'cream','Balloons')
# Keep separate animation groups, merge only by material within each group.
buckets={}
for o in parts:buckets.setdefault((o['group'],o.data.materials[0].name),[]).append(o)
exported=[]
for (group,mat),items in buckets.items():
 bpy.ops.object.select_all(action='DESELECT')
 for o in items:o.select_set(True)
 bpy.context.view_layer.objects.active=items[0];bpy.ops.object.join();o=bpy.context.object;o.name=f'{group}__{mat}';o.data.name=o.name;exported.append(o)
bpy.ops.object.select_all(action='DESELECT')
report=[]
for o in exported:
 o.select_set(True);o.data.calc_loop_triangles();report.append({'name':o.name,'triangles':len(o.data.loop_triangles),'material':o.data.materials[0].name})
assert max(o['triangles'] for o in report)<20000
bpy.ops.export_scene.gltf(filepath=str(OUT/'ClownVendor.glb'),export_format='GLB',use_selection=True,export_apply=True,export_yup=True)
bpy.ops.export_scene.fbx(filepath=str(OUT/'ClownVendor.fbx'),use_selection=True,object_types={'MESH'},apply_unit_scale=True,axis_forward='-Z',axis_up='Y',bake_anim=False)
(OUT/'ClownVendor-report.json').write_text(json.dumps({'name':'Pip the balloon seller','meshes':report,'mesh_count':len(report),'triangles':sum(x['triangles'] for x in report),'avatar_reference_height':5.6,'source_units':'1 authored unit = 1 stud in the local authoring importer','orientation':'Face points toward Roblox -Z; raised hand at +X; balloon bouquet at -X','palette':palette,'animation_pivots':{'Head':[0,4.15,0],'Wave':[.94,3.9,0],'Balloons':[-1.68,2.96,-.2]},'cloud_asset_id':None},indent=2))
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=True
scene.world.color=(.3,.3,.3)
bpy.ops.object.light_add(type='AREA',location=v((4,10,-8)));bpy.context.object.data.energy=950;bpy.context.object.data.shape='DISK';bpy.context.object.data.size=6
bpy.ops.object.light_add(type='AREA',location=v((-5,6,-1)));bpy.context.object.data.energy=600;bpy.context.object.data.size=5
bpy.ops.object.camera_add(location=v((10,8,-19)));camera=bpy.context.object;camera.rotation_euler=(v((-.7,4.5,0))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';camera.data.ortho_scale=11;scene.camera=camera
scene.render.resolution_x=900;scene.render.resolution_y=1000;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'ClownVendor-preview.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'ClownVendor.blend'));bpy.ops.render.render(write_still=True)
print('PIP_EXPORTED',len(report),sum(x['triangles'] for x in report),flush=True)
