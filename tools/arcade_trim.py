"""Blender source for four toy-box arenas. One Blender unit equals one stud.

Run with Blender --background --factory-startup --python tools/arcade_trim.py
All geometry is baked in map space, with no cameras, lights or external assets.
"""
import bpy
import bmesh
import json
import math
from pathlib import Path
from math import sin, cos, pi, tau
from mathutils import Vector

OUT=Path(__file__).resolve().parents[1]/'art/arcade/trim'
OUT.mkdir(parents=True,exist_ok=True)
WHITE='FFFEF6'; INK='253563'; RED='FF4266'; GOLD='FFD238'; TEAL='12B9B0'
BLUE='238BF5'; PINK='FF79B3'; VIOLET='8961EF'; ORANGE='FF8A32'
def linear(c):
    x=int(c,16)/255
    return x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4
def material(c):
    if c in bpy.data.materials:return bpy.data.materials[c]
    m=bpy.data.materials.new(c)
    m.diffuse_color=tuple(linear(c[i:i+2])for i in (0,2,4))+(1,)
    m.roughness=.44
    return m

def geom(name,col,v,f,smooth=False):
    me=bpy.data.meshes.new(name)
    me.from_pydata([(x,-z,y)for x,y,z in v],[],f);me.update()
    bm=bmesh.new();bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold for e in bm.edges),name
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    assert all(face.calc_area()>1e-8 for face in bm.faces),name
    bm.to_mesh(me);bm.free()
    me.materials.append(material(col))
    if smooth:
        for p in me.polygons:p.use_smooth=True
    ob=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(ob)
    return ob

def prism(name,col,pts,d,t):
    n=len(pts)
    geom(name,col,[(x,y,z)for z in (d-t*.5,d+t*.5)for x,y in pts],
         [tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n)for i in range(n)])

def stroke(name,col,a,b,w,d,t=.075):
    x,y=a;xx,yy=b;angle=math.atan2(yy-y,xx-x)
    pts=[(cx+w*.5*cos(theta),cy+w*.5*sin(theta))
         for cx,cy,k in ((xx,yy,0),(x,y,1))
         for theta in (angle+pi*(k-.5+j/5)for j in range(6))]
    prism(name,col,pts,d,t)

def shell(name,col,profile,project,n=20,smooth=True):
    # Start/end rings are closed with flat caps. Every profile radius > 0.
    v=[project(r,a*tau/n,h)for h,r in profile for a in range(n)]
    f=[tuple(range(n)),tuple(range(len(v)-n,len(v)))]
    for j in range(len(profile)-1):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n;f.append((a,b,b+n,a+n))
    geom(name,col,v,f,smooth)

def oval(name,col,x,y,d,w,h,depth,rot=0,n=16):
    def point(r,a,z):
        u,v=w*r*cos(a),h*r*sin(a)
        return (x+cos(rot)*u-sin(rot)*v,y+sin(rot)*u+cos(rot)*v,d+depth*z)
    shell(name,col,[(-.5,.91),(0,1),(.56,.87),(.9,.52),(1,.16)],point,n)

def twinkle(x,y,d,s,col):
    prism('Four point sparkle',col,[(x+sin(i*pi/4)*(s if i%2==0 else .31*s),
        y+cos(i*pi/4)*(1.3*s if i%2==0 else .34*s))for i in range(8)],d,.055)

