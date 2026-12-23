"""Volt's nine second charge and overload, authored in studs with a -Z facing R15 rig.
Run with Blender --background --factory-startup --python-exit-code 1 --python tools/volt_rig.py
Use -- --portrait for a Cycles inspection frame. No player or Studio data is needed.
"""
from pathlib import Path
import sys, json, random, bpy, bmesh
from math import sin, cos, exp, radians, pi, tau
from mathutils import Matrix as M, Vector as V
from collections import Counter
from io_scene_fbx import parse_fbx

out=Path(__file__).resolve().parents[1]/'art/phantom/volt'
out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.name='Volt | Induction'
scene.render.fps=24
scene.frame_start,scene.frame_end=1,217
scene.unit_settings.system='METRIC'
scene.unit_settings.scale_length=.01
B=M(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def R(a,b,c):
    # CFrame.Angles, in the same basis as Transform before applying C0.
    return M.Rotation(a,4,'X')@M.Rotation(b,4,'Y')@M.Rotation(c,4,'Z')
def smooth(a,b,t):
    p=max(0,min(1,(t-a)/(b-a)))
    return p*p*(3-2*p)
def key(t,*pairs):
    for (a,x),(b,y) in zip(pairs,pairs[1:]):
        if t<=b:return x+(y-x)*smooth(a,b,t)
    return pairs[-1][1]
def theta(t):
    t=max(0,min(t,6))
    return tau*(.12*t+10.28*(t/6)**3)

def reaction(t):
    """All angles in degrees until returned. Neck leads, torso and cuff drag behind."""
    def feel(*pairs):return key(t,*pairs)
    # Track the first passes, give up as the orbit gets faster than human motion.
    watch=1-smooth(1.7,4.6,t)
    look=sin(theta(t-.108))*watch
    sway=sin(theta(t-.233))*watch
    tension=smooth(1.5,5.98,t)*(1-smooth(6,6.39,t))
    brace=feel((5.87,0),(6.18,1),(6.61,.76),(6.835,.88),(6.962,0))
    recoil=feel((6.83,0),(7,1),(7.26,0))
    coil=feel((6.995,0),(7.35,.7),(7.78,1),(7.955,0))
    burst=feel((7.8,0),(7.965,1),(8.21,.78),(8.56,.87),(9,.74))
    wave=2*sin(t*2.22+.66)*(1-burst)
    kick=sin(79*t)*coil**2
    neck=(-6-4*cos(theta(t-.09))*watch+wave-6*tension-5*brace+15*recoil-26*coil+41*burst+.75*kick,
           43*look+3*brace-3*recoil+2*coil,-5*sway+3*tension-4*brace+2*recoil-3*coil-3*burst)
    waist=(.55*wave-4*tension-4*brace+16*recoil-21*coil+14*burst+.35*kick,
           19*sway-3*tension+4*brace-2*coil, -4*sway-3*brace+3*coil)
    pose={'Neck':neck,'Waist':waist}
    for s,side in ((-1,'Left'),(1,'Right')):
        lag=t-.029*s
        orbit=sin(theta(lag-.22))*watch
        anticipation=key(lag,(3.8,0),(5.96,1),(6.26,0))
        # Pulling the arms inward for a beat makes the following snap read clearly.
        outward=key(lag,(7.77,0),(7.997,1),(8.36,.69),(8.61,.77),(9,.63))
        follow=key(lag,(7.83,0),(8.077,1),(8.34,.34),(8.6,.16),(9,.18))
        pose[side+'Shoulder']=(
            2+3*s*orbit-3*anticipation+13*brace-19*recoil+21*coil-31*outward+wave+1.1*kick,
            s*(-6+4*anticipation+17*coil+21*outward),
            s*(6+2*s*orbit+13*anticipation+3*brace+17*recoil-15*coil+61*outward+1.4*kick))
        pose[side+'Elbow']=(
            9+2*s+2*s*orbit+17*anticipation+12*brace+19*recoil+54*coil-9*outward+16*follow+1.5*kick,
            0,s*(-1-6*coil-4*follow))
    return {k:[round(radians(v),7) for v in values] for k,values in pose.items()}

samples=[reaction(i/24) for i in range(217)]
joints={name:[sample[name]for sample in samples]for name in samples[0]}
assert len(joints)==6 and abs(theta(6)-tau*11)<1e-8
for t,label in [(0,'Find the spark'),(1.7,'Follow'),(4.6,'Brace'),(6,'Stop'),(6.92,'Chest strike'),(7.78,'Anticipation'),(7.95,'Discharge')]:
    scene.timeline_markers.new(label,frame=1+round(24*t))
palette={}
def mat(name,hexadecimal,power=0):
    values=[int(hexadecimal[i:i+2],16)/255 for i in (0,2,4)]
    rgba=(*[v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4 for v in values],1)
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.diffuse_color=rgba
    sh=m.node_tree.nodes.get('Principled BSDF').inputs
    sh['Base Color'].default_value=rgba
    sh['Roughness'].default_value=.5
    sh['Emission Color'].default_value=rgba
    sh['Emission Strength'].default_value=power
    palette[name]=(m,dict(color='#'+hexadecimal,neon=power>0,alpha=1))
mat('Midnight','11233C')
mat('Bone','BDD5E9')
mat('Shadow','061225')
mat('Trim','376080')
mat('Brass','FFA926')
mat('VoltRing','38DAFF',3)
mat('VoltCore','D4FDFF',5)
mat('VoltFork','FFDB60',3.5)
rig=bpy.data.armatures.new('Relay')
actor=bpy.data.objects.new('VoltR15',rig)
scene.collection.objects.link(actor)
rig.display_type='STICK'
bpy.context.view_layer.objects.active=actor
actor.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
channels={}
def joint(n,parent,x,y,h,channel=None):
    b=rig.edit_bones.new(n)
    b.head=B@V((x,y,0));b.tail=B@V((x,y+h,0))
    if parent:b.parent=rig.edit_bones[parent]
    if channel:channels[n]=channel
joint('LowerTorso',None,0,-.98,.48)
joint('UpperTorso','LowerTorso',0,-.5,1.47,'Waist')
joint('Head','UpperTorso',0,.97,1.065,'Neck')
for s,side in ((-1,'Left'),(1,'Right')):
    joint(side+'UpperArm','UpperTorso',1.26*s,.77,-.78,side+'Shoulder')
    joint(side+'LowerArm',side+'UpperArm',1.26*s,-.01,-.69,side+'Elbow')
    joint(side+'Hand',side+'LowerArm',1.26*s,-.7,-.37)
    joint(side+'UpperLeg','LowerTorso',.48*s,-.89,-.95)
    joint(side+'LowerLeg',side+'UpperLeg',.48*s,-1.84,-.82)
    joint(side+'Foot',side+'LowerLeg',.48*s,-2.66,-.3)
bpy.ops.object.mode_set(mode='OBJECT')

geometry={}
def loft(label,rows):
    vs,fs=geometry.setdefault((bone,label),([],[]))
    n=len(rows[0])
    start=len(vs)
    vs.extend([tuple(B@V(pt)) for row in rows for pt in row])
    fs.append(tuple(start+i for i in reversed(range(n))))
    for r in range(len(rows)-1):
        a=start+r*n
        for j in range(n):
            x=a+j;y=a+(j+1)%n
            fs.append((x,y,y+n,x+n))
    fs.append(tuple(start+(len(rows)-1)*n+i for i in range(n)))
def box(label,center,size,bevel=.045,taper=0,roll=0):
    w,h,d=[v*.5 for v in size]
    b=min(bevel,min(w,h,d)*.46)
    rows=[]
    for y,k in ((-h,b),(-h+b,0),(h-b,0),(h,b)):
        x=w-k+y/h*taper
        z=d-k
        points=[(-x+b,z),(x-b,z),(x,z-b),(x,-z+b),(x-b,-z),(-x+b,-z),(-x,-z+b),(-x,z-b)]
        rows.append([V(center)+R(0,0,roll)@V((u,y,v))for u,v in points])
    loft(label,rows)

# Joint-coloured motion reference rig. The client applies the transforms to its own avatar.
bone='LowerTorso'
box('Shadow',(0,-.72,0),(1.66,.58,.82),.096)
box('Trim',(0,-.62,0),(1.77,.18,.876))
box('Brass',(0,-.62,-.453),(.4,.23,.066))
bone='UpperTorso'
box('Midnight',(0,.24,0),(1.8,1.5,.92),.104,.104)
box('Trim',(0,.79,0),(1.965,.21,.945))
for s in (-1,1):
    box('Brass',(s*.49,.47,-.48),(.08,.828,.052),.01,0,-s*.65)
box('Bone',(0,1,0),(.66,.34,.632))
bone='Head'
box('Bone',(0,1.59,0),(1.31,1.08,1.15),.154)
box('Shadow',(0,1.56,-.49),(1.275,.4,.27),.084)
for s,side in ((-1,'Left'),(1,'Right')):
    box('VoltRing',(s*.24,1.56,-.627),(.227,.066,.03),.011,0,s*.143)
    bone=side+'UpperArm'
    box('Midnight',(s*1.29,.411,0),(.717,.95,.805),.092,.049)
    box('Trim',(s*1.29,.76,0),(.83,.454,.897),.085)
    box('Brass',(s*1.29,.57,0),(.811,.111,.909))
    bone=side+'LowerArm'
    box('Midnight',(s*1.29,-.343,0),(.632,.743,.736),.085)
    box('Trim',(s*1.29,-.494,0),(.689,.34,.781),.056)
    box('Brass',(s*1.29,-.6,0),(.696,.125,.787))
    bone=side+'Hand'
    box('Bone',(s*1.29,-.914,0),(.57,.531,.604),.091)
    box('Bone',(s*1.046,-.867,-.235),(.215,.34,.235),.048)
    bone=side+'UpperLeg'
    box('Midnight',(s*.474,-1.398,0),(.83,.996,.823),.075)
    bone=side+'LowerLeg'
    box('Shadow',(s*.474,-2.26,0),(.746,.884,.751),.08)
    box('Trim',(s*.474,-1.913,-.28),(.674,.4,.37),.069)
    bone=side+'Foot'
    box('Midnight',(s*.474,-2.773,-.15),(.844,.424,1.131),.072)
    box('Brass',(s*.474,-2.94,-.15),(.862,.115,1.141))
    bone='Head'

# Each stroke is an angular, irregular, tapering solid. The secondary circuits
# share their strike point with the main fork but follow independent paths.
bone=None
def arc(name,points,width,tip=.06):
    rows=[]
    pts=[V(p)for p in points]
    for j,p in enumerate(pts):
        line=(pts[min(j+1,len(pts)-1)]-pts[max(j-1,0)]).normalized()
        n=line.cross(V((0,0,1)))
        if n.length<.05:n=line.cross(V((0,1,0)))
        n.normalize()
        v=n.cross(line)
        t=j/(len(pts)-1)
        r=width*(tip+(1-tip)*sin(pi*t)**.54)*(1+.13*cos(j*2.1))
        rows.append([p+r*(n*cos(k*tau/5)+v*sin(k*tau/5))for k in range(5)])
    loft(name,rows)
rng=random.Random(53134)
def drift(r):return rng.uniform(-r,r)
for i in range(5):
    start=tau*i/5
    path=[]
    for j in range(17):
        a=start+j*.084
        r=.958+drift(.041)+sin(a*7)*.014
        path.append(V((r*cos(a),drift(.026),r*sin(a))))
    arc('VoltRing',path,.021)
    v=path[8]
    arc('VoltRing',[v,v*.911+V((.052,.021,.045)),v*.927+V((.042,.047,.021)),v*.75+V((0,.018,.04)),v*.68],.014)
for i in range(4):
    path=[]
    for j in range(31):
        a=j*.2094+i*.77
        p=(.88+drift(.082))*V((cos(a),sin(a),drift(.075)))
        path.append(R(.55*i,i*.823,i*.69)@p)
    arc('VoltCore',path,.018 if i%2 else .034)
    v=path[15]
    arc('VoltCore',[v,v*.74+V((.12,.17,.02)),v*.7,v*.55+V((-.08,.09,-.12)),v*.3],.016)
fork=[V((0,0,0))]
for i in range(1,20):
    fork.append(V((.052*sin(i*.732)+drift(.048),i*.05+drift(.017),drift(.036))))
fork.append(V((0,1,0)))
arc('VoltFork',fork,.017,.18)
for i in (3,6,10,13):
    p=fork[i]
    a=1 if i%2 else -1
    path=[p]
    for j in range(1,7):
        path.append(p+V((a*j*.029+drift(.028),.045*j+drift(.025),drift(.037))))
    arc('VoltFork',path,.0083)

records=[]
effects={}
for (jointname,label),(vs,fs) in geometry.items():
    name=(jointname+'_'+label if jointname else label)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vs,[],fs)
    assert not mesh.validate(),name
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(f.calc_area()>1e-11 for f in bm.faces),name
    bm.to_mesh(mesh);bm.free()
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    mesh.materials.append(palette[label][0])
    if jointname:
        vg=obj.vertex_groups.new(name=jointname)
        vg.add(range(len(mesh.vertices)),1,'REPLACE')
        obj.parent=actor
        obj.modifiers.new('Motion','ARMATURE').object=actor
        obj.select_set(True)
    else:
        effects[name]=obj
        records.append(dict(name=name,**palette[label][1],v=[[round(c,6) for c in B.transposed()@v.co]for v in mesh.vertices],
                            f=[list(f.vertices)for f in mesh.polygons]))
