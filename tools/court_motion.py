"""Make the editable Court R15 rig, keyed actions, action markers and in-place client clips.

Run in Blender 5 via --background --factory-startup --python tools/court_motion.py.
Use -- --bake-current with an open edited copy to export without rebuilding actions.
Blender +Y is the direction of travel. Animation contains no root travel or hit state.
"""
from pathlib import Path
import base64, json, math, struct, sys
import bpy
from mathutils import Matrix, Vector, Euler

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/'art/motion-pass'
OUT.mkdir(exist_ok=True,parents=True)
FPS = 100
AX = Matrix(((1,0,0),(0,0,-1),(0,1,0)))
BONES = ['LowerTorso','UpperTorso','Head']+[s+b for s in ('Right','Left') for b in
    ('UpperArm','LowerArm','Hand','UpperLeg','LowerLeg','Foot')]
PARENTS = dict(LowerTorso=None, UpperTorso='LowerTorso', Head='UpperTorso')
PIVOTS = dict(LowerTorso=(0,2.48,0),UpperTorso=(0,2.92,0),Head=(0,4.3,0))
for s,f in [('Right',1),('Left',-1)]:
    for name,par,x,h in [('UpperArm','UpperTorso',1.19,4.02),('LowerArm',s+'UpperArm',1.24,3.10),
                    ('Hand',s+'LowerArm',1.24,2.32),('UpperLeg','LowerTorso',.47,2.36),
                    ('LowerLeg',s+'UpperLeg',.47,1.28),('Foot',s+'LowerLeg',.47,.30)]:
        PIVOTS[s+name]=(f*x,h,0)
        PARENTS[s+name]=par

def create_rig():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    sc=bpy.context.scene
    sc.render.fps=FPS
    sc.frame_start=0
    sc.frame_end=74
    bpy.ops.object.armature_add(enter_editmode=True)
    rig=bpy.context.object
    rig.name='Court R15'
    rig.data.name='15 local pivots in Roblox body space'
    rig.data.edit_bones.remove(rig.data.edit_bones[0])
    for name in BONES:
        b=rig.data.edit_bones.new(name)
        b.head=AX@Vector(PIVOTS[name])
        b.tail=b.head+Vector((0,.32,0))
        if PARENTS[name]:b.parent=rig.data.edit_bones[PARENTS[name]]
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.data.display_type='STICK'
    rig.animation_data_create()
    palette={}
    def piece(bone,name,p,d,color,r=.05):
        if color not in palette:
            m=bpy.data.materials.new(color)
            m.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(color))+(1,)
            palette[color]=m
        bpy.ops.mesh.primitive_cube_add(size=1,location=AX@Vector(p))
        ob=bpy.context.object;ob.name=name
        ob.dimensions=(d[0],d[2],d[1])
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        ob.data.materials.append(palette[color])
        mod=ob.modifiers.new('Soft edge','BEVEL');mod.width=r;mod.segments=3;mod.harden_normals=True
        transform=ob.matrix_world.copy()
        ob.parent=rig;ob.parent_type='BONE';ob.parent_bone=bone;ob.matrix_world=transform
    skin='EDB582';kit='476BDB';trim='FFDA63';dark='1C284D';white='FAF7EF'
    piece('LowerTorso','Shorts',(0,2.61,0),(1.78,.62,.9),dark,.09)
    piece('UpperTorso','Jersey',(0,3.55,0),(1.83,1.42,.95),kit,.12)
    piece('UpperTorso','Hem',(0,3.04,0),(1.84,.13,.96),white)
    piece('UpperTorso','Badge',(.47,3.92,-.49),(.26,.26,.04),trim)
    piece('Head','Head',(0,4.87,0),(1.31,1.24,1.19),skin,.26)
    piece('Head','Hair',(0,5.39,.05),(1.37,.46,1.22),dark,.18)
    piece('Head','Sweatband',(0,5.21,0),(1.38,.16,1.23),white,.07)
    for s,f in [('Right',1),('Left',-1)]:
        piece('Head','Eye',(f*.24,4.89,-.59),(.082,.17,.063),dark,.03)
        def limb(bone,x,y,z,w,h,d,c,b=.07):
            piece(s+bone,s+bone,(f*x,y,z),(w,h,d),c,b)
        limb('UpperArm',1.31,3.74,0,.77,1.03,.88,kit,.16)
        limb('UpperArm',1.31,3.26,0,.77,.16,.88,trim)
        limb('LowerArm',1.27,2.78,0,.69,.86,.77,skin,.12)
        limb('LowerArm',1.27,2.45,0,.70,.23,.78,white)
        limb('Hand',1.27,2.13,0,.66,.48,.73,skin,.12)
        limb('UpperLeg',.47,1.91,0,.86,1.13,.87,dark,.1)
        limb('UpperLeg',.47,1.46,0,.87,.12,.89,kit,.045)
        limb('LowerLeg',.47,.87,0,.75,1.01,.78,skin,.1)
        limb('LowerLeg',.47,.62,0,.77,.61,.8,white,.06)
        limb('Foot',.47,.22,-.11,.83,.4,1.08,kit,.1)
        limb('Foot',.47,.085,-.11,.84,.15,1.09,white,.06)
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True);bpy.context.view_layer.objects.active=rig
    return rig

