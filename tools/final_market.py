"""Run from Blender with --background --factory-startup -P tools/final_market.py.
Every fixture is an editable collection with its own origin, sharing linked meshes.
Coordinates in fixture calls are game X, height, Z. One Blender unit is one stud.
"""
import bpy,bmesh,math,json,sys,random
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parents[1]
out=root/'art/reference'
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
random.seed(73)
rng=random.uniform
pi=math.pi
def pos(x,y,z):return Vector((x,-z,y))
palette=dict(
    stone='B5B5C5', grout='858194', pearl='D4CDC8',cream='FFF6E6',silver='8E96A8',mist='CBCAD1',white='F6F3E9',
    blue='293D76',indigo='23335C',navy='1F2A44',charcoal='303341',iron='414554',steel='616777',black='191C26',
    oat='D9965E',honey='CD854E',copper='AC6036',umber='80462C',chestnut='6B4034',pear='85C841',leaf='4F9239',
    lime='ACD42D',gold='FFBF23',lemon='FFDA27',orange='FF7819',melon='FF9724',red='E93742',crimson='D22335',
    avocado='7FAA35',pool='47AAED',cobalt='3B66BE',dairy='FFF3CB',teal='338B7E',sky='63B5FF',cloud='F6FAFF',
    lightwarm='FFF0D5',lightcool='C3EDFF',glass='A6D9FA',glassice='97D6F2')
mats={};cache={}
for name,hexcode in palette.items():
    rgb=tuple((int(hexcode[i:i+2],16)/255+.055)**2.4/1.055**2.4 for i in (0,2,4))
    m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*rgb,1)
    if name=='stone':
        p.inputs['Specular IOR Level'].default_value=1
        p.inputs['Coat Weight'].default_value=.32
        p.inputs['Coat Roughness'].default_value=.22
    p.inputs['Roughness'].default_value=.18 if name in ('stone','grout','red','lime','orange','gold','lemon','crimson') else .38
    if name=='lightwarm':
        p.inputs['Emission Color'].default_value=(1,.82,.7,1)
        p.inputs['Emission Strength'].default_value=8
    elif name.startswith('light') or name in ('sky','cloud'):
        p.inputs['Emission Color'].default_value=(*rgb,1)
        p.inputs['Emission Strength'].default_value=4 if name.startswith('light') else 1.1
    if name.startswith('glass'):
        p.inputs['Alpha'].default_value=.12 if name=='glassice' else .035
        m.diffuse_color=(*rgb,p.inputs['Alpha'].default_value)
    mats[name]=m
def group(name,x=0,y=0,z=0,turn=0):
    global collection,origin
    collection=bpy.data.collections.new(name);scene.collection.children.link(collection)
    origin=bpy.data.objects.new(name,None);collection.objects.link(origin)
    origin.location=pos(x,y,z);origin.rotation_euler.z=turn;origin.empty_display_size=.4
def link(name,mesh,x,y,z):
    ob=bpy.data.objects.new(name,mesh);collection.objects.link(ob);ob.parent=origin
    ob.location=pos(x,y,z)
    return ob
def build(name,color,verts,faces,edge=0,smooth=False):
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces)
    me.materials.append(mats[color])
    bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if edge:bmesh.ops.bevel(bm,geom=list(bm.edges),offset=edge,segments=1,affect='EDGES',clamp_overlap=True)
    bm.to_mesh(me);bm.free();me.update()
    uv=me.uv_layers.new(name='Store projection')
    ext=[max(abs(v.co[i]) for v in me.vertices) or 1 for i in range(3)]
    for f in me.polygons:
        axis=max(range(3),key=lambda a:abs(f.normal[a]))
        i,j=((1,2),(0,2),(0,1))[axis]
        for index in f.loop_indices:
            v=me.vertices[me.loops[index].vertex_index].co
            uv.data[index].uv=(.5+.49*v[i]/ext[i],.5+.49*v[j]/ext[j])
        f.use_smooth=smooth
    return me
