"""Retarget the exact KinemIQ/Quaternius safetyvault GLB into canonical R15 rotations.

Run with Blender --background --python dont-drop/tools/retarget_vault.py.
The source skeleton and its full animation remain in the saved .blend; gameplay
uses rotations only because the server owns obstacle traversal/root movement.
"""
import bpy
import hashlib
import json
import math
from pathlib import Path
from mathutils import Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'art/animations/Quaternius'
SOURCE = OUT / 'safetyvault.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=str(SOURCE))
source_rig = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
source_rig.name = 'Quaternius_SafetyVault_Source'
source_action = source_rig.animation_data.action
source_action.name = 'Quaternius_SafetyVault_Original'
start, end = source_action.frame_range
duration = (end - start) / 30

# Blender source is Z up, forward -Y, left +X. Roblox is Y up, forward -Z,
# left -X. This proper rotation (determinant +1) preserves quaternion handedness.
TO_ROBLOX = Matrix(((-1,0,0),(0,0,1),(0,1,0)))
TO_BLENDER = TO_ROBLOX.transposed()
MAP = [
 ('LowerTorso',None,'pelvis','up'),
 ('UpperTorso','LowerTorso','spine_03','up'),
 ('Head','UpperTorso','Head','up'),
 ('LeftUpperArm','UpperTorso','upperarm_l','down'),
 ('LeftLowerArm','LeftUpperArm','lowerarm_l','down'),
 ('LeftHand','LeftLowerArm','hand_l','down'),
 ('RightUpperArm','UpperTorso','upperarm_r','down'),
 ('RightLowerArm','RightUpperArm','lowerarm_r','down'),
 ('RightHand','RightLowerArm','hand_r','down'),
 ('LeftUpperLeg','LowerTorso','thigh_l','down'),
 ('LeftLowerLeg','LeftUpperLeg','calf_l','down'),
 ('LeftFoot','LeftLowerLeg','foot_l','foot'),
 ('RightUpperLeg','LowerTorso','thigh_r','down'),
 ('RightLowerLeg','RightUpperLeg','calf_r','down'),
 ('RightFoot','RightLowerLeg','foot_r','foot'),
]
canonical = {'up':Vector((0,1,0)), 'down':Vector((0,-1,0))}
rest = {}
for target,parent,name,axis in MAP:
    bone = source_rig.data.bones[name]
    source_rest = TO_ROBLOX @ (source_rig.matrix_world @ bone.matrix_local).to_3x3()
    direction = TO_ROBLOX @ source_rig.matrix_world.to_3x3() @ (bone.tail_local - bone.head_local).normalized()
    # Arms retain their true T-pose orientation in this reference; applying only
    # bind-pose deltas to hanging R15 arms would incorrectly rotate every arm 90°.
    target_rest = Quaternion() if axis == 'foot' else canonical[axis].rotation_difference(direction)
    rest[target] = (source_rest.to_quaternion().inverted(), target_rest)

frames, world_frames, root_samples = [], [], []
count = round(duration * 30) + 1
for f in range(count):
    frame = start + (end-start)*f/(count-1)
    bpy.context.scene.frame_set(math.floor(frame), subframe=frame%1)
    global_rot, row = {}, []
    for target,parent,name,axis in MAP:
        matrix = TO_ROBLOX @ (source_rig.matrix_world @ source_rig.pose.bones[name].matrix).to_3x3()
        inverse_rest, target_rest = rest[target]
        world = (matrix.to_quaternion() @ inverse_rest @ target_rest).normalized()
        local = (global_rot[parent].inverted() @ world) if parent else world
        local.normalize()
        if frames:
            old = frames[-1][len(row):len(row)+4]
            if sum(a*b for a,b in zip((local.x,local.y,local.z,local.w),old)) < 0: local.negate()
        row.extend(round(n,7) for n in (local.x,local.y,local.z,local.w))
        global_rot[target] = world
    frames.append(row);world_frames.append(global_rot)
    root_samples.append(list(TO_ROBLOX @ (source_rig.matrix_world @ source_rig.pose.bones['pelvis'].matrix).translation))

data = {'Source':'KinemIQ Move - vault / Quaternius Universal Animation Library 2 SafetyVault',
        'License':'CC0-1.0','SourceDuration':round(duration,7),'FPS':30,'RootMotion':False,
        'Bones':[m[0] for m in MAP],'Frames':frames}
(ROOT/'src/shared/VaultMotionData.lua').write_text('return game:GetService("HttpService"):JSONDecode([==['+json.dumps(data,separators=(',',':'))+']==])\n')

# Archive a canonical R15-shaped preview with the exact exported rotations.
heads = {'LowerTorso':(0,2.9,0),'UpperTorso':(0,3.6,0),'Head':(0,4.85,0),
         'LeftUpperArm':(-1.2,4.2,0),'LeftLowerArm':(-1.2,3.25,0),'LeftHand':(-1.2,2.35,0),
         'RightUpperArm':(1.2,4.2,0),'RightLowerArm':(1.2,3.25,0),'RightHand':(1.2,2.35,0),
         'LeftUpperLeg':(-.5,2.65,0),'LeftLowerLeg':(-.5,1.5,0),'LeftFoot':(-.5,.4,0),
         'RightUpperLeg':(.5,2.65,0),'RightLowerLeg':(.5,1.5,0),'RightFoot':(.5,.4,0)}
armature = bpy.data.armatures.new('R15_Vault_Retarget')
rig = bpy.data.objects.new('R15_Vault_Retarget',armature)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig;rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for target,parent,_,axis in MAP:
    b=armature.edit_bones.new(target);b.head=TO_BLENDER@Vector(heads[target]);b.tail=b.head+Vector((0,.25,0))
    # Every bone has the same rest basis, matching canonical Roblox rotations.
    if parent:b.parent=armature.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
rig.animation_data_create();rig.animation_data.action=bpy.data.actions.new('R15_Quaternius_SafetyVault')
for f,row in enumerate(frames):
    for index,(target,_,_,_) in enumerate(MAP):
        x,y,z,w=row[index*4:index*4+4]
        q=Quaternion((w,x,y,z));qb=(TO_BLENDER@q.to_matrix()@TO_ROBLOX).to_quaternion()
        bone=rig.pose.bones[target];bone.rotation_mode='QUATERNION';bone.rotation_quaternion=qb
        bone.keyframe_insert('rotation_quaternion',frame=f,group=target)
bpy.context.scene.frame_start=0;bpy.context.scene.frame_end=count-1
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.fbx(filepath=str(OUT/'R15-SafetyVault.fbx'),use_selection=True,object_types={'ARMATURE'},
 bake_anim=True,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0,add_leaf_bones=False,axis_forward='-Z',axis_up='Y')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'SafetyVault-R15.blend'))
report={'source_sha256':hashlib.sha256(SOURCE.read_bytes()).hexdigest(),'source_duration':duration,'frames':count,
 'bones':len(MAP),'root_translation_removed':True,'root_travel':list(Vector(root_samples[-1])-Vector(root_samples[0])),
 'max_quaternion_norm_error':max(abs(math.sqrt(sum(q*q for q in row[i:i+4]))-1) for row in frames for i in range(0,len(row),4)),
 'max_frame_rotation_degrees':max(math.degrees(Quaternion((a[i+3],*a[i:i+3])).rotation_difference(Quaternion((b[i+3],*b[i:i+3]))).angle) for a,b in zip(frames,frames[1:]) for i in range(0,len(a),4))}
(OUT/'retarget-report.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report,indent=2))
