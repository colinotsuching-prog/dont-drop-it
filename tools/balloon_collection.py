"""Author the Court Collection in Blender and bake its indexed meshes for the client.
Roblox space uses +Y up and a camera looking down -Z. One unit is one stud.
Run Blender in background mode with --factory-startup --python tools/balloon_collection.py
"""
import bpy, json, struct, base64, random, sys
from math import sin,cos,pi,sqrt,radians,atan2,asin
from mathutils import Vector
from pathlib import Path

root=Path(__file__).resolve().parents[1]
out=root/'art'/'court-balloons'
scripts=root/'src'/'shared'/'CourtBalloons'
for d in [out,out/'fbx',scripts]:d.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='NONE'
scene.render.use_simplify=True
scene.render.engine='CYCLES'
scene.cycles.samples=10
scene.cycles.max_bounces=3
scene.cycles.use_denoising=True
scene.view_settings.view_transform='AgX'
V=Vector
T=2*pi
white='FFF9E8'
ink='222338'
gold='F8B644'
colors={}
def rgb(col):
    a=bytes.fromhex(col)
    return tuple(((x/255+.055)/1.055)**2.4 if x>10 else x/3294.6 for x in a)
def material(col,finish):
    key=(col,finish)
    if key not in colors:
        m=bpy.data.materials.new(finish+' '+col);m.use_nodes=True
        m.diffuse_color=(*rgb(col),1)
        b=m.node_tree.nodes['Principled BSDF']
        b.inputs['Base Color'].default_value=m.diffuse_color
        b.inputs['Metallic'].default_value=.52 if finish=='Metal' else .12
        b.inputs['Roughness'].default_value={'Metal':.19,'Ice':.18,'Fabric':.58}.get(finish,.28)
        b.inputs['Coat Weight'].default_value=.18
        if finish=='Light':
            b.inputs['Emission Color'].default_value=m.diffuse_color
            b.inputs['Emission Strength'].default_value=.65
        colors[key]=m
    return colors[key]

