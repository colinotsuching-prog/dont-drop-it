"""Blender QA of sampled vault directions and a five-pose R15 contact sheet."""
import bpy,json,math
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art/animations/Quaternius'
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.context.scene.render.fps=30
bpy.ops.import_scene.gltf(filepath=str(OUT/'safetyvault.glb'))
source=next(o for o in bpy.data.objects if o.type=='ARMATURE')
data=json.loads((ROOT/'src/shared/VaultMotionData.lua').read_text().split('[==[')[1].split(']==]')[0])
mapping=[('LowerTorso',None,'pelvis'),('UpperTorso','LowerTorso','spine_03'),('Head','UpperTorso','Head'),
 ('LeftUpperArm','UpperTorso','upperarm_l'),('LeftLowerArm','LeftUpperArm','lowerarm_l'),('LeftHand','LeftLowerArm','hand_l'),
 ('RightUpperArm','UpperTorso','upperarm_r'),('RightLowerArm','RightUpperArm','lowerarm_r'),('RightHand','RightLowerArm','hand_r'),
 ('LeftUpperLeg','LowerTorso','thigh_l'),('LeftLowerLeg','LeftUpperLeg','calf_l'),('LeftFoot','LeftLowerLeg','foot_l'),
 ('RightUpperLeg','LowerTorso','thigh_r'),('RightLowerLeg','RightUpperLeg','calf_r'),('RightFoot','RightLowerLeg','foot_r')]
convert=Matrix(((-1,0,0),(0,0,1),(0,1,0)))
maximum=0;poses=[];root=[]
for f,row in enumerate(data['Frames']):
 bpy.context.scene.frame_set(f);world={}
 for i,(name,parent,bone_name) in enumerate(mapping):
  x,y,z,w=row[i*4:i*4+4];q=Quaternion((w,x,y,z));q.normalize()
  world[name]=world[parent]@q if parent else q
  if 'Foot' not in name:
   canonical=Vector((0,1 if name in ('LowerTorso','UpperTorso','Head') else -1,0))
   target_direction=world[name]@canonical
   bone=source.pose.bones[bone_name]
   original_direction=convert@source.matrix_world.to_3x3()@(bone.tail-bone.head).normalized()
   maximum=max(maximum,math.degrees(target_direction.angle(original_direction)))
 poses.append(world)
 root.append((convert@(source.matrix_world@source.pose.bones['pelvis'].matrix).translation).y)
assert maximum<.15, f'Bone direction mismatch: {maximum}'
report=json.loads((OUT/'retarget-report.json').read_text())
report['max_source_direction_error_degrees']=maximum
report['source_apex_phase']=root.index(max(root))/(len(root)-1)
report['normal_playback_seconds']=.66;report['quick_playback_seconds']=.5
(OUT/'retarget-report.json').write_text(json.dumps(report,indent=2)+'\n')

for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
def material(name,color):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);return m
blue=material('Vault blue',(.1,.45,.8));skin=material('Head',(.95,.75,.44));dark=material('Legs',(.14,.2,.3))
floor=material('Floor',(.065,.085,.12))
heads={'LowerTorso':(0,2.9,0),'UpperTorso':(0,3.6,0),'Head':(0,4.85,0),
 'LeftUpperArm':(-1.2,4.2,0),'LeftLowerArm':(-1.2,3.25,0),'LeftHand':(-1.2,2.35,0),
 'RightUpperArm':(1.2,4.2,0),'RightLowerArm':(1.2,3.25,0),'RightHand':(1.2,2.35,0),
 'LeftUpperLeg':(-.5,2.65,0),'LeftLowerLeg':(-.5,1.5,0),'LeftFoot':(-.5,.4,0),
 'RightUpperLeg':(.5,2.65,0),'RightLowerLeg':(.5,1.5,0),'RightFoot':(.5,.4,0)}
def box(name,pos,size,q,mat):
 bpy.ops.mesh.primitive_cube_add(size=1,location=convert.transposed()@pos)
 o=bpy.context.object;o.name=name;o.dimensions=(size[0],size[2],size[1]);o.rotation_mode='QUATERNION'
 o.rotation_quaternion=(convert.transposed()@q.to_matrix()@convert).to_quaternion()
 o.data.materials.append(mat);bevel=o.modifiers.new('Rounded edges','BEVEL');bevel.width=.08;bevel.segments=2
for k,f in enumerate([0,5,11,17,22]):
 positions={};qs=poses[f];shift=Vector((-k*7,1.2,0))
 for name,parent,_ in mapping:
  positions[name]=positions[parent]+qs[parent]@(Vector(heads[name])-Vector(heads[parent])) if parent else Vector(heads[name])+shift
  if name=='LowerTorso':offset=Vector((0,.2,0));size=(1.75,.65,.9)
  elif name=='UpperTorso':offset=Vector((0,.5,0));size=(1.9,1,.95)
  elif name=='Head':offset=Vector((0,.4,0));size=(.95,.95,.95)
  elif 'Foot' in name:offset=Vector((0,-.12,-.25));size=(.65,.35,1.1)
  elif 'Hand' in name:offset=Vector((0,-.2,0));size=(.55,.4,.55)
  else:offset=Vector((0,-.48,0));size=(.65,.94,.7)
  box(name,positions[name]+qs[name]@offset,size,qs[name],skin if name=='Head' or 'Hand' in name else dark if 'Leg' in name or 'Foot' in name else blue)
 bpy.ops.object.text_add(location=(k*7,-2.1,.05),rotation=(0,0,0))
 text=bpy.context.object;text.data.body=f'{round(f/22*100)}%';text.data.size=.6;text.data.align_x='CENTER'
 text.data.materials.append(skin)
box('Ground',Vector((-14,-.2,0)),(38,.3,12),Quaternion(),floor)
scene=bpy.context.scene
world=bpy.data.worlds.new('Studio world');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.15,.18,.23,1);world.node_tree.nodes['Background'].inputs[1].default_value=.6;scene.world=world
bpy.ops.object.light_add(type='AREA',location=(10,-10,18));bpy.context.object.data.energy=2500;bpy.context.object.data.shape='DISK';bpy.context.object.data.size=15
bpy.ops.object.camera_add(location=(14,-28,18));camera=bpy.context.object;camera.rotation_euler=(Vector((14,0,2))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';camera.data.ortho_scale=37;scene.camera=camera
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.render.resolution_x=1500;scene.render.resolution_y=460;scene.render.resolution_percentage=100
scene.render.filepath=str(OUT/'R15-SafetyVault-contact-sheet.png');bpy.ops.render.render(write_still=True)
print(json.dumps(report,indent=2))
