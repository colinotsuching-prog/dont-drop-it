"""The Briar of Night, a torn three-masted lantern ship for Phantom's reveal.
Blender --background --factory-startup --python-exit-code 1 --python tools/phantom_ship.py
Author in Y-up scene coordinates. Transform (x, y, z) to (x, -z, y) at the Blender boundary.
"""
from pathlib import Path
from math import cos, sin, tau, atan2, sqrt, radians, pi
from collections import defaultdict
import json, random, sys
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parents[1] / "art/phantom/ship"
OUT.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
scene.unit_settings.scale_length=.01
rng=random.Random(5824)
palette={
 'Shale':'303B4C','Tar':'171F30','Teak':'50454B','Cedar':'3D383F','Planks':'61524B',
 'Deck':'725E54','Keel':'272633','Copper':'967754','Patina':'46635C','Rope':'675857',
 'Gilt':'C1A06A','Lamp':'52FF9E','Flame':'CAFFE3','Window':'35E792','Iron':'323343',
 'Cloth':'233343','Dye':'19273C','Hem':'3D595E','Bone':'9FAFA0','Lightwell':'133F43',
 'Cypress':'4E706B','Gloom':'121729',
}
emit={'Lamp','Flame','Window'}
buckets=defaultdict(list)
lanterns=[]
def v(p):return Vector(p)
def bl(p):return (p[0],-p[2],p[1])
def xyz(p):return tuple(round(c,5) for c in (p.x,p.z,-p.y))
U=v((0,1,0))
X=v((1,0,0))
Z=v((0,0,1))
def norm(a):return v(a).normalized()
def poly(key,vs,fs):
    b=buckets[key]
    if not b or len(b[-1][1])>3400:b.append(([],[]))
    verts,faces=b[-1]
    n=len(verts)
    verts.extend(vs)
    faces.extend(tuple(i+n for i in f) for f in fs)
def loft(key,sections,ends=True):
    m=len(sections[0]);vs=[q for s in sections for q in s]
    fs=[]
    for i in range(len(sections)-1):
        for j in range(m):
            a=i*m+j;b=i*m+(j+1)%m
            fs.append((a,b,b+m,a+m))
    if ends:
        fs.extend([tuple(reversed(range(m))),tuple(range(len(vs)-m,len(vs)))])
    poly(key,vs,fs)
def ring(center,a,b,r,n,phase):
    return [v(center)+a*(cos(tau*i/n+phase)*r)+b*(sin(tau*i/n+phase)*r) for i in range(n)]
def mast(k,p,q,r,s=None,n=7,caps=True):
    if s is None:s=r
    d=norm(v(q)-v(p));a=norm(d.cross(X if abs(d.x)<.8 else U));b=d.cross(a)
    loft(k,[ring(p,a,b,r,n,pi/n),ring(q,a,b,s,n,pi/n)],caps)
def rope(p,q,r=.055,key='Tar'):mast(key,p,q,r,None,3,False)
def block(k,c,a,b,d):
    c=v(c);a=v(a)/2;b=v(b)/2;d=v(d)/2
    if a.cross(b).dot(d)<0:a=-a
    loft(k,[[c+s*d-a-b,c+s*d+a-b,c+s*d+a+b,c+s*d-a+b] for s in [-1,1]])
def box(k,c,x,y,z):block(k,c,X*x,U*y,Z*z)
def plank(k,p,q,w,h=None,guide=U):
    p=v(p);q=v(q);d=norm(q-p)
    if abs(guide.dot(d))>.95:guide=Z
    a=norm(d.cross(guide));b=d.cross(a)
    block(k,(p+q)/2,a*w,b*(h if h else w),q-p)
def ribbon(k,line,w,h):
    # Twisted lengthwise strip, texture-aligned to each bend.
    loft(k,[[v(p)+U*(sy*h/2)+Z*(sz*w/2) for sy,sz in [(-1,-1),(1,-1),(1,1),(-1,1)]] for p in line])
def link(c,d,n,r=.22):
    d=norm(d);e=norm(d.cross(n));f=d.cross(e)
    circles=[]
    for j in range(7):
        a=tau*j/6
        C=v(c)+d*(r*1.7*cos(a))+e*(r*sin(a))
        circles.append(ring(C,d*cos(a)+e*sin(a),f,r*.31,3,0))
    loft('Iron',circles,False)