def box(name,x,y,z,w,h,d,color,b=0,tilt=0,roll=0):
    key=(w,h,d,color,b)
    if key not in cache:
        vs=[(i*w/2,j*d/2,k*h/2) for k in (-1,1) for j in (-1,1) for i in (-1,1)]
        cache[key]=build(name,color,vs,[(0,1,3,2),(4,5,7,6),(0,1,5,4),(2,3,7,6),(0,2,6,4),(1,3,7,5)],b)
    o=link(name,cache[key],x,y,z);o.rotation_euler=(tilt,roll,0);return o
def lathe(name,x,y,z,c,profile,n=8,smooth=False):
    key=(name,c,tuple(profile),n)
    if key not in cache:
        vs=[(r*math.cos(j*2*pi/n),r*math.sin(j*2*pi/n),a) for r,a in profile for j in range(n)]
        faces=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(profile)-1) for j in range(n)]
        faces.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
        cache[key]=build(name,c,vs,faces,0,smooth)
    return link(name,cache[key],x,y,z)
def lamp(name,x,y,z,power,size,c=(1,.83,.68),target=None,width=None):
    data=bpy.data.lights.new(name,'AREA')
    data.energy=power;data.size=size;data.color=c
    if width:data.shape='RECTANGLE';data.size_y=width
    ob=link(name,data,x,y,z)
    if target:ob.rotation_euler=(pos(*target)-ob.location).to_track_quat('-Z','Y').to_euler()
def proxy(name,p,s,vault=False):
    shape=dict(name=name,p=p,s=s,yaw=0,floor=False)
    if vault:shape['traverse']=True
    colliders.append(shape)
colliders=json.loads((root/'src/shared/CollisionData.lua').read_text().split('[==[')[1].split(']==]')[0])['Supermarket']
group('01 • Porcelain and concrete')
box('Tiled slab',0,-.35,0,88,.7,84,'stone')
for x in range(-40,41,4):box('Porcelain seam',x,.007,0,.035,.012,84,'grout')
for z in range(-38,39,4):box('Porcelain seam',0,.008,z,88,.012,.037,'grout')
box('Acoustic tile ceiling',0,22.1,0,88,.4,84,'mist')
for x in range(-40,41,5):box('Acoustic seam',x,21.896,0,.04,.015,84,'silver')
for z in range(-40,41,5):box('Acoustic seam',0,21.896,z,88,.016,.04,'silver')
for i,(x,z,r,l) in enumerate([(0,-42,0,88),(44,0,-pi/2,84),(0,42,pi,88),(-44,0,pi/2,84)]):
    group('02 • '+['Pantry wall','Cold section wall','Entry wall','Garden wall'][i],x,0,z,r)
    if i==3:
        box('Window sill wall',0,6,0,l,12,.6,'pearl')
        box('Spandrel',0,19.7,0,l,4.6,.6,'pearl')
        box('Window panes',0,14.7,0,l,5.4,.16,'glass')
        for u in range(-42,43,7):box('Window jamb',u,14.7,0,.2,5.4,.63,'navy')
        for h in (12,17.4):box('Window return',0,h,0,l,.24,.64,'navy')
        box('Horizon',0,15,-20,159,35,.3,'sky')
        for u in range(-60,62,10):
            t=rng(9,13.4)
            box('Street tree',u,6,-11,1.2,11,1.2,'chestnut')
            for dx,dy in [(-1,0),(1.5,-1),(0,2.4)]:
                box('Tree canopy',u+dx,t+dy,-11,3.8,3.6,4,'leaf' if dy<=0 else 'pear',.06)
            box('Summer cloud',u,17+rng(-1,2),-18,6,1,1,'cloud',.25)
        for u in [-27,0,27]:lamp('Window fill',u,15,1,3300,17,(.56,.74,1),(u,4,18),5)
    else:
        box('Lined wall',0,11,0,l,22,.6,'pearl')
        for u in [-32,-16,0,16,32]:
            box('Sconce',u,16,.58,2.2,.5,.65,'steel',.075)
            box('Sconce strip',u,15.87,.93,1.99,.19,.07,'lightwarm')
            lamp('Wall wash',u,15.65,1.4,145,1.8,(1,.68,.4),(u,10,.1),.38)
    for h in (.45,8.45):box('Sapphire band',0,h,.32,l,.86 if h<1 else 1.25,.11,'blue')
    for h in (4,8,12,16,20):
        if i!=3 or h!=16:box('Panel joint',0,h,.303,l,.026,.02,'mist')
    for u in [-40,-20,0,20,40]:
        if i==3 and u==20:continue
        box('Steel column',u,11,.46,1.08,22,.92,'blue',.045)
    if i in (2,3):
        if i==3:group('02 • Cart entrance',-44,0,-20,r)
        box('Door surround',0,3.65,.56,6.25,7.3,.46,'silver',.05)
        for s in (-1,1):
            box('Double door',s*1.39,3.47,.84,2.72,6.94,.18,'indigo',.04)
            box('Porthole',s*1.25,4.87,.96,.78,2,.14,'sky',.035)
            box('Pull handle',s*.39,3.18,1.15,.16,1,.25,'silver',.03)
        box('Checkout emblem',0,10.16,.72,6.5,3.65,.5,'blue',.14)
        # Pictogram built from rails and lathed rollers.
        for dx,dy,w,h,a in [(-1.22,1,.65,.14,0),(-.76,.06,.15,2,.28),(0,-.89,1.8,.13,0),(.1,.63,2,.15,0),(.24,-.43,1.69,.13,0),(1.03,.1,.14,1.16,.21),(.11,.05,1.82,.1,0),(-.24,.12,.12,1.02,-.11),(.44,.12,.12,1.02,.05)]:
            box('Cart rail',dx,10.16+dy,1.06,w,h,.1,'white',.02,roll=a)
        for dx in (-.52,.7):
            wheel=lathe('Cart wheel',dx,8.95,1.08,'white',[(.2,-.06),(.2,.06)],12);wheel.rotation_euler.x=pi/2
