"""Import licensed CMU ASF/AMC samples, retain source motions and retarget to R15.
Source-derived previews are not claimed to be published Roblox animation assets.
"""
import bpy, math, json, re
from pathlib import Path
from mathutils import Vector,Matrix,Euler,Quaternion
ROOT=Path(__file__).resolve().parents[1];SRC=ROOT/'art/mocap';OUT=ROOT/'art/animations';OUT.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def skeleton(n):
 s=(SRC/f'{n:02d}.asf').read_text();bones={}
 for block in s.split(':bonedata')[1].split(':hierarchy')[0].split('begin')[1:]:
  lines={x.split()[0]:x.split()[1:] for x in block.splitlines() if x.strip()}
  name=lines['name'][0];bones[name]={'dir':Vector(map(float,lines['direction'])),'len':float(lines['length'][0]),'axis':Euler([math.radians(float(x)) for x in lines['axis'][:3]],'XYZ').to_matrix(),'dof':lines.get('dof',[])}
 order=[]
 for line in s.split(':hierarchy')[1].splitlines():
  names=line.split()
  if len(names)>1:
   for c in names[1:]:bones[c]['parent']=names[0];order.append(c)
 return bones,order
cache={}
def load(key):
 if key in cache:return cache[key]
 n=int(key.split('_')[0]);bones,order=skeleton(n);frames=[];frame=None
 for line in (SRC/(key+'.amc')).read_text().splitlines():
  t=line.split()
  if not t or line[0] in '#:':continue
  if len(t)==1 and t[0].isdigit():frame={};frames.append(frame)
  elif frame is not None:frame[t[0]]=list(map(float,t[1:]))
 cache[key]=(bones,order,frames);return cache[key]
turn=Matrix.Rotation(math.pi,3,'Y')
def fk(key,idx):
 bones,order,frames=load(key);fr=frames[min(max(idx,0),len(frames)-1)]
 rr=Euler([math.radians(x) for x in fr['root'][3:]],'XYZ').to_matrix();pos={'root':Vector(fr['root'][:3])};rot={'root':rr}
 for name in order:
  b=bones[name];angles=[0,0,0]
  for dof,value in zip(b['dof'],fr.get(name,[])):
   if dof.startswith('r'):angles['xyz'.index(dof[1])]=math.radians(value)
  local=b['axis']@Euler(angles,'XYZ').to_matrix()@b['axis'].transposed()
  rot[name]=rot[b['parent']]@local;pos[name]=pos[b['parent']]+rot[name]@b['dir']*b['len']
 # Remove initial heading, preserve body lean and side-to-side action.
 first=frames[0]['root'][3:];heading=math.radians(first[1]);align=turn@Matrix.Rotation(-heading,3,'Y')
 return {k:align@(p-pos['root']) for k,p in pos.items()}
# R15 Motor6D children and source segment mapping.
MAP=[('LowerTorso','HumanoidRootPart','lowerback','root','up'),('UpperTorso','LowerTorso','thorax','lowerback','up'),('Head','UpperTorso','head','upperneck','up'),('LeftUpperArm','UpperTorso','lhumerus','lclavicle','down'),('LeftLowerArm','LeftUpperArm','lradius','lhumerus','down'),('LeftHand','LeftLowerArm','lhand','lwrist','down'),('RightUpperArm','UpperTorso','rhumerus','rclavicle','down'),('RightLowerArm','RightUpperArm','rradius','rhumerus','down'),('RightHand','RightLowerArm','rhand','rwrist','down'),('LeftUpperLeg','LowerTorso','lfemur','lhipjoint','down'),('LeftLowerLeg','LeftUpperLeg','ltibia','lfemur','down'),('LeftFoot','LeftLowerLeg','lfoot','ltibia','forward'),('RightUpperLeg','LowerTorso','rfemur','rhipjoint','down'),('RightLowerLeg','RightUpperLeg','rtibia','rfemur','down'),('RightFoot','RightLowerLeg','rfoot','rtibia','forward')]
REST={'up':Vector((0,1,0)),'down':Vector((0,-1,0)),'forward':Vector((0,0,-1))}
def pose(key,index):
 p=fk(key,index);globalq={'HumanoidRootPart':Quaternion()};localq={}
 for name,parent,end,start,axis in MAP:
  direction=(p[end]-p[start]).normalized();q=REST[axis].rotation_difference(direction)
  globalq[name]=q;localq[name]=globalq[parent].inverted()@q
 return localq