def chain(p,q,sag,n,r=.22):
    p=v(p);q=v(q)
    for i in range(n):
        t=i/(n-1)
        c=p+(q-p)*t-U*(4*t*(1-t)*sag)
        direction=norm(q-p-U*(4*(1-2*t)*sag))
        link(c,direction,Z if i%2==0 else Z*.24+U,r)
def lamp(x,y,z,s=1):
    c=v((x,y,z));lanterns.append(list(c))
    def rod(k,y0,y1,r,r2):
        mast(k,c+U*(s*y0),c+U*(s*y1),r*s,r2*s,6)
    rod('Lamp',-.62,.55,.4,.48)
    rod('Copper',-.75,-.57,.32,.49)
    rod('Tar',.53,.68,.64,.63)
    rod('Patina',.68,1.0,.62,.19)
    rod('Gilt',1,1.26,.115,.07)
    for j in range(6):
        t=(j+.5)*tau/6
        d=(X*cos(t)+Z*sin(t))*s
        rope(c+d*.405-U*.6*s,c+d*.5+U*.6*s,.055*s,'Tar')
    rod('Tar',.24,.3,.492,.49)
def count(label):
    print(label,sum(sum(len(f)-2 for _,fs in a for f in fs) for a in buckets.values()),flush=True)

# Hull stations: x, beam radius, sheer, depth. Deck camber flattens at the stage.
stations=[(-26,5.8,3.9,-2),(-24,7.35,3.5,-5.5),(-21,7.94,2.9,-7.2),
 (-17,8.16,1.35,-8.6),(-14,8.32,.48,-9.15),(-10,8.49,0,-9.4),(-6,8.54,0,-9.5),
 (-1,8.56,0,-9.5),(5,8.52,0,-9.35),(10,8.3,.09,-8.9),(14,7.78,.46,-8.3),
 (18,6.89,1.15,-7.2),(21,5.69,2,-5.7),(23.5,4.5,2.66,-4.1),
 (25.78,2.92,3.49,-1.65),(27.65,1.2,4.4,1),(28.2,.28,4.8,3.6)]
def sample(x):
    for (l,w,h,d),(r,W,H,D) in zip(stations,stations[1:]):
        if x<=r:
            t=(x-l)/(r-l)
            return (w+(W-w)*t,h+(H-h)*t,d+(D-d)*t)
    return stations[-1][1:]
def beam(t):
    K=[.968,.984,.997,1,.971,.911,.827,.719,.592,.443,.28,.13,.049]
    t=min(11.999,max(0,t*12));i=int(t)
    return K[i]+(K[i+1]-K[i])*(t-i)
def hull(x,t,side=1,off=0):
    w,h,d=sample(x)
    return v((x,h+(d-h)*t,(w*beam(t)+off)*side))
# Sectional clinkers. Hull sits inside staggered overlapping runs.
for i in range(12):
    lines=[]
    for x,*_ in stations:
        a=hull(x,i/12,1,.014);b=hull(x,(i+1)/12,1,.06)
        lines.append([v((x,b.y,-b.z)),b,a,v((x,a.y,-a.z))][::-1])
    # Y, Z plane with positive X normal.
    loft(['Shale','Cedar','Keel','Teak','Cedar','Teak','Cedar','Shale','Keel','Cedar','Keel','Tar'][i],lines)
ribbon('Tar',[(x,d-.175,0) for x,_,h,d in stations],.72,.46)
for side in [-1,1]:
    for t,w,h,k in [(0,.46,.42,'Planks'),(.068,.24,.145,'Copper'),(.304,.35,.3,'Keel'),
                    (.34,.21,.115,'Patina'),(.659,.36,.34,'Shale'),(.704,.2,.124,'Copper')]:
        ribbon(k,[hull(x,t,side,.1) for x,*_ in stations],w,h)
    # Exposed frames, corbels and gunports
    for x in (-24,-21,-17,-13,-9,-5,-1,3,7,11,15,19,22,24.5):
        for p,q in [(0,.3),(.33,.64),(.675,.88)]:
            if x==11 and p>.5:continue
            plank('Keel',hull(x,p,side,.2),hull(x,q,side,.12),.32,.33)
        j=hull(x,.098,side,.38)
        box('Copper',j,.26,.25,.1)
    for i,x in enumerate([-19,-15,-11,-7,-3,1,5,9,13,17,20.5]):
        if i==8 and side>0:continue
        a=hull(x,.19,side,.175)
        along=norm(hull(x+.2,.19,side)-a+Z*(side*.175))
        lateral=norm(along.cross(U))*side
        block('Tar',a,along*1.8,U*1.23,lateral*.19)
        if i%3==1:
            mast('Iron',a+lateral*.04,a+lateral*1.19,.54,.39,7)
            mast('Copper',a+lateral*1.04,a+lateral*1.21,.439,.44,7)
            mast('Gloom',a+lateral*1.21,a+lateral*1.22,.28,.278,7)
        else:
            block('Window',a+lateral*.14,along*1.42,U*.89,lateral*.09)
            block('Teak',a+lateral*.2,along*.139,U*.968,lateral*.09)
        block('Planks',a+U*.635+lateral*.13,along*1.94,U*.146,lateral*.58)
    # Abraded bright strips scored along the old copper sheathing
    for j in range(102):
        x=rng.uniform(-23,19);t=rng.randrange(1,10)/12+rng.uniform(.015,.055)
        a=hull(x,t,side,.072);b=hull(x+rng.uniform(.36,2.56),t,side,.08)
        c=a+U*rng.uniform(.025,.115)
        poly(rng.choice(['Planks','Tar','Patina']),[a,b,c],[(0,1,2) if side>0 else (0,2,1)])