group('03 • Structural grid')
for x in [-26,-7,11,25]:
    lamp('Warm reflection',x,15,-36,320,2.8,(1,.67,.42),(x,0,-15),.86)

for x in [-40,-20,0,20,40]:
    box('Ceiling girder',x,21.22,0,1.12,1.35,83.6,'blue',.045)
for z in [-42,-22,-2,18,38]:
    box('Cross girder',0,21.2,z,87.7,1.4,1.25,'blue',.045)
for z in [-22,18]:
    box('Air plenum',0,19.9,z,86,.82,1.08,'silver',.1)
    for x in (-30,-10,10,30):
        box('Air vent',x,19.7,z,3.5,1.32,2.48,'mist',.12)
        for j in range(-3,4):
            box('Vent louvre',x,19.035,z+j*.255,2.97,.035,.12,'steel')
for x in (-29,-10,10,29):
    for z in (-32,-12,8,28):
        box('Suspended stem',x,20.31,z,.14,3.12,.14,'steel')
        box('Pendant canopy',x,18.88,z,3.56,.58,3.45,'iron',.065)
        box('Luminaire',x,18.54,z,3.39,.16,3.3,'lightwarm',.035)
        lamp('Shop illumination',x,18.4,z,1250,3.2,(1,.846,.72))
def fruit(c,x,y,z):
    if c=='banana':
        k='banana'
        if k not in cache:
            vs=[]
            for u,h,r in [(-.67,.37,.045),(-.44,.09,.2),(0,0,.24),(.42,.14,.16),(.6,.53,.05)]:
                for j in range(5):
                    t=j*math.tau/5;vs.append((u,r*math.cos(t),h+r*math.sin(t)))
            faces=[(i*5+j,i*5+(j+1)%5,i*5+5+(j+1)%5,i*5+j+5) for i in range(4) for j in range(5)]
            cache[k]=build('Banana','lemon',vs,faces+[tuple(range(5)),tuple(range(20,25))],smooth=True)
        for d in (-.195,.195):
            o=link('Banana',cache[k],x,y-.08,z+d);o.rotation_euler.z=rng(-.42,.42)
    else:
        apple=c in ('red','lime','crimson')
        rings=[(.25,-.44),(.48,-.17),(.53,.18),(.37,.44),(.1,.37)] if apple else [(.2,-.45),(.47,-.2),(.49,.16),(.32,.39),(.079,.448)]
        o=lathe('Orchard' if apple else 'Citrus',x,y,z,c,rings,10 if col==1 or row==2 else 8,True)
        o.rotation_euler=(rng(-.17,.17),rng(-.16,.16),rng(0,2))
        s=rng(.93,1.07);o.scale=(s,s,1)
        if c in ("orange","melon"):box("Navels",x,y+.455,z,.094,.034,.088,"umber",roll=.053)
        if apple:box('Stalk',x,y+.455,z,.065,.205,.066,'umber',roll=rng(-.4,.4))