# Positional channels are offsets in studs. Rotation triples are intrinsic XYZ degrees.
def r(v):return (v,0,0) if isinstance(v,(float,int)) else tuple(v)
def pose(body=0,head=0,right=(8,24,-5),left=(6,19,-5),hips=0,height=0,legs=None,shift=0):
    p=dict(UpperTorso=r(body),Head=r(head),LowerTorso=r(hips),offset=(shift,height,0))
    for side,arm in [('Right',right),('Left',left)]:
        for bone,angle in zip(('UpperArm','LowerArm','Hand'),arm):p[side+bone]=r(angle)
    if legs:
        for side,leg in zip(('Right','Left'),legs):
            for bone,angle in zip(('UpperLeg','LowerLeg','Foot'),leg):p[side+bone]=r(angle)
    return p
def crouch(bend):return ((bend,-2*bend,bend),(bend,-2*bend,bend))
def key(name,rows,markers=(),loop=False):
    act=bpy.data.actions.new(name=name)
    act.use_fake_user=True
    rig.animation_data.action=act
    act['Loop']=bool(loop)
    last={}
    for frame,row in rows:
        for bone in BONES:
            b=rig.pose.bones[bone]
            local=Euler(tuple(map(math.radians,row.get(bone,(0,0,0)))),'ZYX').to_matrix()
            q=(AX@local@AX.transposed()).to_quaternion()
            if bone in last and q.dot(last[bone])<0:q.negate()
            last[bone]=q
            b.rotation_mode='QUATERNION'
            b.rotation_quaternion=q
            b.keyframe_insert('rotation_quaternion',frame=frame,group=bone)
            if bone=='LowerTorso':
                b.location=AX@Vector(row.get('offset',(0,0,0)))
                b.keyframe_insert('location',frame=frame,group=bone)
    for frame,label in markers:act.pose_markers.new(label).frame=frame
    # Continuous tangent through the seam for a cycling stride.
    curves=act.layers[0].strips[0].channelbags[0].fcurves
    for c in curves:
        for pt in c.keyframe_points:
            pt.interpolation='BEZIER'
            pt.handle_left_type='AUTO_CLAMPED';pt.handle_right_type='AUTO_CLAMPED'
        if loop:c.modifiers.new('CYCLES')
        c.update()
    return act

def gait(name,hips,knees,ankle,arms,elbows,bobs,lean,side):
    frames=[]
    for k in range(9):
        a,b=k%8,(k+4)%8
        wave=math.cos(k*math.pi/4)
        tilt=math.sin(k*math.pi/4+.4)
        def arm(i,f):
            return ((arms[i],-f*6,f*(6+side*abs(wave))),elbows[i],-5+wave*f*4)
        def leg(i,f):
            return ((hips[i],0,f*1.5),knees[i],ankle[i])
        row=pose((lean-1.4*math.sin(k*math.pi/2),wave*side*2,-tilt*side*.65),
            (-lean*.7,-wave*side,.35*tilt*side),arm(a,1),arm(b,-1),(0,-wave*side,tilt*side*.28),
            bobs[k%4],(leg(a,1),leg(b,-1)),tilt*.047)
        frames.append((k*10,row))
    key(name,frames,[(0,'RightPlant'),(40,'LeftPlant')],True)