# Deck boards and edges
for x in range(-25,28):
    w,h,d=sample(x)
    w0,h0,_=sample(x-.498);w1,h1,_=sample(x+.498)
    a=v((.976,h1-h0,0))
    block(rng.choice(['Teak','Cedar','Planks','Deck']), (x,h-.077,0),a,U*.159,Z*(min(w0,w1)*1.927))
for side in (-1,1):
    for a,b in [(-25,-15),(-15,12),(14,28)]:
        knots=[a]+[x for x,*_ in stations if a<x<b]+[b]
        path=[hull(x,0,side)+U*(1.9+.1*cos(x)) for x in knots]
        ribbon('Planks',path,.39,.31)
        ribbon('Copper',[p+U*.16 for p in path],.445,.063)
        ribbon('Teak',[p-U*.87 for p in path],.24,.188)
    for i in range(29):
        x=-24.8+i*1.87
        base=hull(x,0,side)
        heavy=i%4==0
        h=2.29 if heavy else 1.89
        if i in (8,20,25):h=.67
        w=.56 if heavy else .261
        top=base+U*h+X*rng.uniform(-.105,.105)+Z*side*.029
        plank('Teak',base-U*.42,top,w,w)
        if heavy:box('Patina',top,.675,.196,.698)
# Torn rail, jagged bow and six curving brows
for side in (-1,1):
    plank('Teak',hull(11,0,side)+U*1.86,hull(12.45,0,side)+U*.79,.2,.22)
    for j in range(3):
        path=[hull(20.4,.22+j*.145,side,.1),hull(24.6,.19+j*.143,side,.18),
              v((28.5,3.4-j*.9,side*1.55)),v((30.41,5.4-j*.625,side*.41))]
        ribbon('Patina' if j==1 else 'Teak',path,.275,.31)
    # Raking bow lanterns
    p=hull(23.4,0,side)+U*2.26
    lamp(p.x,p.y+1,p.z,1.22)
    # Lanterns illuminate the shoulder-level fog behind the captain
    p=v((4.9*side,0,-4.8))
    mast('Teak',p,p+U*2.82,.28,.236,8)
    for y in [.25,1.89,2.49]:mast('Copper',p+U*y,p+U*(y+.16),.305,.305,7)
    lamp(p.x,3.6,p.z,1.14)
mast('Teak',(21.4,1.78,0),(34.2,10.7,0),.58,.183,8)
mast('Copper',(29.74,7.6,0),(30.09,7.85,0),.451,.428,8)
mast('Patina',(34.2,10.7,0),(35,11.22,0),.285,.035,8)
count("Hull")

# Stern castle on turned timbers, glowing captain's gallery and brass ribs
box('Keel',(-20.2,3.77,0),11.68,4.63,13.45)
box('Shale',(-20.4,7.08,0),10.98,2.31,12.66)
for y,x,z,w in [(3.51,-20.89,7.66,13.17),(5.75,-20.79,7.41,12.71),(8.34,-20.63,7.17,12.22)]:
    box('Planks',(x,y,0),w,.35,z*2)
    box('Copper',(x,y-.18,0),w+.18,.083,z*2+.18)
