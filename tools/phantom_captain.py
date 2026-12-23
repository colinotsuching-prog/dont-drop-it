"""Build the Wake of the Mariner captain, FBX and sampled rigid skeletal tracks.
Blender --background --factory-startup --python-exit-code 1 --python tools/phantom_captain.py
All authored dimensions use +Y up, +Z forward and studs. Vertices are converted only once.
"""
from pathlib import Path
from math import pi, tau, sin, cos, radians, floor
import bpy, bmesh, json, sys, random, hashlib
from mathutils import Vector as V, Matrix as M

OUT=Path(__file__).resolve().parents[1]/'art/phantom/captain'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.name='Wake of the Mariner'
scene.render.fps=24
scene.frame_start,scene.frame_end=1,241
scene.unit_settings.system='METRIC'
scene.unit_settings.scale_length=.01
B=M(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
Bi=B.transposed()
def at(p): return M.Translation(V(p))
def R(x=0,y=0,z=0):
    return M.Rotation(radians(y),4,'Y') @ M.Rotation(radians(x),4,'X') @ M.Rotation(radians(z),4,'Z')
def rgb(h):
    v=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [c/12.92 if c<.04045 else ((c+.055)/1.055)**2.4 for c in v]
materials={}
def mat(k,h,emit=0,alpha=1,metal=.03,textured=False):
    m=bpy.data.materials.new(k)
    m.use_nodes=True
    rgba=(*rgb(h),1)
    m.diffuse_color=(*rgba[:3],alpha)
    nt=m.node_tree
    sh=nt.nodes.get('Principled BSDF').inputs
    sh['Base Color'].default_value=rgba
    sh['Roughness'].default_value=.46 if metal>.2 else .78
    sh['Metallic'].default_value=metal
    sh['Emission Color'].default_value=rgba
    sh['Emission Strength'].default_value=emit
    sh['Alpha'].default_value=alpha
    if textured:
        n=nt.nodes.new('ShaderNodeTexNoise')
        n.location=(-680,120)
        n.inputs['Scale'].default_value=33
        n.inputs['Detail'].default_value=4.5
        n.inputs['Roughness'].default_value=.68
        ramp=nt.nodes.new('ShaderNodeValToRGB')
        ramp.location=(-420,180)
        ramp.color_ramp.elements[0].position=.17
        ramp.color_ramp.elements[0].color=(*(c*.48 for c in rgba[:3]),1)
        ramp.color_ramp.elements[1].position=.82
        ramp.color_ramp.elements[1].color=(*(min(1,c*1.75) for c in rgba[:3]),1)
        bump=nt.nodes.new('ShaderNodeBump')
        bump.location=(-310,-105)
        bump.inputs['Strength'].default_value=.18
        bump.inputs['Distance'].default_value=.003
        nt.links.new(n.outputs['Fac'],bump.inputs['Height'])
        nt.links.new(bump.outputs['Normal'],sh['Normal'])
        nt.links.new(n.outputs['Fac'],ramp.inputs[0])
        nt.links.new(ramp.outputs[0],sh['Base Color'])
    materials[k]=(m,dict(color='#'+h,neon=emit>=1,alpha=alpha))
mat('Skin','63CC9C',.17)
mat('Deep','256F61',.07)
mat('Gleam','7EFFCB',.54)
mat('Eyes','43FFA0',5.4)
mat('Mint','34F8A4',1.55)
mat('Ink','06101C')
mat('Hair','0D242B')
mat('Coat','23304C',textured=True)
mat('Hem','38526C',textured=True)
mat('Shadow','111F34',textured=True)
mat('Gold','ECBD6B',metal=.62,textured=True)
mat('Patina','AC8052',metal=.48,textured=True)
mat('Pearl','BFE7D1',textured=True)
mat('Storm','648E88',textured=True)
mat('Tide','10A981',.6,.70)
mat('Froth','59FFAA',1.5,.70)
mat('Veil','0DD892',.42,.33)

# Nested rigid sections allow each bony silhouette to match the independent
# pivots on low-memory clients, without depending on a skin importer.
bones={}
def joint(n,p,parent=None,h=.42):
    bones[n]=(V(p),parent,h)
joint('Root',(0,3.55,0),None,.6)
joint('Chest',(0,3.64,0),'Root',1.78)
joint('Head',(0,5.63,0),'Chest',1.49)
joint('Smile',(0,6.13,.797),'Head',.13)
for s,k in [(-1,'L'),(1,'R')]:
    joint('Brow'+k,(s*.365,6.69,.81),'Head',.12)
    joint('Shoulder'+k,(s*1.04,5.18,0),'Chest')
    joint('Arm'+k,(s*1.32,5.08,0),'Shoulder'+k,-1.52)
    joint('Hand'+k,(s*1.43,3.55,0),'Arm'+k,-.62)
    joint('Coat'+k,(s*.65,3.95,-.13),'Chest',-1.15)
for i,y in enumerate([3.84,3.10,2.36,1.62,.88],1):
    joint('Tail'+str(i),(0,y,0),'Root' if i==1 else 'Tail'+str(i-1),-.68)
armdata=bpy.data.armatures.new('MarinerSkeleton')
arm=bpy.data.objects.new('Captain',armdata)
scene.collection.objects.link(arm)
arm.show_in_front=True
armdata.display_type='STICK'
bpy.context.view_layer.objects.active=arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for name,(p,parent,h) in bones.items():
    b=armdata.edit_bones.new(name)
    b.head=B@p
    b.tail=B@(p+V((0,h,0)))
    if parent: b.parent=armdata.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')

# Closed surfaces, one geometry batch per moving bone and material.
groups={}
def solid(c,verts,faces):
    v,f=groups.setdefault((bone,c),([],[]))
    n=len(v)
    v.extend(B@V(a) for a in verts)
    f.extend([n+i for i in face] for face in faces)
def loft(c,rows):
    n=len(rows[0]);last=(len(rows)-1)*n
    assert all(len(r)==n for r in rows)
    fs=[list(reversed(range(n))),list(range(last,last+n))]
    for l in range(0,last,n):
        for j in range(n):
            a=l+j;b=l+(j+1)%n
            fs.append((a,b,b+n,a+n))
    solid(c,[p for r in rows for p in r],fs)
def row(x,y,z,w,d,b=.09):
    b=min(b,w*.48,d*.48)
    return [(x+u,y,z+v) for u,v in [(w-b,d),(-w+b,d),(-w,d-b),(-w,-d+b),(-w+b,-d),(w-b,-d),(w,-d+b),(w,d-b)]]
def slab(c,p,sz,b=.025,rot=None):
    w,h,d=[a/2 for a in sz]
    a=min(b,w*.4,h*.4,d*.4)
    base=at(p)@(rot or M.Identity(4))
    loft(c,[[base@V(pt) for pt in row(0,y,0,w-bb,d-bb,a)] for y,bb in [(-h,a),(-h+a,0),(h-a,0),(h,a)]])
def panel(c,points,depth=.045):
    # Extrude polygon in the local viewing direction. Panels can rake
    # forward at one edge and still have a visible cut thickness.
    if isinstance(depth,(float,int)): depth=(0,0,-depth)
    loft(c,[points,[V(p)+V(depth) for p in points]])
def tube(c,nodes,radii,N=6):
    nodes=list(map(V,nodes))
    rows=[]
    for i,p in enumerate(nodes):
        axis=(nodes[min(len(nodes)-1,i+1)]-nodes[max(0,i-1)]).normalized()
        v=axis.cross(V((0,0,1)))
        if v.length<.06:v=axis.cross(V((1,0,0)))
        v.normalize();w=axis.cross(v)
        r=radii[i] if isinstance(radii,(list,tuple)) else radii
        rows.append([p+r*(v*cos(tau*j/N)+w*sin(tau*j/N)) for j in range(N)])
    loft(c,rows)
def side(c,s,pts,depth=.05):
    panel(c,[(x*s,y,z) for x,y,z in pts],depth)
def gem(c,x,y,z,w,h,d):
    solid(c,[(x-w,y,z),(x,y+h,z),(x+w,y,z),(x,y-h,z),(x,y,z+d),(x,y,z-d)],
          [(a,(a+1)%4,k) for a in range(4) for k in (4,5)])
def button(c,x,y,z,r):
    tube(c,[(x,y,z-.032),(x,y,z+.016),(x,y,z+.045)],[r,r,r*.76],7)

# Face, temples and the captain's tilted grin. The upper eye edge is
# partially masked by two separately animated brow bones.
bone='Head'
loft('Skin',[row(0,y,0,w,d,b) for y,w,d,b in [
    (5.64,.72,.655,.085),(5.69,.854,.76,.15),(5.79,.919,.789,.186),
    (6.99,.92,.79,.186),(7.14,.874,.749,.15),(7.22,.781,.663,.12)]])
slab('Hair',(0,6.59,-.54),(1.93,1.38,.93),.115)
for s,k in [(-1,'L'),(1,'R')]:
    bone='Head'
    # Split locks and worn temples.
    side('Hair',s,[(.63,7.13,.86),(.927,6.99,.73),(.97,5.91,.67),(.77,6.06,.772),(.756,6.73,.79)],1.29)
    side('Ink',s,[(.817,6.57,.758),(1.045,6.76,.62),(1.005,5.88,.58),(.94,6.016,.69),(.881,5.95,.727)],.56)
    side('Hair',s,[(.841,6.95,.50),(1.09,6.33,.26),(1.16,5.98,.21),(.91,6.18,.37)],.91)
    side('Deep',s,[(.126,6.57,.797),(.576,6.747,.797),(.596,6.42,.797),(.456,6.326,.797),(.18,6.403,.797)],.018)
    side('Eyes',s,[(.167,6.591,.813),(.546,6.719,.813),(.536,6.446,.813),(.455,6.425,.813),(.177,6.45,.813)],.019)
    side('Gleam',s,[(.18,6.407,.804),(.517,6.377,.804),(.459,6.352,.804)],.013)
    bone='Brow'+k
    side('Hair',s,[(.069,6.638,.833),(.607,6.87,.833),(.667,6.76,.833),(.163,6.521,.833)],.036)
bone='Head'
panel('Deep',[(.58,6.349,.799),(.52,6.28,.799),(.552,6.208,.799),(.443,6.065,.799),(.516,6.208,.799),(.48,6.276,.799)],.013)
panel('Gleam',[(.601,6.315,.801),(.544,6.273,.801),(.572,6.211,.801)],.012)
panel('Ink',[(-.38,6.142,.811),(-.118,6.127,.811),(.024,6.143,.811),(.024,6.081,.811),(-.12,6.088,.811)],.021)
bone='Smile'
panel('Ink',[(-.028,6.139,.812),(.267,6.152,.812),(.438,6.204,.812),(.332,6.124,.812),(.05,6.08,.812),(-.026,6.085,.812)],.018)
bone='Head'
# Brass compass earring with a suspended shard.
for side_sign in [-1,1]:
    x=side_sign*.977
    tube('Gold',[(x+.092*cos(i*tau/12),5.991+.131*sin(i*tau/12),.68) for i in range(13)],.02,5)
    gem('Gold',x,5.813,.685,.06,.102,.025)
    gem('Mint',x,5.813,.708,.032,.061,.015)

# Broken tricorn. The three raised corners rise from a flared, sculpted
# underside. A split binding follows each ragged cut and torn peak.
loft('Coat',[row(0,6.98,0,1.11,1.03,.35),row(0,7.73,-.03,.99,.88,.29),row(0,7.916,-.08,.84,.78,.24)])
loft('Shadow',[row(0,6.944,0,1.194,1.08,.38),row(0,7.156,0,1.16,1.06,.34)])
N=27
def brim(t,scale=1,rise=0):
    a=tau*t/N
    r=1+.14*cos(3*a)
    return (1.777*sin(a)*r*scale,6.973+rise+.103*cos(a)+.122*cos(3*a)*scale+.037*sin(5*a),1.201*cos(a)*r*scale)
loft('Shadow',[[brim(i,k,h) for i in range(N)]for k,h in [(.82,-.097),(1,-.026),(1,.074),(.82,.109)]])
for s in [-1,1]:
    # Faceted lower rim and rear sweep of the wings.
    side('Coat',s,[(.06,7.025,1.28),(.87,7.646,.96),(1.98,7.49,.12),(1.88,6.933,.03),(.847,6.803,.78)],.32)
    side('Hem',s,[(.96,7.156,.721),(1.379,7.84,-1.05),(1.633,7.233,-.835),(1.81,6.927,-.32),(1.687,6.781,.33)],(.09*s,-.088,-.12))
    tube('Patina',[(s*.802,7.307,.61),(s*1.379,7.835,-1.05),(s*1.606,7.243,-.81)],.046)
    side('Shadow',s,[(0,7.2,1.41),(.93,7.046,1.128),(1.977,6.892,.729),(1.833,6.784,.518),(.725,6.894,.961),(0,6.958,1.12)],.13)
    # The front crest has a notched bite and two edge tears.
    outline=[(0,7.095,1.42),(.637,6.949,1.307),(.841,6.93,1.219),(.944,7.051,1.178),(.996,6.905,1.146),
             (1.493,6.757,.889),(1.978,6.883,.699),(1.724,7.33,.775),(1.556,7.532,.841),
             (1.463,7.461,.91),(1.485,7.58,.874),(1.05,7.656,1.024),(.69,7.992,1.125),
             (.592,7.849,1.158),(.54,8.091,1.187),(.292,8.342,1.23),(0,8.498,1.243)]
    side('Coat',s,outline,.184)
    binding=outline[6:]
    tube('Patina',[(s*x,y,z+.025)for x,y,z in binding],.04)
    tube('Gold',[(s*x,y+.012,z+.051)for x,y,z in binding[4:]],.022,5)
    tube('Hem',[(s*x,y,z+.047)for x,y,z in outline[:7]],.043,6)
    # Embroidered edge and holes in the hat felt.
    tube('Patina',[(s*.23,7.315,1.428),(s*.652,7.136,1.322),(s*.803,7.075,1.268)],.016,5)
    side('Shadow',s,[(1.057,7.439,1.164),(1.24,7.19,1.089),(1.129,7.218,1.15)],.022)
    side('Ink',s,[(1.575,7.11,.989),(1.639,6.986,.935),(1.46,6.89,1.035)],.018)
    side('Hem',s,[(.608,7.769,1.282),(.861,7.329,1.265),(.7,7.473,1.303)],.02)
    for j in range(3):
        x=1.26+j*.099
        tube('Patina',[(s*x,7.38+j*.012,1.128-j*.05),(s*(x+.049),7.327+j*.012,1.125-j*.05)],.014,4)
# Carved eight-point compass over a verdigris brass dial and star sapphire.
tube('Gold',[(.254*sin(i*tau/16),7.655+.255*cos(i*tau/16),1.415) for i in range(17)],.029,6)
for i in range(8):
    a=i*pi/4
    r=.254 if i%2 else (.539 if i==0 else .427)
    p=V((0,7.655,1.421))
    v=V((sin(a),cos(a),0));w=V((cos(a),-sin(a),0))
    for s,c in ((-1,'Patina'),(1,'Gold')):
        panel(c,[p,p+v*r,p+v*.129+w*(s*.089)],.048)
gem('Shadow',0,7.655,1.471,.145,.235,.035)
gem('Mint',0,7.655,1.495,.099,.167,.03)

# The cravat and folded lapels remain bright even in a minimal fill light.
bone='Chest'
loft('Skin',[row(0,5.205,0,.45,.462,.08),row(0,5.863,0,.526,.537,.1)])
loft('Coat',[row(0,3.425,0,.926,.583),row(0,3.962,0,.881,.565),
             row(0,5.142,0,1.168,.664),row(0,5.341,0,1.029,.576)])
loft('Shadow',[row(0,3.684,.015,.961,.596),row(0,3.921,.027,.967,.602)])
panel('Hem',[(-.641,5.444,.64),(-.308,4.487,.629),(0,4.12,.632),(.308,4.487,.629),(.641,5.444,.64)],.14)
panel('Pearl',[(-.48,5.441,.709),(-.195,5.081,.75),(0,5.169,.78),(.195,5.081,.75),(.48,5.441,.709),(.269,5.421,.77),
               (0,5.259,.824),(-.269,5.421,.77)],.095)
panel('Pearl',[(-.246,5.138,.798),(-.39,4.723,.746),(-.105,4.824,.778),(.03,4.497,.739),(.21,4.843,.767),
               (.313,4.74,.74),(.277,5.093,.781),(0,5.248,.825)],.098)
gem('Gold',0,5.145,.828,.167,.183,.062)
gem('Mint',0,5.145,.877,.079,.122,.047)
gem('Gold',0,3.796,.697,.316,.226,.066)
gem('Shadow',0,3.796,.753,.234,.158,.035)
gem('Mint',0,3.796,.789,.139,.101,.018)
for s in [-1,1]:
    side('Hem',s,[(.73,4.688,.69),(1.229,5.895,.572),(1.418,5.985,-.545),(.789,5.482,-.66)],.202)
    side('Shadow',s,[(.515,4.534,.784),(1.234,5.92,.629),(.522,5.601,.419),(.401,5.397,.584)],.154)
    tube('Patina',[(s*.402,3.56,.67),(s*.503,4.788,.808),(s*1.243,5.944,.648),(s*1.381,5.976,-.492)],[.052,.068,.063,.043],5)
    side('Hem',s,[(.423,3.605,.724),(.367,4.626,.819),(.596,5.276,.853),(1.199,5.895,.695),(.723,5.193,.811),(.874,5.096,.786),(.568,4.846,.785),(.60,3.554,.687)],.07)
    side('Gold',s,[(.379,3.701,.75),(.35,4.622,.84),(.579,5.292,.877),(1.185,5.909,.719),(.591,5.231,.895),(.407,4.575,.859),(.422,3.714,.765)],.03)
    for j in range(3):
        y=4.134+j*.324
        p=s*(.623+j*.044)
        slab('Patina',(p,y,.767),(.313,.125,.126),.021,R(0,s*6,s*9))
        button('Gold',p,y,.826,.054)
# Torn coat with separately moving tails and a scalloped epaulette.
for s,k in [(-1,'L'),(1,'R')]:
    bone='Coat'+k
    side('Coat',s,[(.361,3.74,.700),(.99,3.898,.571),(1.7,2.373,.014),(1.376,2.61,.21),(1.382,2.273,.221),
                   (1.044,2.639,.349),(.807,2.19,.409),(.754,2.639,.52),(.513,2.402,.611)],.458)
    side('Shadow',s,[(.426,3.814,-.033),(.939,3.784,-.03),(1.639,2.515,-.651),(1.275,2.662,-.675),(1.082,1.958,-.824),
                     (.712,2.381,-.676),(.532,1.758,-.742),(.103,2.714,-.486)],.34)
    side('Hem',s,[(.326,3.821,.757),(.52,2.398,.639),(.697,2.706,.564),(.657,3.245,.678),(.478,3.804,.75)],.074)
    tube('Hem',[(s*.76,3.646,.666),(s*.95,3.037,.533),(s*1.201,2.678,.343)],[.061,.055,.004],5)
    bone='Arm'+k
    loft('Coat',[row(1.435*s,3.553,0,.43,.464,.08),row(1.444*s,4.159,0,.388,.402),
                 row(1.392*s,4.821,0,.475,.467),row(1.361*s,5.204,0,.48,.444,.15)])
    loft('Hem',[row(1.452*s,3.412,0,.522,.526),row(1.423*s,3.939,0,.498,.478)])
    for y,rad in [(3.385,.551),(3.885,.51)]:
        loft('Gold',[row(1.451*s,y,0,rad,rad),row(1.451*s,y+.074,0,rad-.013,rad-.003)])
    for j in range(2):button('Gold',s*(1.685-j*.026),3.582+.155*j,.502,.051)
    bone='Hand'+k
    slab('Skin',(s*1.452,3.065,-.037),(.756,.819,.794),.069,R(-7,0,s*3))
    slab('Skin',(s*1.356,3.139,.363),(.373,.427,.227),.045,R(0,0,-21*s))
    for j in range(2):
        side('Gleam',s,[(1.61,2.77+j*.122,.381),(1.789,2.748+j*.127,.352),(1.75,2.688+j*.129,.377)],.021)
    bone='Shoulder'+k
    loft('Shadow',[row(1.476*s,4.753,0,.547,.591),row(1.397*s,5.197,0,.573,.6),row(1.295*s,5.391,0,.39,.454)])
    side('Hem',s,[(.955,5.328,.454),(1.4,5.453,.56),(1.82,5.31,.644),(2.215,4.69,.67),(1.83,4.83,.69),
                  (1.76,4.537,.69),(1.456,4.773,.676),(1.263,4.691,.634)],1.14)
    side('Shadow',s,[(1.526,5.422,.671),(1.177,5.26,.68),(1.511,4.772,.712),(1.649,4.994,.712),(2.015,4.925,.712)],.101)
    tube('Gold',[(s*1.007,5.328,.621),(s*1.391,5.448,.669),(s*1.794,5.32,.703),(s*2.19,4.713,.695)],[.043,.049,.041,.008])
    gem('Gold',s*1.506,5.176,.749,.098,.127,.051)

# Glossy nested flame sections. Adjacent sections overlap across the joints to
# leave no visible gap when a swell travels through the floating lower body.
def center(u):
    amp=sin(pi*u)
    return V((.045*u+.39*sin(2.19*pi*u)*amp,3.944-3.806*u,.071+.226*sin(3*pi*u)*amp))
for j in range(5):
    bone='Tail'+str(j+1)
    def tail(t):
        return center(t),(.82*(1-t)**.76+.023)
    for i,c in enumerate(['Tide','Veil']):
        rows=[]
        for q in range(6):
            t=min(1,max(0,j*.2+q*.041))
            p,r=tail(t)
            pts=[]
            for idx in range(10):
                a=tau*idx/10
                dr=r*(1+.082*sin(3*a+11*t)+.043*cos(7*a-13*t))*(.857 if i==0 else 1.24)
                pts.append(p+V((dr*cos(a),.129*sin(a*3-11*t)*r,dr*sin(a))))
            rows.append(pts)
        loft(c,rows)
    for lane in range(3):
        rows=[]
        for q in range(7):
            t=min(1,max(0,j*.2+q*.034))
            p,r=tail(t)
            a=t*7.2+lane*tau/3+.33*sin(t*9)
            ray=V((cos(a),0,sin(a)))
            sideward=V((-sin(a),0,cos(a)))
            w=.183*r*(1+.54*cos(lane+t*23))
            P=p+ray*r*.953
            rows.append([P+sideward*w,P+ray*r*.123,P-sideward*w,P-ray*r*.11])
        loft('Froth',rows)
    for lane in range(2):
        rows=[]
        for q in range(6):
            t=min(1,max(0,j*.2+.17-q*.054))
            p,r=tail(t)
            a=t*6.7+lane*pi+.42*j
            ray=V((cos(a),0,sin(a)))
            across=V((-sin(a),0,cos(a)))
            P=p+ray*r*(.785+q*.235)
            w=r*(.144*(1-q/5)+.018)
            rows.append([P+across*w,P+ray*w*.5,P-across*w,P-ray*w*.63])
        loft('Froth' if lane else 'Veil',rows)

# Finalise all meshes using Blender's tessellation and normal tools.
parts=[]
for (jointname,c),(verts,faces) in groups.items():
    name='Eyes' if c=='Eyes' else jointname+'_'+c
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.validate()
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(f.calc_area()>1e-11 for f in bm.faces),name
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    mesh.materials.append(materials[c][0])
    for f in mesh.polygons:f.use_smooth=c in ('Veil','Tide')
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    vg=obj.vertex_groups.new(name=jointname)
    vg.add(range(len(mesh.vertices)),1.0,'REPLACE')
    obj.parent=arm
    obj.modifiers.new('Mariner','ARMATURE').object=arm
    parts.append(dict(name=name,bone=jointname,**materials[c][1],
        v=[[round(x,6) for x in Bi@v.co] for v in mesh.vertices],f=[list(f.vertices) for f in mesh.polygons]))
print('Geometry',len(parts),'batches,',sum(len(p['f'])for p in parts),'tris')

def ramp(a,b,t):
    t=max(0,min(1,(t-a)/(b-a)))
    return t*t*(3-2*t)
def curve(t,*ks):
    for (a,x),(b,y) in zip(ks,ks[1:]):
        if t<=b:return x+(y-x)*ramp(a,b,t)
    return ks[-1][1]

prev={}
def pose(name,tr):
    pb=arm.pose.bones[name]
    basis=pb.bone.matrix_local.to_3x3().to_4x4()
    pb.rotation_mode='QUATERNION'
    pb.matrix_basis=basis.inverted()@B@tr@Bi@basis
    if name in prev and pb.rotation_quaternion.dot(prev[name])<0:
        pb.rotation_quaternion.negate()
    prev[name]=pb.rotation_quaternion.copy()
    for prop in ('location','rotation_quaternion'):
        pb.keyframe_insert(data_path=prop,frame=frame,group=name)

for frame in range(1,242,2):
    t=(frame-1)/24
    def anim(*keys):return curve(t,*keys)
    rise=anim((2.09,-9.25),(3.68,.246),(4.27,-.034),(4.86,.014))
    pulse=anim((7.64,0),(7.96,-.055),(8.23,.095),(8.69,0))
    pitch=anim((2.08,8),(3.59,-4),(4.06,0),(6.14,2),(6.64,-.54),(7.6,.7),(8,2.51),(8.24,-3.22),(8.9,0))
    yaw=anim((2.16,19),(3.77,-5),(4.61,-18),(5.54,18),(6.32,20),(6.64,-2),(6.94,0))
    pose('Root',at((.048*sin(2*t),rise+pulse+.078*sin(2.94*t),.063*cos(t*2.42))))
    pose('Chest',R(pitch,yaw,1.34*sin(2.26*t)))
    head=anim((2.18,-17),(3.19,2),(3.84,-7),(4.38,-35),(4.91,-30),(5.34,35),(5.7,29),(6.19,39),(6.3,42),(6.52,-9),(6.78,0),(7.54,.85),(8.39,-1),(9.47,.2))
    tilt=anim((2.18,26),(3.51,-7),(3.89,2),(4.49,5),(5.41,-1),(6.28,7),(6.58,0),(7.18,3),(7.99,4),(8.15,-4),(8.66,0))
    pose('Head',R(tilt,head,anim((3.5,-5),(4.42,5),(5.56,-4),(6.29,3),(6.6,-2),(7.31,2),(8.24,0))))
    pose('Smile',R(z=anim((3,-12),(4.54,-17),(6.49,-15),(6.87,-9),(7.39,11),(7.87,9),(8.32,5))))
    for s,k in ((-1,'L'),(1,'R')):
        lag=t+.086*s
        crease=anim((3.48,-.051),(4.25,.02*s),(5.44,-.025*s),(6.33,.037),(6.51,-.036),(7.46,.021*s),(7.96,-.041),(8.21,.008))
        pose('Brow'+k,at((0,crease,0))@R(z=-s*crease*170))
        lift=curve(lag,(2,0),(3.52,1),(4.71,.41),(5.72,.27),(6.64,.12),(7.84,0),(8.32,1),(9.64,.14))
        pose('Shoulder'+k,at((0,.076*lift+.032*sin(4*lag),0))@R(-4*s*sin(2*t),-4*s*lift,s*(3+13*lift)))
        pose('Arm'+k,R(12*lift-9-4*sin(t*3+s),s*17*lift,s*(6+51*lift+3*sin(3*lag))))
        pose('Hand'+k,R(-13-14*lift,s*19,s*(-15*lift+8*cos(3*lag))))
        pose('Coat'+k,R(3+5*cos(4*lag),s*7*sin(4*lag),s*(4+12*lift+6*sin(5*lag))))
    for i in range(5):
        a=t*3.66-i*.97
        pose('Tail'+str(i+1),R(5*cos(a),6*sin(a),sin(a)*(4+i*2)))
arm.animation_data.action.name='Mariner | Surface and turn'
for t,name in [(2.1,'Emerge'),(3.82,'Float'),(4.4,'Port'),(5.4,'Starboard'),(6.4,'Snap'),(7.4,'Grin'),(8.1,'Unleash')]:
    scene.timeline_markers.new(name,frame=round(24*t)+1)

tracks={name:[] for name in bones}
prev={}
for i in range(121):
    scene.frame_set(1+2*i)
    for pb in arm.pose.bones:
        tr=Bi@pb.matrix@pb.bone.matrix_local.inverted()@B
        q=tr.to_quaternion()
        if pb.name in prev and q.dot(prev[pb.name])<0:q.negate()
        prev[pb.name]=q
        tracks[pb.name].append([round(x,7)for x in (*tr.translation,q.x,q.y,q.z,q.w)])
assert len(parts)<=60 and len({p['name']for p in parts})==len(parts)
assert len(tracks)==19 and all(len(v)==121 for v in tracks.values())
(OUT/'captain.json').write_text(json.dumps(dict(parts=parts,tracks=tracks,fps=12),separators=(',',':')))

scene.world=bpy.data.worlds.new('Moonless')
scene.world.color=(.004,.016,.035)
def light(name,pos,power,color,size):
    data=bpy.data.lights.new(name,'AREA')
    data.energy=power
    data.color=color
    data.shape='DISK'
    data.size=size
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    obj.location=B@V(pos)
    obj.rotation_euler=(B@V((0,5,0))-obj.location).to_track_quat('-Z','Y').to_euler()
light('Deck light',(2,3.6,3.4),120,(.11,1,.56),3)
light('Moon',(-3,10,5),540,(.53,.76,1),5)
light('Crest',(2,7,-3),740,(.035,1,.52),4)
cam=bpy.data.objects.new('Portrait',bpy.data.cameras.new('Portrait'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.data.lens=48
cam.location=B@V((0,5.48,14.82))
cam.rotation_euler=(B@V((0,4.5,0))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.render.resolution_x=640
scene.render.resolution_y=720
scene.render.resolution_percentage=100
scene.frame_set(179)
scene.render.filepath='//Captain.png'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Captain.blend'))
fbx=OUT/'Captain.fbx'
bpy.ops.export_scene.fbx(filepath=str(fbx),object_types={'ARMATURE','MESH'},axis_forward='-Z',axis_up='Y',
    use_mesh_modifiers=False,bake_space_transform=False,add_leaf_bones=False,bake_anim=True,
    bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False,bake_anim_simplify_factor=0.0)
from io_scene_fbx import parse_fbx
from collections import Counter
root,_=parse_fbx.parse(str(fbx))
objs=next(e for e in root.elems if e.id==b'Objects')
counts=Counter(e.id.decode()for e in objs.elems)
print(counts)
assert counts['Geometry']==len(parts) and counts['AnimationCurve'] and counts['AnimationStack']==1
if '--portrait' in sys.argv:
    bpy.ops.render.render(write_still=True)