def animate():
    idle=pose((-1,3,.7),(-1,-4,-.5),((10,-4,7),24,-6),((5,3,-6),19,-5))
    key('Idle',[(0,idle),
        (100,pose((-.2,4.3,1.1),(-1.7,-4.2,-1),((11,-5,8),25.2,-7),((6,3,-6.4),20,-6))),
        (220,pose((-1.8,2.6,-.15),(-.2,1.25,-.2),((9,-3,7),23.1,-5),((5,3,-7),18,-4))),
        (305,pose((-.1,2.1,.16),(-1.8,-1.5,1),((10,-5,8),24.8,-6),((7,3,-6.7),20,-5))),
        (420,idle)],loop=True)
    gait('Walk',[24,17,1,-14,-20,-9,12,22],[-5,-15,-8,-7,-20,-46,-38,-17],
        [-11,-2,7,21,19,-3,10,3],[-16,-10,3,16,24,19,3,-12],[13,14,17,22,23,20,16,14],[-.05,-.083,0,.033],-2.6,3)
    gait('Run',[34,19,-5,-27,-17,13,38,44],[-10,-31,-24,-22,-62,-84,-63,-32],
        [-13,10,28,23,15,8,12,-1],[-33,-23,-7,22,35,27,5,-20],[27,29,39,51,58,56,46,33],[-.045,-.13,.01,.08],-5,4.7)
    gait('Sprint',[41,23,-9,-34,-18,25,52,61],[-15,-39,-31,-22,-74,-103,-73,-36],
        [-13,17,31,25,20,14,12,-6],[-49,-38,-14,27,50,33,2,-30],[39,44,61,67,78,73,61,46],[-.035,-.16,.02,.115],-9,6)
    soft=pose((-3,-4,2),(2,3,0),((30,-8,10),45,-12),((16,2,-18),27,-5))
    wind=pose((3,-12,4),(-2,9,-2),((-14,-8,18),39,-9),((31,10,-14),32,-4),(0,-4,0))
    coil=pose((7,-18,6),(-4,13,-4),((126,-8,27),75,-11),((67,7,-21),24,-4),(0,-6,0))
    key('Charge',[(0,idle),(23,soft),(81,wind),(112,pose((6,-15,5),(-3,11,-3),((60,-15,31),77,-12),((48,9,-17),32,-4),(0,-5,0))),(150,coil)],[(150,'Charged')])
    for name,start,whip,contact,finish,recover,end in [
     ('Tap',soft,
      pose((-3,-3,2),(0,2,0),((35,-8,8),47,-10),((13,0,-12),21,-7)),
      pose((-3,6,-2),(3,-4,0),((73,-4,3),19,-15),((11,0,-9),21,-5)),
      pose((-3,10,-4),(3,-4,1),((99,0,-2),28,-8),((11,0,-10),20,-5)),
      pose((-3,5,-2),(2,-1,0),((33,0,7),37,-11),((7,0,-10),20,-4)),50),
     ('Hit',wind,
      pose((3,-13,4),(-2,8,-3),((-8,-7,17),47,-6),((34,8,-19),39,-2),(0,-5,0)),
      pose((-5,10,-3),(5,-6,1),((88,-7,2),11,-19),((17,6,-21),35,-6),(0,4,0)),
      pose((-8,18,-7),(7,-12,4),((129,2,-6),21,-5),((4,3,-24),34,-9),(0,7,0)),
      pose((-3,11,-4),(4,-7,0),((46,2,4),42,-14),((8,0,-18),24,-7)),63),
     ('PowerHit',coil,
      pose((9,-19,7),(-4,14,-5),((144,-11,32),68,-4),((72,8,-25),33,-5),(0,-6,0)),
      pose((-8,16,-7),(7,-9,3),((122,-7,2),8,-18),((27,4,-35),33,-9),(0,7,0)),
      pose((-16,27,-10),(13,-17,6),((48,15,-13),14,-6),((-9,5,-24),31,-4),(0,8,0)),
      pose((-9,12,-5),(6,-6,2),((16,-2,9),32,-7),((7,3,-12),21,-6)),74)]:
        key(name,[(0,start),(5,whip),(13,contact),(24,finish),(end-21,recover),(end,idle)],[(5,'Release'),(13,'Contact'),(24,'Follow')])
    key('Dash',[(0,idle),(5,pose((-21,-2,1),14,((-29,-5,11),49,-4),((44,6,-12),64,-5),height=-.15,legs=crouch(20))),
       (13,pose((-30,9,-7),21,((-58,-3,15),31,2),((55,5,-14),73,-5),height=-.22,legs=((38,-37,11),(-23,-50,20)))),
       (23,pose((-21,8,-3),14,((-38,-3,11),51,-6),((36,5,-10),74,-9),height=-.11,legs=((44,-47,5),(-13,-52,11)))),
       (35,pose(-7,5,height=-.068,legs=crouch(12))),(44,idle)],[(5,'Push'),(23,'Brake')])
    key('Jump',[(0,idle),(7,pose(-6,5,((-11,0,11),18,-4),((-18,0,-12),20,-4),height=-.09,legs=crouch(15))),
       (19,pose(-5,6,((45,-8,18),45,-1),((73,7,-25),28,-8),height=.05,legs=((28,-57,16),(44,-44,3)))),
       (35,pose(-10,6,((23,-2,27),30,-1),((41,7,-43),31,-8),legs=((35,-38,11),(24,-49,6)))),
       (55,pose(-6,4,((3,0,24),26,-5),((14,1,-28),24,-6),legs=crouch(9)))],[(8,'Liftoff')])
    key('Landing',[(0,idle),(8,pose((-18,2,1),11,((13,-3,21),27,-7),((7,1,-24),32,-5),height=-.24,legs=crouch(28))),
       (16,pose(-12,8,((6,0,14),19,-5),((5,0,-13),26,-6),height=-.12,legs=crouch(19))),
       (29,pose(1,-1,height=.013)),(38,idle)],[(8,'Compress')])
    # Gestures have independent anticipation/release arcs for the two hands.
    ready=pose((-5,-10,3),(5,7,-1),((24,-16,16),85,-13),((34,11,-19),64,-8))
    for name,end,hands in [
      ('Ability',48,(((91,-4,6),12,-17),((8,13,-21),48,-6))),
      ('Lift',56,(((123,-4,24),16,-17),((104,12,-31),19,-6))),
      ('Gather',58,(((64,-23,14),59,2),((72,27,-7),57,6))),
      ('Cast',55,(((82,-9,18),17,-15),((86,12,-12),15,-12))),
      ('Sweep',44,(((84,16,-12),45,-15),((46,23,-32),21,-7))),
      ('Focus',52,(((111,8,24),49,-15),((41,17,-14),35,-4)))]:
        armA,armB=hands
        key(name,[(0,idle),(10,ready),
             (19,pose((-9,15,-6),(6,-10,2),armA,armB)),
             (end-14,pose((-4,8,-3),(3,-4,1),((41,3,10),41,-13),((24,5,-19),37,-5))),
             (end,idle)],[(10,'Gather'),(19,'Release')])
    key('Stumble',[(0,idle),(10,pose((-18,13,9),(9,-6,-3),((47,15,23),30,-8),((23,10,-48),32,-4),height=-.13,legs=((29,-40,17),(-11,-36,15)))),
        (22,pose((-14,-8,-6),(5,-5,0),((35,6,24),36,-5),((69,5,-27),26,-12),height=-.09,legs=crouch(16))),
        (34,pose((2,4,1),-3)),(49,idle)],[(10,'Catch')])
    cheer=pose((4,8,-5),(8,-5,1),((147,-6,17),21,-6),((115,5,-28),26,-4))
    key('Victory',[(0,idle),(19,pose(-8,3,((15,0,15),63,-8),((13,0,-14),51,-5))),
        (36,cheer),(58,pose((5,-8,6),(2,7,-1),((102,-8,21),52,-9),((141,2,-20),23,-4))),
        (74,cheer),(91,pose((1,2,3),(3,1,-1),((71,2,10),73,-4),((24,4,-19),36,-9))),
        (109,pose((3,-9,-6),(6,8,2),((155,1,13),13,2),((32,7,-19),48,-10))),
        (128,pose((-4,8,-4),(3,-2,2),((68,5,6),81,-6),((12,4,-13),27,-7))),
        (156,soft),(190,idle)],[(36,'Cheer'),(109,'PunchUp')])
    key('Defeat',[(0,idle),(14,pose((5,-8,3),8,((31,1,26),50,-9),((21,2,-27),51,-8))),
        (38,pose((-17,5,-5),-17,((-3,1,11),8,-3),((2,4,-11),9,-8))),
        (76,pose((-13,6,-4),-13,((2,6,10),11,-1),((8,2,-7),17,-6))),
        (106,pose((-7,-3,1),-4)),(133,idle)],[(38,'Slump')])