for side in (-1,1):
    for x in [-25.8,-23.3,-20.78,-18.25,-15.86]:
        plank('Cedar',(x,3.51,side*6.83),(x+.36,8.46,side*6.61),.33,.42)
        plank('Keel',(x,2.5,side*6.86),(x,3.55,side*7.21),.52,.52)
        box('Teak',(x+.36,8.91,side*6.61),.29,1.42,.29)
    plank('Planks',(-26,9.43,side*6.61),(-15.14,9.43,side*6.61),.28,.22)
    for i,x in enumerate([-24.35,-21.83,-19.31,-16.86]):
        for y,z in [(4.72,6.75),(6.99,6.41)]:
            z*=side
            box('Lightwell',(x,y,z),1.89,1.82,.24)
            box('Window',(x,y,z+.136*side),1.62,1.42,.153)
            box('Keel',(x,y,z+.278*side),.104,1.51,.15)
            box('Teak',(x,y+.21,z+.239*side),1.831,.102,.136)
    for x in [-25.4,-15.8]:lamp(x,10.34,side*6.65,1.22)
    chain((-13.1,-.65,side*9.1),(-6.91,-.31,side*9.1),2,14,.257)
    chain((11,1.83,side*8.41),(14.15,1.32,side*7.98),1.43,9,.248)
for z in range(-5,6,2):
    box('Window',(-26.17,4.75,z),1,1.48,1.45)
    box('Cedar',(-26.73,4.65,z),.18,.154,1.69)
    box('Window',(-25.98,7,z),.334,1.62,1.47)
    box('Teak',(-26.19,7,z),.16,1.75,.134)
    if abs(z)>2:
        box('Lightwell',(-14.35,4.135,z),.441,2.35,1.66)
        box('Lamp',(-14.117,4.135,z),.167,2.04,1.29)
        box('Cedar',(-14.01,4.6,z),.15,.127,1.34)
box('Teak',(-14.34,2.76,0),.32,4.43,3.28)
for y in [1.33,4.33]:
    box('Patina',(-14.15,y,0),.157,.29,3.44)
count("Cabin")
# Square sails. Shape the cloth as a weather-filled membrane, then perforate
# with branched slashes and let the remaining lower edge collapse into tatters.
def sail(start,end,length,cols,tears,wind,back=False):
    a=v(start);b=v(end)
    d=norm(b-a);out=norm(d.cross(U))
    if out.z<0:out=-out
    rows=[0,.13,.36,.62,.8,.9,1.]
    drop=[rng.uniform(.29,.71) if i%3==1 else rng.uniform(.73,1.08) for i in range(cols+1)]
    def at(i,j):
        t=i/cols;u=rows[j]
        blade=drop[i]
        fold=(sin(t*42)+.52*sin(t*22+1.25))*sin(pi*u)*.145
        bow=wind*(.23+.77*sin(t*pi))*(sin(u*pi)*.66+u*.72)+fold
        tear=(blade-1)*max(0,(u-.67)/.33)
        return a.lerp(b,t)+out*bow-U*(length*(u+tear)*(1-.11*sin(t*pi)))+d*(sin(u*5)*.2+.56*(.5-t)*u)
    coords=[[at(i,j) for j in range(len(rows))] for i in range(cols+1)]
    holes=set()
    for _ in range(tears):
        col=rng.randint(1,cols-2)
        j=rng.choice([1,2,2,3])
        holes.add((col,j))
        if rng.random()>.5:holes.add((col,j+1))
        if rng.random()>.62:holes.add((col+1,j+1))
    for i in range(cols):
        k=rng.choice(['Cloth','Cloth','Cloth','Dye','Hem'])
        for j in range(len(rows)-1):
            if (i,j) in holes:continue
            m=[coords[i][j],coords[i+1][j],coords[i+1][j+1],coords[i][j+1]]
            strip=[(0,1,2),(0,2,3)]
            if j==5 and i%3!=0 or (i+1,j) in holes and rng.random()>.23:
                strip=[strip[i%2]]
            # Both faces visible from front and deck
            poly('Dye' if j==0 and k!='Hem' else k,m,strip)
            poly(k,[q+out*.029 for q in m],[tuple(reversed(x)) for x in strip])
        if i%6==0:
            rope(coords[i][0]+U*.225,coords[i][1]+out*.07,.045,'Rope')
def pennant(x,y,z,l):
    points=[]
    for i in range(12):
        t=i/11;point=v((x-l*t,y+.41*sin(t*7)*t,z+.47*sin(t*11)*t))
        points.append(point);points.append(point-U*(.25+1.21*(1-t)+.4*sin(t*9)))
    fs=[(2*i,2*i+2,2*i+3,2*i+1) for i in range(11) if i!=9]
    poly('Patina',points,fs)
    poly('Patina',[q-Z*.04 for q in points],[tuple(reversed(f)) for f in fs])