class Mesh:
    def __init__(self,name,finish='Vinyl',motion=''):
        self.name=name;self.finish=finish;self.motion=motion;self.v=[];self.f=[];self.col=[];self.smooth=[]
    def vert(self,p):
        self.v.append(V(p));return len(self.v)-1
    def face(self,a,b,c,col,smooth=True):
        self.f.append((a,b,c));self.col.append(col);self.smooth.append(smooth)
    def layers(self,layers,col,smooth=True):
        for j,(aa,bb) in enumerate(zip(layers,layers[1:])):
            for i in range(max(len(aa),len(bb))):
                a,b=aa[i%len(aa)],aa[(i+1)%len(aa)]
                c,d=bb[(i+1)%len(bb)],bb[i%len(bb)]
                tint=col(i,j) if callable(col) else col
                if a!=b:self.face(a,b,c,tint,smooth)
                if d!=c:self.face(a,c,d,tint,smooth)
    def oval(self,p,size,col,n=9,m=6,flat=False,axis=None):
        basis=V((0,1,0)).rotation_difference(V(axis).normalized()) if axis else None
        rings=[]
        for j in range(m+1):
            l=j*pi/m-pi/2;row=[]
            for i in range(1 if j in (0,m) else n):
                a=T*i/n;u=V((sin(a)*cos(l)*size[0],sin(l)*size[1],cos(a)*cos(l)*size[2]))
                row.append(self.vert(V(p)+(basis@u if basis else u)))
            rings.append(row)
        self.layers(rings,col,not flat)
    def pipe(self,pts,r,col,n=5,closed=False,flat=False):
        ps=[V(p) for p in pts];rows=[];cross=None
        for i,p in enumerate(ps):
            d=(ps[(i+1)%len(ps)] if closed or i<len(ps)-1 else p)-(ps[i-1] if i or closed else p)
            d.normalize()
            if cross is None:cross=d.orthogonal()
            cross=(cross-d*cross.dot(d)).normalized()
            side=cross.cross(d)
            radius=r[i] if type(r) is list else r
            rows.append([self.vert(p+(cross*cos(k*T/n)+side*sin(k*T/n))*radius) for k in range(n)])
        if closed:rows.append(rows[0])
        else:rows=[[self.vert(ps[0])]]+rows+[[self.vert(ps[-1])]]
        self.layers(rows,col,not flat)
    def medallion(self,p,axis,col,rx,ry,ratio=.47,points=5,tip=.07,phase=0):
        axis=V(axis).normalized();p=V(p)
        right=V((0,1,0)).cross(axis).normalized();up=axis.cross(right)
        rows=[[self.vert(p-axis*.047)]]
        for z,scale in [(0,1),(.025,.89)]:
            row=[]
            for i in range(2*points):
                angle=pi*i/points+phase;d=scale*(1 if i%2==0 else ratio)
                row.append(self.vert(p+axis*z+(right*sin(angle)*rx+up*cos(angle)*ry)*d))
            rows.append(row)
        rows.append([self.vert(p+axis*tip)])
        self.layers(rows,col,False)
    def shell(self,style,base):
        facets=style in ('Crystal','Frozen')
        n=12 if facets else 32;m=10 if facets else 18
        rings=[]
        for j in range(m+1):
            l=pi*(j/m-.5);row=[]
            for i in range(1 if j in (0,m) else n):
                a=T*(i+(.5 if facets and j%2 else 0))/n
                y=l
                if style=='Lava':y+=sin(a*4+l*17)*.052*cos(l);a+=.091*sin(j*2+i*3)
                if style=='RealityGlitch':a+=.02*sin(j*19)
                row.append(self.vert(surface(a,y,0)))
            rings.append(row)
        def tint(i,j):
            if style=='Bubblegum':return ['88C5D7','ABCDE8','FFC9B6','FFE1AC','E9C0F3','F992B8'][(i//2+j*2//3)%16//3]
            if style=='Racing' and 6<=j<12:return [ink,white][(i//2+j//2)%2]
            if style=='Watermelon':return ['176A4B','70BC5E','8DCF70','70BC5E'][(i+int(sin(j*.8)))%4] if j<13 else ('F6F5B9' if j==13 else 'FD6171')
            if style=='Chrome':return ['8397AE','586981','B6C9D7','778FA6','BAC9DE','D2E3ED','F6FEFF','E2EDF0','87A3BA'][(j//2)]
            if style=='Crystal':return ['6270D1','9171ED','CFADFF','9088E9','66D1E7'][(i*3+j*j)%5]
            if style=='Galaxy':return ['40316D','34235E','593499','6D43C8','A058D8','744CC4','51318F'][(j+round(2*sin(i*T/n+.3)))%21//3]
            if style=='Frozen':return ['DAFCFF','55BBD9','267DBC','95F5FA'][(i+2*j+1)%4]
            if style=='Dragon' and 3<j<14:return ['2D8E78','20635E','309579'][(i//2+j)%3]
            if style=='RealityGlitch':return {3:'CD58C3',8:'41DDED',12:'7659DE',13:'D75AE7'}.get(j,base)
            if style=='LivingStorm':return ['423C78','6151A1','53489B','8476BA','383865','313565'][(j+round(sin(i*T/n*3)))%18//3]
            return base
        self.layers(rings,tint,not facets)

def surface(a,l,offset=.04):
    r=1.46*cos(l)*(1+.135*sin(l))
    p=V((sin(a)*r,1.88*sin(l),cos(a)*r))
    return p+p.normalized()*offset

def ring(mesh,a,b,tilt,thickness,color):
    def circle(t):
        return (a*sin(t),b+tilt[0]*sin(t)+tilt[1]*cos(t),a*cos(t))
    mesh.pipe([circle(T*k/40) for k in range(40)],thickness,color,6,True)
def stripe(mesh,a,l,end,w,col):
    mesh.pipe([surface(a+end*i/5,l) for i in range(6)],w,col)
def glint(m):
    for j in [0,pi]:
        m.oval(surface(j-.57,.74,.004),(.157,.32,.085),white,10,7,axis=(.15,.9,-.83 if j==0 else .83))
        m.oval(surface(j-.56,.46),(.073,)*3,white,7,4)
def star(m,a,l,r,c,points=5):
    v=surface(a,l,.038);m.medallion(v,v,c,r,r*1.12,points=points)
def inlay(m,points,c,w):
    m.pipe([surface(a,l,.026) for a,l in points],w,c,n=5)
def petal(m,a,l,sz,col):
    p=surface(a,l)
    m.oval(p,(sz,sz*.22,sz),col,9,4,axis=p)
def stud(m,a,l,sz,col):
    m.oval(surface(a,l), (sz,)*3,col,n=6,m=4,flat=True)

entries=[
 ('Classic','EE4156'),('Bubblegum','F992B8'),('PolkaDot','ED7899'),
 ('Basketball','E57232'),('Smiley','FFCA3B'),('Watermelon','78C76C'),
 ('Chrome','9BB4D5'),('Cloud','69B9EE'),('Crystal','9088E9'),('Racing','CE3048'),
 ('Galaxy','623AA9'),('Lava','3A2939'),('Frozen','82E9FA'),('Cyber','2F3351'),
 ('BlackHole','251640'),('Celestial','263981'),('Golden','FBB239'),('Dragon','2D8379'),
 ('RealityGlitch','30255D'),('Eclipse','201D39'),('LivingStorm','463B78')]
def build(k,base):
    b=Mesh("BalloonBody",{'Golden':'Metal','Chrome':'Metal','Basketball':'Fabric','Crystal':'Ice','Frozen':'Ice'}.get(k,'Vinyl'))
    b.shell(k,base)
    faceted=k in ('Frozen','Crystal')
    if not faceted and k not in ('BlackHole','Eclipse','Basketball','Dragon','Chrome','Cyber'):glint(b)
    # A rolled collar and a flared knot turn the shell into a tied balloon.
    b.pipe([(0,-1.85,0),(0,-1.96,0),(0,-2.07,0),(0,-2.24,0)],[.105,.15,.115,.265],base,n=12)
    b.oval((0,-1.98,0),(.2,.106,.2),base)
    detail=Mesh("Signature",'Light','')
    if k=='Classic':
        b.oval((.07,-2.07,.11),(.08,.095,.09),'FBA8A2')
    if k=='PolkaDot':
        for j,l in enumerate([-.8,-.37,.06,.49,.92]):
            for i in range(9):petal(b,T*(i+j*.5)/9,l,.161,[white,'FFE182','B0F6F2'][(i+j)%3])
    if k=='Basketball':
        for a in [0,pi/2,pi,pi*1.5]:
            inlay(b,[(a,-1.53+i*3.06/23) for i in range(24)],ink,.038)
        b.pipe([surface(T*i/48,.035,.027) for i in range(48)],.036,ink,6,True)
        for sign in [-1,1]:
            b.pipe([surface(sign*(pi/2+.87*cos(T*i/44)),.93*sin(T*i/44),.026) for i in range(44)],.044,ink,6,True)
    if k=='Smiley':
        for a in (0,pi):
            for sign in [-1,1]:
                b.oval(surface(a+sign*.34,.21),(.108,.2,.091),ink)
                petal(b,a+sign*.53,-.031,.131,'FA864A')
            inlay(b,[(a+i*.068,-.328+i*i*.0052) for i in range(-6,7)],ink,.059)
    if k=='Watermelon':
        for i in range(11):
            petal(b,i*T/11,(.994 if i%2 else 1.13),.075,ink)
    if k=='Chrome':
        for a in [0,pi]:
            for dx in [0,.21]:
                inlay(b,[(a-.67+dx+.1*sin(i*.3),i*.048+.11) for i in range(15)],white,.052 if dx==0 else .023)
    if k=='Cloud':
        for i in range(5):
            a=i*T/5;l=.29*cos(i*2.7)-.05
            for j in range(-2,3):
                sz=[.17,.25,.34,.235,.18][j+2]
                b.oval(surface(a+j*.164,l+.09*(j==0)),(sz,sz*.79,sz),white,9,6)
        for i in range(7):petal(b,.4+T*i/7,-.84,.079,'D4F7FF')
    if k=='Crystal':
        for i in range(6):
            a=i*T/6;l=.27*sin(2*i)
            star(b,a,l,.22,white,4)
    if k=='Racing':
        for h in [-.57,.57]:
            b.pipe([surface(i*T/40,h,.027) for i in range(40)],.038,white,6,True)
        for i in [0,pi]:
            star(b,i,-.8,.21,gold)
    if k=='Galaxy':
        for i in range(20):
            a=i*T/20;star(b,a,.74*sin(i*2)-.01,.085+.052*(i%3),['F3C3FB','FFF7B4','C2F3FF'][i%3],4)
        detail.motion='Orbit'
        for a in [0,pi]:
            detail.oval((1.69*sin(a),.1,1.69*cos(a)),(.123,)*3,'FFE797')
        ring(detail,1.68,0,(.38,.14),.024,'FFC3DE')
    if k=='Lava':
        detail.motion='Pulse'
        for i in range(8):
            a=i*T/8
            path=[(a+.178*sin(2.21*j+i),j*.27-1.05) for j in range(9)]
            inlay(b,path,'D53727',.096)
            inlay(detail,path,'FFA332',.067)
            inlay(detail,[path[4],(a+.27,.23),(a+.4,.15),(a+.59,.32)],'FF7733',.036)
    if k=='Frozen':
        detail.motion='Gleam'
        for i in range(6):
            a=i*T/6
            p=surface(a,-.74)
            b.pipe([p,p+V((0,-.65-.28*(i%2),0))],[.22,.014],'94EEFB',n=5,flat=True)
            star(detail,a,.47*sin(i*4)+.05,.23,'E2FFFF',6)
    if k=='Cyber':
        detail.motion='Pulse'
        for i in range(4):
            a=i*pi/2
            for j in [-1,1]:
                path=[(a-.65,j*.3),(a-.35,j*.3),(a-.15,j*.45),(a+.3,j*.45),(a+.54,j*.62)]
                inlay(detail,path,'57FEF6',.038)
                stud(detail,*path[-1],.094,'F879BC')
            star(b,a,0,.3,'ACBED2',4);star(detail,a,.001,.14,'64F3DE',4)
        for a in [0,pi]:
            b.oval(surface(a,0),(.73,.24,.065),ink)
            inlay(detail,[(a+j*.1,.05)for j in range(-4,5)],'7DDFFA',.056)
    if k=='BlackHole':
        detail.motion='Vortex'
        for r,t,c in [(1.66,.091,'B260FD'),(1.86,.042,'EF8CE7'),(2,.019,'BDA4FC')]:
            ring(detail,r,0,(.49,-.19),t,c)
        for a in [0,pi]:
            b.pipe([surface(a+.56*cos(i*T/38),.51*sin(i*T/38)) for i in range(38)],.036,'813EF9',6,True)
    if k=='Celestial':
        detail.motion='Halo'
        ring(detail,1.02,1.75,(.18,.06),.057,gold)
        for a in [0,pi]:
            arc=[surface(a-.16+.37*cos(i*.236+1.05),.06+.37*sin(i*.236+1.05),.11) for i in range(19)]
            b.pipe(arc,[.022+.142*sin(i*pi/18) for i in range(19)],'FFE59A',8)
            star(detail,a+.045,.075,.174,white)
        for j in range(12):
            a=j*T/12;star(b,a,.48+.47*sin(j*.77),.095,'FFF4C9',4)
    if k=='Golden':
        for a in [0,pi]:
            star(b,a,0,.38,'FFF1A8')
        for h in [1.29,1.44]:ring(b,1.13,h,(0,0),.062,'FFE178')
        detail.motion='Gleam'
        for j in range(8):
            a=T*j/8
            p=V((sin(a),0,cos(a)))
            b.medallion(p*1.13+V((0,1.65,0)),p,'F5A826',.438,.505,.69,4,.135)
            detail.oval(p*1.13+V((0,2.161,0)),(.103,)*3,'FFE590')
            b.oval(p*1.254+V((0,1.65,0)),(.119,)*3,'BC3044',8,5,True)
    if k=='Dragon':
        detail.motion='Pulse'
        for a in [0,pi]:
            for s in [-1,1]:
                b.pipe([surface(a+.67*s,.78),surface(a+.84*s,1.025)+V((s*.27,.12,0)),surface(a+1*s,1.22)+V((s*.76,.38,0))],[.225,.16,.02],'FFE89D',7,flat=True)
                pt=surface(a+s*.33,.15)
                b.oval(pt,(.257,.18,.19),'F9CD65',10,6)
                b.oval(surface(a+s*.33,.15,.21),(.05,.135,.046),ink)
                inlay(b,[(a+s*.08,.19),(a+s*.46,.36),(a+s*.66,.31)],'185146',.11)
                stud(b,a+s*.136,-.15,.075,ink)
            for i in range(3):
                inlay(detail,[(a-.14,-.33-i*.18),(a,-.415-i*.18),(a+.14,-.33-i*.18)],'FCE77A',.029)
    if k=='RealityGlitch':
        detail.motion='Shift'
        for i in range(23):
            a=i*T/23;l=.82*sin(i*2.3)
            stripe(detail,a,l,.1+.14*(i%3),.056,['61FFEE','FF55AC','D3FBFE'][i%3])
    if k=='Eclipse':
        detail.motion='Halo'
        for a in [0,pi]:
            pts=[surface(a+.99*cos(t*T/52),.86*sin(t*T/52),.084) for t in range(52)]
            detail.pipe(pts,[.088-.059*cos(t*T/52) for t in range(52)],'FFAB36',7,True)
            star(detail,a-.915,.28,.222,white,4)
        for j in range(10):
            a=j*T/10
            b.pipe([surface(a,.1),surface(a,.1)+V((sin(a)*.23,.12,cos(a)*.23))],[.09,.01],'FF673F',5)
    if k=='LivingStorm':
        detail.motion='Flash'
        for i in range(7):
            a=i*T/7
            inlay(detail,[(a+.23,.36),(a-.13,-.022),(a+.04,-.035),(a-.26,-.45)],'A5E8FE',.057)
        for i in range(12):
            a=i*T/12
            b.oval(surface(a,.6),(.352,.25+.14*(i%2),.34),['7562A5','C9BCD9','6E6697'][i%3],9,6)
        ring(detail,1.48,-.7,(.15,.1),.039,'83CFFF')
    return [b]+([detail] if detail.f else [])

import bmesh
def bake(m,group,center):
    mesh=bpy.data.meshes.new(group.name+' '+m.name)
    mesh.from_pydata([(x,-z,y) for x,y,z in m.v],[],m.f)
    palette=list(dict.fromkeys(m.col))
    for c in palette:mesh.materials.append(material(c,m.finish))
    for face,c,s in zip(mesh.polygons,m.col,m.smooth):
        face.material_index=palette.index(c)
        face.use_smooth=s
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges),group.name
    bm.to_mesh(mesh);bm.free();mesh.update()
    uv=mesh.uv_layers.new(name='Longitude')
    for loop in mesh.loops:
        x,y,z=mesh.vertices[loop.vertex_index].co
        uv.data[loop.index].uv=(.5+atan2(x,-y)/T,.5+z/5)
    obj=bpy.data.objects.new(mesh.name,mesh);group.objects.link(obj)
    obj.location=center
    assert min(p.area for p in mesh.polygons)>1e-10
    assert len(mesh.vertices)<6000 and len(mesh.polygons)<6000
    vertices=bytearray();faces=bytearray()
    for vert in mesh.vertices:
        x,y,z=vert.co
        a,b,c=vert.normal
        vertices.extend(struct.pack('<hhhbbb',round(8192*x),round(8192*z),round(-8192*y),round(a*127),round(c*127),round(-b*127)))
    for face in mesh.polygons:
        faces.extend(struct.pack('<HHHB',*face.vertices,face.material_index+(0 if face.use_smooth else 128)))
    data=base64.b64encode(vertices+faces).decode()
    lua=' {Name="%s",Finish="%s",Motion="%s",Count=%d,Palette={%s},Data="%s"},\n'%(m.name,m.finish,m.motion,len(mesh.vertices),','.join('"'+c+'"' for c in palette),data)
    return obj,lua
def place(obj,loc,aim):
    obj.location=loc;obj.rotation_euler=(V(aim)-V(loc)).to_track_quat('-Z','Y').to_euler()

manifest={}
for i,(name,base) in enumerate(entries):
    group=bpy.data.collections.new(name);scene.collection.children.link(group)
    meshes=build(name,base)
    position=((i%7-3)*4.52,0,5.43*(1-i//7))
    parts=[bake(m,group,position) for m in meshes]
    script='-- Blender source art/court-balloons/CourtCollection.blend\nreturn {\n'+''.join(row[1] for row in parts)+'}\n'
    (scripts/(name+'.lua')).write_text(script)
    # Make one editable asset per style with its own pivot at the center.
    bpy.ops.object.select_all(action='DESELECT')
    for obj,_ in parts:obj.select_set(True);obj.location=(0,0,0)
    bpy.ops.export_scene.fbx(filepath=str(out/'fbx'/(name+'.fbx')),use_selection=True,apply_unit_scale=False,bake_anim=False,axis_forward='-Z',axis_up='Y',use_triangles=True,mesh_smooth_type='FACE',use_mesh_modifiers=False,add_leaf_bones=False)
    for obj,_ in parts:obj.location=position
    manifest[name]={'vertices':sum(len(m.v) for m in meshes),'triangles':sum(len(m.f) for m in meshes),'parts':len(parts),'motion':meshes[-1].motion,'fbx':'fbx/'+name+'.fbx','bodyDimensions':[round(v,3)for v in parts[0][0].dimensions]}
    print('Baked',name,manifest[name])
(out/'manifest.json').write_text(json.dumps(manifest,indent=2))
scene.world=bpy.data.worlds.new('Softbox')
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.61,.67,.80,1);bg.inputs['Strength'].default_value=.84
for loc,power,span,color in [((-8,-14,15),4100,11,(1,.88,.8)),((9,-6,6),1150,9,(.81,.87,1)),((0,5,9),3500,8,(1,.81,.63))]:
    data=bpy.data.lights.new('Softbox','AREA');data.energy=power;data.shape='DISK';data.size=span;data.color=color
    obj=bpy.data.objects.new('Studio lighting',data);scene.collection.objects.link(obj);place(obj,loc,(0,0,0))
bpy.ops.mesh.primitive_plane_add(size=80,location=(0,3,0),rotation=(pi/2,0,0))
wall=bpy.context.object;wall.name='Backdrop';wall.data.materials.append(material('263047','Fabric'))
cam=bpy.data.cameras.new('Catalog');cam.type='ORTHO';cam.ortho_scale=32.2
c=bpy.data.objects.new('Catalog',cam);scene.collection.objects.link(c)
place(c,(0,-42,2.1),(0,0,0));scene.camera=c
scene.render.resolution_x=2100;scene.render.resolution_y=1100;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(out/'Collection.png')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'CourtCollection.blend'),compress=True)
bpy.ops.render.render(write_still=True)