def mascot(x,y,z,s,angle,color):
    def xy(u,v):
        return x+s*(u*cos(angle)-v*sin(angle)),y+s*(v*cos(angle)+u*sin(angle))
    def shellpoint(r,a,h):
        return (*xy(r*cos(a)*(1+.095*sin(a)),r*1.205*sin(a)),z+h*s)
    shell('Mascot • vanilla piping',WHITE,[(-.04,1.06),(.005,1.10),(.045,1.075),(.062,1)],shellpoint,36)
    shell('Mascot • inflated shell',color,[(.04,.93),(.068,1),(.127,.94),(.19,.74),(.23,.46),(.248,.14)],shellpoint,36)
    def mark(name,col,u,v,h,rx,ry,r=0):
        oval(name,col,*xy(u,v),z+h*s,rx*s,ry*s,.022*s,r+angle,12)
    for side in (-1,1):
        mark('Peach cheeks',PINK,.58*side,-.28,.215,.143,.076)
        mark('Bright eyes',INK,.335*side,-.09,.25,.085,.153)
        mark('Eye highlights',WHITE,.335*side-.024,-.045,.278,.028,.038)
    mark('Sugar gloss',WHITE,-.43,.64,.199,.102,.235,-.52)
    mark('Sugar sparkle',WHITE,-.14,.87,.156,.084,.064)
    mouth=[xy(.245*cos(i*pi/12),-.31-.19*sin(i*pi/12))for i in range(13)]
    mouth+=[xy(.155*cos(i*pi/12),-.31-.103*sin(i*pi/12))for i in reversed(range(13))]
    prism('Big smile',INK,mouth,z+.259*s,.041*s)
    for sign in (-1,1):mark('Dimples',INK,.2*sign,-.313,.262,.045,.047)
    for size,col,depth in ((1.23,WHITE,.02),(1,color,.062)):
        prism('Tied ribbon',col,[xy(u*size,-1.26+v*size)for u,v in
          [(-.065,.13),(.065,.13),(.20,-.085),(.165,-.15),(-.165,-.15),(-.20,-.085)]],z+depth*s,.05*s)
    mark('Knot',color,0,-1.174,.108,.125,.078)

def cloud(x,y,z,s):
    for u,v,r in [(-1,0,.75),(.02,.36,1.05),(1.2,.05,.7)]:
        oval('Cloud pillow',WHITE,x+u*s,y+v*s,z,r*s,.85*r*s,.17*s,n=20)
    stroke('Cloud hem',WHITE,(x-1.05*s,y-.32*s),(x+1.24*s,y-.32*s),.65*s,z,.16*s)

def classroom():
    def pos(i):return 59*(i/22-.5),17.32-1.65*sin(i*pi/22)
    for i in range(22):
        a,b=pos(i),pos(i+1)
        stroke('Navy bunting cord',INK,a,b,.082,-40.1)
        theta=math.atan2(b[1]-a[1],b[0]-a[0])
        def pin(u,v):return ((a[0]+b[0])/2+u*cos(theta)-v*sin(theta),(a[1]+b[1])/2+u*sin(theta)+v*cos(theta))
        color=[RED,GOLD,TEAL,VIOLET,ORANGE][i%5]
        prism('Ribbon pennant',color,[pin(u,v)for u,v in [(-.79,.025),(.79,.025),(.72,-.63),(.055,-1.53),(-.055,-1.53),(-.72,-.63)]],-40.042,.09)
        stroke('Cream stitched hem',WHITE,pin(-.61,-.16),pin(.61,-.16),.062,-39.98,.029)
        if i%2==0:twinkle(*pin(0,-.68),-39.97,.185,WHITE)
    cloud(-12,9.9,-40.84,1.65);cloud(12,7.9,-40.84,1.3)
    mascot(0,9,-40.58,2.3,-.14,RED)
    for side in [-1,1]:
        for i in [-1,0,1]:
            x,y=side*4.2,9+i*1.55
            u,v=side*.63*cos(i*.45),.63*sin(i*.45)
            stroke('Pop rays',BLUE,(x-u,y-v),(x+u,y+v),.21,-40.56)
        twinkle(side*7.55,9-side*2,-40.6,.58,GOLD)
        twinkle(side*8.8,9-side*1.2,-40.6,.3,WHITE)

def valance(x,y,z,width,height,col,thickness):
    pts=[(x-width*.5,y+height*.5),(x+width*.5,y+height*.5)]
    pts.extend((x+width*.5*cos(i*pi/12),y+.055*height-height*.555*sin(i*pi/12))for i in range(13))
    prism('Candy scallop',col,pts,z,thickness)