# Source clips remain intact in the .blend file; gameplay slices are explicit in registry.
clips=[('Idle','124_01',0,.9,1.8,True),('Walk','16_15',.5,1.4,1.0,True),('Sprint','16_35',.4,1.2,.72,True),('Jump','16_01',.5,1.6,.7,False),('DoubleJump','124_11',.6,1.5,.6,False),('Fall','16_01',1.2,1.5,.7,True),('Landing','16_01',1.5,1.95,.28,False),('Dash','16_35',.7,1.1,.35,False),('Dive','124_05',.5,1.3,.55,False),('WeakHit','124_12',0,0,.6,False),('MediumHit','124_09',0,0,.62,False),('StrongHit','124_07',0,0,.68,False),('MaximumHit','124_01',0,0,.72,False),('MidairHit','124_05',0,0,.65,False),('Charge','124_01',.2,.65,1.5,True),('Miss','124_12',0,0,.5,False),('Elimination','13_14',0,1.5,1.5,False),('Victory','13_26',.5,2.5,2.2,False)]
# Standard R15 joint hierarchy, source data resampled into quaternion keyframes.
arm=bpy.data.armatures.new('R15_Retarget');rig=bpy.data.objects.new('R15_Retarget',arm);bpy.context.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
heads={'HumanoidRootPart':(0,0,3),'LowerTorso':(0,0,3),'UpperTorso':(0,0,3.6),'Head':(0,0,5),'LeftUpperArm':(-1.2,0,4.5),'LeftLowerArm':(-1.2,0,3.5),'LeftHand':(-1.2,0,2.6),'RightUpperArm':(1.2,0,4.5),'RightLowerArm':(1.2,0,3.5),'RightHand':(1.2,0,2.6),'LeftUpperLeg':(-.5,0,2.8),'LeftLowerLeg':(-.5,0,1.6),'LeftFoot':(-.5,0,.5),'RightUpperLeg':(.5,0,2.8),'RightLowerLeg':(.5,0,1.6),'RightFoot':(.5,0,.5)}
for name,parent,_,_,axis in [('HumanoidRootPart',None,None,None,'up')]+MAP:
 b=arm.edit_bones.new(name);b.head=heads[name];b.tail=Vector(b.head)+Vector((0,0,.5 if axis=='up' else -.6));
 if parent:b.parent=arm.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
output={};registry=[]
for name,key,start,end,duration,loop in clips:
 bones,order,frames=load(key)
 if end==0:
  samples=[fk(key,i)['rhand'] for i in range(0,len(frames),4)]
  peak=max(range(1,len(samples)),key=lambda i:(samples[i]-samples[i-1]).length)*4
  # A short windup keeps contact responsive while retaining the captured strike.
  start=max(0,peak/120-.13);end=min(len(frames)/120,peak/120+.5)
 count=round(duration*30)+1;sampled=[]
 action=bpy.data.actions.new(name);rig.animation_data_create();rig.animation_data.action=action
 for f in range(count):
  source_t=start+(end-start)*f/(count-1);qs=pose(key,round(source_t*120));row=[]
  for bone,_,_,_,_ in MAP:
   q=qs[bone];row.extend([round(q.x,5),round(q.y,5),round(q.z,5),round(q.w,5)])
   # Convert Y-up quaternion into Blender Z-up for the archived retarget rig.
   conversion=Quaternion((1,0,0),math.pi/2);qb=conversion@q@conversion.inverted()
   pb=rig.pose.bones[bone];pb.rotation_mode='QUATERNION';pb.rotation_quaternion=qb;pb.keyframe_insert('rotation_quaternion',frame=f+1,group=bone)
  sampled.append(row)
 output[name]={'Duration':duration,'Loop':loop,'Contact':.13 if 'Hit' in name else None,'Frames':sampled}
 bpy.context.scene.frame_start=1;bpy.context.scene.frame_end=count
 bpy.ops.export_scene.fbx(filepath=str(OUT/(name+'.fbx')),use_selection=True,object_types={'ARMATURE'},bake_anim=True,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0,add_leaf_bones=False,axis_forward='-Z',axis_up='Y')
 registry.append({'action':name,'source':f'https://mocap.cs.cmu.edu/subjects/{key.split("_")[0]}/{key}.amc','source_clip':key,'source_fps':120,'slice_seconds':[round(start,3),round(end,3)],'duration':duration,'retargeted_fbx':name+'.fbx','roblox_animation_id':None,'status':'Local sampled motion; publishing and final animation QA pending','license':'CMU: use in commercial products permitted; direct resale of motion data prohibited.'})
 print('RETARGET',name,key,flush=True)
meta={'Bones':[r[0] for r in MAP],'Clips':output}
(ROOT/'src/shared/MotionData.lua').write_text('return game:GetService("HttpService"):JSONDecode([==['+json.dumps(meta,separators=(',',':'))+']==])\n')
(OUT/'registry.json').write_text(json.dumps(registry,indent=2));bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'CMU-R15-Retarget.blend'))