for i,pose in enumerate(samples):
    for n,k in channels.items():
        pb=actor.pose.bones[n]
        basis=pb.bone.matrix_local.to_3x3().to_4x4()
        pb.rotation_mode='QUATERNION'
        pb.matrix_basis=basis.transposed()@B@R(*pose[k])@B.transposed()@basis
        pb.keyframe_insert(data_path='rotation_quaternion',frame=i+1,group=n)
actor.animation_data.action.name='Volt | Induction, contact and discharge'
assert len(records)==3
(out/'volt.json').write_text(json.dumps(dict(parts=records,fps=24,joints=joints),separators=(',',':')))
print([(r['name'],len(r['f'])) for r in records],len(samples),'samples')
def export(name,anim):
    fbx=out/(name+'.fbx')
    bpy.ops.export_scene.fbx(filepath=str(fbx),object_types={'ARMATURE','MESH'},use_selection=True,
        axis_forward='-Z',axis_up='Y',use_mesh_modifiers=False,bake_space_transform=False,
        add_leaf_bones=False,bake_anim=anim,bake_anim_use_all_actions=False,
        bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0.)
    root,_=parse_fbx.parse(str(fbx))
    objs=next(e for e in root.elems if e.id==b'Objects')
    counts=Counter(e.id.decode()for e in objs.elems)
    print(name,counts)
    assert counts['Geometry']==(len(geometry)-3 if anim else 3)
    assert counts['AnimationStack']==int(anim)