for i,(x,h,w) in enumerate([(-21.76,21.4,5.47),(-9,29,8.52),(9,25.6,7.9)]):
    z=-1.5;origin=v((x,0,z))
    def pt(y):return origin+v((-y*.054,y,0))
    mast('Planks',pt(0),pt(h),.54,.181,9)
    for level in [.32,.79,2.36,h*.37,h*.64,h-1.6]:
        r=.728-.39*level/h
        mast('Keel' if level==.32 or level==2.36 else 'Copper',pt(level),pt(level+.242),r,r,9)
    bottom=h*.62
    mast('Teak',pt(bottom-.95),pt(bottom),.55,1.68,10)
    mast('Copper',pt(bottom),pt(bottom+.176),1.77,1.77,10)
    for j in range(8):
        d=X*cos(j*tau/8)+Z*sin(j*tau/8)
        rope(pt(bottom)+d*1.45,pt(bottom+.8)+d*1.45,.09,'Planks')
        e=X*cos((j+1)*tau/8)+Z*sin((j+1)*tau/8)
        rope(pt(bottom+.8)+d*1.45,pt(bottom+.8)+e*1.45,.075,'Planks')
    for side in [-1,1]:
        foot=v((x,8.55 if i==0 else 1.35,side*(6.55 if i==0 else 8.2)))
        high=pt(bottom-.232)
        for ix in [-1,0,1]:
            rope(foot+X*ix*2.07,high+X*.29*ix,.091,'Tar')
        for j in range(1,13 if i!=0 else 5):
            t=j/(13 if i!=0 else 5)
            base=foot.lerp(high,t)
            r=2.07*(1-t)+t*.29
            rope(base-X*r,base+X*r,.042,'Rope')
        rope(foot+X*3.45,pt(h-1.47),.058)
    # Yard orientation presents broad, off-axis canvas to the opening camera.
    axis=norm(v((.6,.036,-.81)))
    for y,f,L in [(h-3.39,.74,h*.215),(bottom-.98,1,h*.339 if i else 3.31)]:
        if i==0 and f==1:continue
        a=pt(y)-axis*(w*f)
        b=pt(y)+axis*(w*f)
        mast('Planks',a-axis*.8,b+axis*.62,.197,.163,7)
        for s in (a,b):rope(s,pt(min(h-.45,y+4.51)),.061,'Tar')
        sail(a,b,L,17 if i else 13,4 if i else 2,1.8 if i else 1)
    pennant(*pt(h),9.4 if i==1 else 6.8)
    mast('Gilt',pt(h),pt(h+.49),.23,.08,6)
# Tattered rear staysail frames the low-angle deck shot
sail((-7.84,15.93,-6.25),(6.85,16.31,-6.47),6.8,20,4,1.38,True)
mast('Planks',(-8.68,15.975,-6.25),(7.89,16.39,-6.49),.129,.129,6)
for x,y in [(-8.68,15.975),(7.89,16.39)]:
    rope((x,y,-6.46),(x-1.5,24,-1.5))
    rope((x,y,-6.46),(x,1.25,-7.25))
for a,b in [((-29,7.63,0),(-22.8,21,-1.5)),((-22.8,21,-1.5),(-10.47,28,-1.5)),
            ((-10.47,28,-1.5),(7.61,25,-1.5)),((7.61,25,-1.5),(34,10.59,0)),
            ((8.28,16.71,-1.5),(29.76,7.63,0)),((6.67,18.65,-2.71),(-11,21,-2.78))]:
    rope(a,b,.077)
mast("Teak",(-29,7.63,0),(-22,9,0),.22,.26,7)
# Suspended chains and a burnt-out anchor
for s in (-1,1):
    p=v((-25.44,2.61,s*7.43))
    chain(p,p+v((-1.19,-7.37,.26*s)),.17,14,.222)
    c=p+v((-1.19,-7.37,.26*s))
    mast('Patina',c,c-U*2.5,.14,.225,7)
    plank('Copper',c-U*.43-X*.87,c-U*.43+X*.87,.26,.25)
    for sign in (-1,1):
        a=c-U*2.42+X*1.23*sign
        plank('Patina',c-U*2.5,a+U*.58,.26,.26)
        mast('Iron',a+U*.58,a+U*1.45-X*.17*sign,.36,.02,4)
count("Canvas")