colliders=[row for row in colliders if row['name'] not in ('Produce island','Checkout counter')]
for row,z in enumerate((-22,2,26)):
    for col,x in enumerate((-25,0,25)):
        if row==2 and col==1:x=-3.7
        if row==2 and col==2:x=21.9
        if row==1:z=10 if col==0 else 2
        proxy('Produce island',[x,1.98,z],[12,3.96,8],True)
        group('04 • Produce '+str(1+col+row*3),x,0,z)
        box('Tub',0,1.5,0,11.93,3,7.94,'charcoal',.09)
        for side in (-1,1):
            for i in range(3):
                box('Long slat',0,.72+i*.72,side*3.96,11.26,.7,.13,('copper','honey','copper')[i],.02)
                box('End slat',side*5.94,.72+i*.72,0,.13,.7,7.21,('copper','honey','copper')[i],.02)
        box('Tray lip',0,2.91,0,12.1,.54,8.08,'iron',.056)
        for j in range(7):
            c=(('banana','lemon','lime'),('red','orange','lime'),('lemon','red','lime'))[row][col]
            if (row,col)==(1,1) and j<5:c='red'
            if (row,col)==(2,1) and j>=3:c='lemon'
            for i in range(9 if c=='banana' else 10):
                xx=(i-(4 if c=='banana' else 4.5))*(1.2 if c=='banana' else 1.06)+rng(-.045,.045)
                yy=3.31+min(i,9-i,j,6-j)*.123+rng(-.05,.05)
                fruit(c,xx,yy,(j-3)*1.015+rng(-.045,.045))
def rack(x,z,w,side,idx):
    group('05 • Groceries '+str(idx),x,0,z,pi/2 if side else 0)
    d=3.58 if side else 5.54
    box('Cabinet',0,4.2,-.49,w,8.4,d-1.25,'charcoal',.05)
    for sign in [-1,1]:box('End post',sign*(w/2-.225),4.18,0,.44,8.36,d,'iron',.035)
    for j in range(5):
        box('Lip',0,j*1.86+.51,.05,w-.87,.28,d,'steel',.038)
        if j==4:break
        n=10 if side else 8
        c=('orange','gold','red','avocado','cobalt','crimson','teal')[(idx*3+j)%7]
        for i in range(n):
            ch=c if i<n-3 else ('red','gold','avocado','orange')[(idx+j)%4]
            u=(i+.5-n/2)*(w-.96)/n
            y=.72+j*1.86
            if (j+idx)%3==0:
                lathe('Canister',u,y,d/2-.65,ch,[(.38,0),(.38,1.03),(.22,1.19),(.22,1.44)],7,True)
                box('Juice label',u,y+.54,d/2-.273,.44,.49,.045,'dairy')
            else:
                box('Carton',u,y+.68,d/2-.61,(w-1)/n-.064,1.36,1,ch)
                box('Brand ribbon',u,y+.88,d/2-.096,(w-1)/n-.063,.44,.042,'dairy')
                box('Fruit emblem',u,y+.88,d/2-.063,.32,.32,.038,('orange','crimson','avocado')[(idx+j)%3],roll=pi/4)