export('Volt',True)
bpy.ops.object.select_all(action='DESELECT')
for obj in effects.values():obj.select_set(True)
export('VoltArcs',False)

# Put the same three exported strokes in motion for inspection in the editable scene.
def transform(obj,frame,position,orient,scale):
    obj.location=B@V(position)
    obj.rotation_mode='QUATERNION'
    q=(B@orient@B.transposed()).to_quaternion()
    if q.dot(obj.rotation_quaternion)<0:q.negate()
    obj.rotation_quaternion=q
    obj.scale=(scale[0],scale[2],scale[1])
    for path in ('location','rotation_quaternion','scale'):
        obj.keyframe_insert(data_path=path,frame=frame)

def lamp(name,power,rgb,kind='AREA'):
    data=bpy.data.lights.new(name,kind)
    data.energy=power
    data.color=rgb
    ob=bpy.data.objects.new(name,data)
    scene.collection.objects.link(ob)
    return ob
spark=lamp('Conductive glow',45,(.065,.73,1),'POINT')
spark.data.shadow_soft_size=.47
for name,pos,power,color,size in [('Key',(-3,6,-4),470,(.63,.78,1),5),
                                  ('Rim',(2,3,4),385,(.08,.48,1),4),
                                  ('Fill',(4,.5,-3),200,(1,.56,.23),3)]:
    light=lamp(name,power,color)
    light.location=B@V(pos)
    light.rotation_euler=(-light.location).to_track_quat('-Z','Y').to_euler()
    light.data.shape='DISK'
    light.data.size=size