def living():
    for i in range(25):
        x=-12.7+i*2.08
        valance(x,14.52,-19.76,2.08,1.1,'FF6376'if i%2==0 else WHITE,.36)
    cloud(-32,26.9,-39,1.55)
    for x in (-8,12,32):
        def turn(name,col,profile,n=24):
            shell(name,col,profile,lambda r,a,h:(x+r*cos(a),24.15+h,6+r*sin(a)),n)
        col=TEAL if x==12 else GOLD
        turn('Lamp cord','453A78',[(.2,.05),(5.8,.05)],10)
        turn('Ceiling rosette','453A78',[(5.60,.22),(5.74,.45),(5.86,.46)],16)
        turn('Brass socket','FFB62B',[(1.26,.28),(1.53,.24),(1.66,.13)],16)
        turn('Mushroom shade',col,[(-.84,1.82),(-.8,1.90),(-.58,1.88),(-.08,1.75),(.47,1.51),(.84,1.25),(1.19,.85),(1.40,.42),(1.45,.14)])
        turn('Milk glass','FFF1D1',[(-1.38,.2),(-1.32,.81),(-1.16,1.36),(-.92,1.68),(-.76,1.7)])
        turn('Ivory piping',WHITE,[(-.92,1.79),(-.88,1.915),(-.77,1.925),(-.726,1.885)])

def market():
    for i in range(-12,13):
        x=3.1+i*3.24;col='FB3451'if i%2==0 else WHITE
        # Rotated canvas in side elevation, with a softly folded front lip.
        profile=[(-38.55,11.425),(-35.27,10.05),(-35.04,9.92),(-34.96,9.72),(-35.23,9.67),(-35.35,9.85),(-38.55,11.18)]
        n=len(profile)
        geom('Pitched canvas',col,[(x+dx,y,z)for dx in (-1.62,1.62)for z,y in profile],
             [tuple(range(n)),tuple(range(n,2*n))]+[(j,(j+1)%n,(j+1)%n+n,j+n)for j in range(n)])
        valance(x,9.46,-35.03,3.24,1.28,col,.29)
        if i%2==0:
            # Tiny lemon-shaped buttons and leaves decorate the red scallops.
            oval('Lemon button',GOLD,x,9.36,-34.845,.258,.199,.064,-.39,12)
            oval('Lemon leaf','4CE880',x+.16,9.595,-34.84,.15,.072,.054,.45,10)

def gym():
    for side in [-1,1]:
        for y,h,col in [(12.2,.9,'FF592B'),(11.45,.3,'FFFEF0')]:
            prism('Varsity stripes',col,[(-55,y-h/2),(55,y-h/2),(55,y+h/2),(-55,y+h/2)],side*49.08,.13)
    mascot(0,20.5,-49.03,3.65,0,'FFAE2C')
    for sign in (-1,1):
        for i in range(3):
            x=sign*(5.77+1.6*i)
            prism('Speed chevron',('304AC7','FF592B','FFFEF0')[i],
                [(x+sign*u,20.5+v)for u,v in [(-.5,2.1),(.5,2.1),(1.7,0),(.5,-2.1),(-.5,-2.1),(.7,0)]],-49,.13)
        twinkle(sign*12.3,20.5,-49,.95,WHITE)
        twinkle(sign*14,21.8,-49,.41,'FFAE2C')

report={}
for name,builder in [('Classroom',classroom),('LivingRoom',living),('Supermarket',market),('Gym',gym)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    builder()
    scene=bpy.context.scene
    scene.name=name+' • Arcade trim'
    scene.view_settings.view_transform='Standard'
    scene.view_settings.look='None'
    tris=sum(len(ob.data.polygons) for ob in scene.objects)
    assert tris<=10000 and len(bpy.data.materials)<=12
    report[name]={'triangles':tris,'objects':len(scene.objects),'colors':sorted(m.name for m in bpy.data.materials)}
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/(name+'.blend')),compress=True)
print(json.dumps(report,indent=2))
(OUT/'trim-manifest.json').write_text(json.dumps(report,indent=2)+'\n')