for i in range(6):rack(-18.6+i*8.6,-38.2,8.6,False,i)
for i,z in enumerate((-23,-7,9)):rack(40.2,z,14,True,i+6)
group('06 • Awning',3,0,-38.2)
for i in range(25):
    x=2.124*(i-12);c='crimson' if i%2==0 else 'white'
    box('Canvas',x,9.68,.35,2.126,.23,6.52,c,.035,.335)
    box('Valance',x,8.19,3.385,2.12,1.03,.39,c,.15)
for x in (-16,0,16):lamp('Shelf fill',x,7.75,3.5,138,10,(1,.75,.51),(x,2,2),.45)
colliders=[row for row in colliders if row["name"]!="Tall drink fridge"]
for i,x in enumerate((33.5,39.5)):
    proxy('Tall drink fridge',[x,5.5,-38],[5.5,11,5.3])
    group('07 • Cooler '+str(i+1),x,0,-38)
    box('Refrigerator',0,5.5,-.65,5.5,11,4,'iron',.07)
    box('Bright panel',0,5.5,1.44,5,9.3,.13,'pool')
    for row in range(5):
        y=row*1.85+1.05
        box('Glazed shelf',0,y,2,4.9,.09,1.08,'lightcool')
        for col in range(5):
            x=(col-2)*.92
            lathe('Filtered water',x,y,2,'dairy',[(.31,.09),(.31,.97),(.16,1.19),(.16,1.4)],6,True)
            box('Label',x,y+.71,2.27,.6,.52,.045,'pool')
    for k in (-1,1):
        box('Strip',2.44*k,5.55,2.36,.11,9.2,.1,'lightcool')
        box('Frame',2.61*k,5.5,2,.23,10.8,1.28,'iron')
    box('Swing door',0,5.5,2.58,5,9.14,.08,'glassice')
for i,z in enumerate((-31,-8,25)):
    group('08 • Checkout '+str(i+1),-38,0,z)
    proxy('Checkout counter',[-38,1.63,z],[6.2,3.26,10.2],True)
    box('Register desk',0,1.47,0,5.86,2.94,10,'iron',.1)
    box('Polished top',0,3.1,0,6.2,.32,10.2,'mist',.06)
    box('Conveyor',0,3.28,.9,4.72,.08,7.6,'charcoal',.025)
    for k in (-1,1):
        box('Post',0,3.8,k*2.9,.4,1.1,.45,'black',.07)
        box('Register',0,4.48,k*2.9,.41,1.39,2.29,'navy',.085,roll=-.2)
        box('Screen',.21,4.48,k*2.9,.05,1.17,2.07,'blue',.024,roll=-.2)
        box('Cash drawer',0,3.48,k*2.9,1.78,.39,2.41,'iron',.07)
(out/'Supermarket-collision.json').write_text(json.dumps(colliders,indent=2)+'\n')
group('09 • Photography')
cam=link('Fresh market',bpy.data.cameras.new('Interior lens'),15.5,6.98,39.9)
scene.camera=cam;cam.data.lens=25.3;cam.data.clip_end=350
cam.rotation_euler=(pos(.45,8.9,2)-cam.location).to_track_quat('-Z','Y').to_euler()
scene.world=bpy.data.worlds.new('Sky')
scene.world.color=(.56,.75,1)
scene.render.engine='CYCLES';scene.cycles.samples=5 if '--proof' in sys.argv else 16
scene.cycles.max_bounces=4;scene.cycles.use_denoising=True
scene.render.resolution_x=1600;scene.render.resolution_y=900
scene.render.resolution_percentage=55 if '--proof' in sys.argv else 100
scene.view_settings.view_transform='Khronos PBR Neutral'
scene.render.filepath=str(out/('Supermarket-proof.png' if '--proof' in sys.argv else 'Supermarket.png'))
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='MATERIAL'
print('Evaluated triangles',sum(len(face.vertices)-2 for ob in scene.objects if ob.type=='MESH' for face in ob.data.polygons),flush=True)
if '--proof' not in sys.argv:
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Supermarket.blend'),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out/'Supermarket.glb'),export_format='GLB',export_apply=True,export_yup=True)
bpy.ops.render.render(write_still=True)