branches=[effects['VoltFork']]
for i in range(1,8):
    ob=branches[0].copy()
    scene.collection.objects.link(ob)
    branches.append(ob)

for i in range(217):
    frame=i+1
    t=i/24
    a=theta(t)
    radius=key(t,(0,3.3),(5.98,2.65),(6.77,2.58),(6.92,.343))
    orb=V((-sin(a)*radius,.35+.32*sin(a*.5),-cos(a)*radius))
    s=key(t,(0,.26),(5.99,.44),(6.31,.35),(6.78,.42),(6.92,.563),(7.3,.33),(7.84,.23),(7.975,.642),(8.41,.001))
    transform(effects['VoltCore'],frame,orb,R(t*9.2,t*7.6,4*t),(s,s,s))
    spark.location=B@orb
    spark.data.energy=key(t,(0,24),(6.84,68),(6.96,163),(7.26,36),(7.82,58),(7.975,216),(8.46,1))
    spark.keyframe_insert(data_path='location',frame=frame)
    spark.data.keyframe_insert(data_path='energy',frame=frame)
    ring=key(t,(0,.434),(6,.71),(6.62,.65),(6.922,.24),(7.68,.106),(7.875,.25),(8.08,2.4),(8.41,6.8),(9,18))
    anchor=orb if t<6.92 else V((0,.35,-.343))
    u=smooth(6.83,7.23,t)
    transform(effects['VoltRing'],frame,anchor,R(1.57*(1-u),t*1.43,0),(ring,ring,ring))
    for j,bolt in enumerate(branches):
        phase=j*pi/4+.14*sin(t*22+j)
        length=key(t,(0,.16),(5.96,.53),(6.29,.31),(6.77,.22),(6.92,1.37),(7.46,.92),(7.85,.61),(8.03,3.64),(8.4,1.96),(8.85,.067),(9,.001))
        length*=1+.19*sin(t*41+j*2.23)
        line=V((cos(phase),sin(phase),.43*sin(phase*2.17+t*5.1))).normalized()
        start=orb+line*s*.747
        tilt=V((0,1,0)).rotation_difference(line).to_matrix().to_4x4()
        transform(bolt,frame,start,tilt@R(0,t*15+j,0),(length,length,length))

scene.world=bpy.data.worlds.new('Ion')
scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.004,.012,.036,1)
cam=bpy.data.objects.new('Review',bpy.data.cameras.new('Review'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.data.lens=43
cam.location=B@V((3,1.24,-11.95))
cam.rotation_euler=(B@V((0,-.32,0))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES'
scene.cycles.samples=6
scene.render.resolution_x=768
scene.render.resolution_y=580
scene.render.resolution_percentage=100
scene.render.filepath='//Volt.png'
scene.frame_set(194)
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active=actor
actor.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Volt.blend'))
if '--portrait' in sys.argv:
    bpy.ops.render.render(write_still=True)