def rgb(s):return [((int(s[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]
records=[]
for key,groups in buckets.items():
    mat=bpy.data.materials.new(key)
    mat.use_nodes=True
    tree=mat.node_tree
    node=tree.nodes.get("Principled BSDF")
    color=rgb(palette[key])
    node.inputs['Base Color'].default_value=color+[1.]
    mat.diffuse_color=color+[1.]
    node.inputs['Roughness'].default_value=.71
    if key in emit:
        node.inputs['Emission Color'].default_value=color+[1.]
        node.inputs['Emission Strength'].default_value=4.3
    elif key in ('Gilt','Patina','Copper','Iron'):
        node.inputs['Metallic'].default_value=.64
        node.inputs['Roughness'].default_value=.47
    else:
        noise=tree.nodes.new("ShaderNodeTexNoise")
        noise.location=(-560,110);noise.inputs['Scale'].default_value=162
        noise.inputs['Detail'].default_value=4.
        bump=tree.nodes.new('ShaderNodeBump')
        bump.location=(-295,110);bump.inputs['Strength'].default_value=.21
        bump.inputs['Distance'].default_value=.08
        tree.links.new(noise.outputs['Fac'],bump.inputs['Height'])
        tree.links.new(bump.outputs['Normal'],node.inputs['Normal'])
    for i,(verts,faces) in enumerate(groups):
        name='Briar'+key+(str(i) if i else '')
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata([bl(p) for p in verts],[],faces)
        assert not mesh.validate(),name
        mesh.update()
        obj=bpy.data.objects.new(name,mesh);scene.collection.objects.link(obj)
        obj.data.materials.append(mat)
        obj.select_set(True)
        mesh.calc_loop_triangles()
        triangles=[list(f.vertices) for f in mesh.loop_triangles if f.area>.0000001]
        records.append(dict(name=name,color='#'+palette[key],neon=key in emit,alpha=1,
                            v=[xyz(p.co) for p in mesh.vertices],f=triangles))
print("Parts:",[(p['name'],len(p['f'])) for p in records],flush=True)
(OUT/'ship.json').write_text(json.dumps({'parts':records,'lanterns':lanterns},separators=(',',':')))
bpy.ops.export_scene.fbx(filepath=str(OUT/'BriarOfNight.fbx'), object_types={'MESH'},
    axis_forward='-Z',axis_up='Y',use_mesh_modifiers=False,bake_space_transform=True,
    mesh_smooth_type='OFF',use_triangles=True,bake_anim=False,add_leaf_bones=False)
scene.world=bpy.data.worlds.new("Abyss")
scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.019,.049,.101,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value=.65
def light(name,typ,pos,color,energy,size):
    data=bpy.data.lights.new(name,typ)
    data.energy=energy;data.color=color
    if typ=='AREA':data.shape='DISK';data.size=size
    if typ=='POINT':data.shadow_soft_size=size
    ob=bpy.data.objects.new(name,data)
    ob.location=bl(pos)
    ob.rotation_euler=(-v(ob.location)).to_track_quat('-Z','Y').to_euler()
    scene.collection.objects.link(ob)
for i,p in enumerate(lanterns):light('Lantern '+str(i),'POINT',v(p)+Z*1.03+U*.55,(.14,1.,.35),83,.85)
light('Moon rim','AREA',(-24,40,-18),(.53,.74,1.),68200,25)
light('Pale moon','AREA',(20,28,46),(.44,.81,1.),56400,45)
light('Keel mist','AREA',(2,-14,5),(.09,1.,.59),8930,25)
camera=bpy.data.cameras.new("Starboard")
camera.lens=38
cam=bpy.data.objects.new(camera.name,camera)
scene.collection.objects.link(cam)
scene.camera=cam
def pose(pos,aim):
    cam.location=bl(pos)
    cam.rotation_euler=(v(bl(aim))-cam.location).to_track_quat('-Z','Y').to_euler()
pose((38,-4,68),(0,7,0))
bpy.context.preferences.filepaths.save_version=0
scene.render.engine='CYCLES'
scene.cycles.samples=6;scene.cycles.use_denoising=True
scene.render.resolution_x=1152;scene.render.resolution_y=648;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX'
scene.render.filepath=str(OUT/'Starboard.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'BriarOfNight.blend'))
if '--no-render' not in sys.argv:
    bpy.ops.render.render(write_still=True)
    pose((0,2,7),(0,5.9,0));camera.lens=26
    scene.render.filepath=str(OUT/'Quarterdeck.png')
    bpy.ops.render.render(write_still=True)