def bake():
    sc=bpy.context.scene
    clips=[];report={}
    for act in sorted(bpy.data.actions,key=lambda a:a.name):
        if 'Loop' not in act: continue
        rig.animation_data.action=act
        end=int(act.frame_range[1]);marks={m.name:m.frame for m in act.pose_markers}
        step={'Idle':10,'Victory':5,'Defeat':5,'Charge':4}.get(act.name,3)
        times=sorted({*range(0,end,step),end,*marks.values()})
        frames=[];active=set()
        for time in times:
            sc.frame_set(time)
            frame={}
            for name in BONES:
                bone=rig.pose.bones[name]
                mat=AX.transposed()@bone.matrix_basis.to_3x3()@AX
                q=mat.to_quaternion().normalized()
                pos=AX.transposed()@bone.location
                if q.angle>1e-5 or pos.length>1e-5:active.add(name)
                frame[name]=(*q[1:],q.w,*pos)
            frames.append(frame)
        bones=[name for name in BONES if name in active]
        buf=bytearray()
        for t,frame in zip(times,frames):
            buf+=struct.pack('<H',t)
            for name in bones:
                v=frame[name]
                buf+=struct.pack('<4h',*(round(n*32767) for n in v[:4]))
                if name=='LowerTorso':buf+=struct.pack('<3h',*(round(n*10000) for n in v[4:]))
        if act['Loop']:
            chunk=len(buf)//len(frames)
            assert buf[2:chunk]==buf[-chunk+2:],act.name
        names='{'+','.join(json.dumps(n) for n in bones)+'}'
        marker='{'+','.join(f'{k}={v/FPS}' for k,v in marks.items())+'}'
        text=base64.b64encode(buf).decode()
        clips.append(f' {act.name}={{Duration={end/FPS},Loop={str(bool(act["Loop"])).lower()},Markers={marker},Bones={names},Data="{text}"}},')
        report[act.name]={'frames':len(frames),'duration':end/FPS,'bytes':len(buf),'markers':{k:v/FPS for k,v in marks.items()}}
    source='-- Generated from art/motion-pass/Court.blend via tools/court_motion.py.\nreturn {\n'+'\n'.join(clips)+'\n}\n'
    assert len(source)<190000
    (ROOT/'src/client/CourtMotionData.lua').write_text(source)
    (OUT/'actions.json').write_text(json.dumps(report,indent=2)+'\n')
    print('Clips',len(clips),'bytes',len(source),flush=True)

if '--bake-current' in sys.argv:
    rig=bpy.data.objects['Court R15']
    bake()
else:
    rig=create_rig()
    animate()
    rig.animation_data.action=bpy.data.actions['PowerHit']
    bpy.context.scene.frame_set(13)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Court.blend'),compress=True)
    bake()
