"""Build the floating fairground. Work in Blender units (one per stud), Z up, -Y front."""
import bpy, sys, math
from math import pi, sin, cos, radians, atan2, sqrt
from mathutils import Vector, Matrix, Euler
from pathlib import Path
DIR=Path(__file__).resolve().parent
OUT=DIR.parent/'art/arcade'
sys.path.insert(0,str(DIR))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
white,cream,navy,sky,blue='FFFDF6','FFEDD0','263779','77DFFF','3985F7'
mint,teal,red,honey,yellow,grape='64DFC1','19AAAC','FF456C','FFAD2A','FFDD56','9771F6'
def group(title):
    global folder
    folder=bpy.data.collections.new(title)
    scene.collection.children.link(folder)
def paint(c):
    if c in bpy.data.materials:return bpy.data.materials[c]
    m=bpy.data.materials.new(c)
    def linear(v):return v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4
    m.diffuse_color=(*[linear(n/255) for n in bytes.fromhex(c)],1)
    m.roughness=.42
    return m
def finish(o,name,p,c,rot=(0,0,0),rounding=0,smooth=False):
    o.name=name;o.location=p;o.rotation_euler=rot
    o.data.materials.append(paint(c))
    for src in list(o.users_collection):src.objects.unlink(o)
    folder.objects.link(o)
    if smooth:
        for f in o.data.polygons:f.use_smooth=True
    if rounding:
        bevel=o.modifiers.new('Candy shell','BEVEL');bevel.width=rounding;bevel.segments=3;bevel.harden_normals=True
        o.modifiers.new('Flat faces','WEIGHTED_NORMAL')
    return o
def box(n,p,size,c,r=.1,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1)
    obj=bpy.context.object
    obj.data.transform(Matrix.Diagonal((*size,1)))
    return finish(obj,n,p,c,rot,r)
def disk(n,p,r,d,c,b=0,num=72,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=num,radius=r,depth=d)
    return finish(bpy.context.object,n,p,c,rot,b)
def oval(n,p,r,c,rot=(0,0,0),num=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=num,ring_count=num//2,radius=1)
    o=bpy.context.object;o.data.transform(Matrix.Diagonal((*r,1)))
    return finish(o,n,p,c,rot,smooth=True)
def ribbon(n,points,width,c,segments=5):
    data=bpy.data.curves.new(n,'CURVE');data.dimensions='3D';data.resolution_u=segments
    data.bevel_depth=width;data.bevel_resolution=1;data.use_fill_caps=True
    s=data.splines.new('BEZIER');s.bezier_points.add(len(points)-1)
    for b,v in zip(s.bezier_points,points):
        b.co=v;b.handle_left_type='AUTO';b.handle_right_type='AUTO'
    return finish(bpy.data.objects.new(n,data),n,(0,0,0),c)
def prism(n,p,poly,d,c,rot=(0,0,0),b=0):
    vs=[(x,y,z) for z in (-d/2,d/2) for x,y in poly];k=len(poly)
    fs=[tuple(reversed(range(k))),tuple(range(k,2*k))]
    fs+=[(i,(i+1)%k,(i+1)%k+k,i+k) for i in range(k)]
    mesh=bpy.data.meshes.new(n);mesh.from_pydata(vs,[],fs);mesh.update()
    return finish(bpy.data.objects.new(n,mesh),n,p,c,rot,b)
def star(p,r,c,front=False):
    coords=[(r*(.54 if i%2 else 1)*cos(pi*.5+i*pi/5),r*(.54 if i%2 else 1)*sin(pi*.5+i*pi/5)) for i in range(10)]
    prism('Lucky star',p,coords,.38 if front else .016,c,(pi*.5 if front else 0,0,0),.11 if front else 0)
def plaque(name,pos,w,h,d,c):
    coords=[]
    for x,start in [(w/2-h/2,-pi/2),(-w/2+h/2,pi/2)]:
        for j in range(13):
            a=start+pi*j/12;coords.append((x+cos(a)*h/2,sin(a)*h/2))
    return prism(name,pos,coords,d,c,(pi/2,0,0),.09)
def balloon(p,r,c,lean):
    # A continuous tapered latex envelope and a pinched flared neck.
    x,y,z=p
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=14,radius=1)
    o=bpy.context.object
    for v in o.data.vertices:
        a,b,h=v.co
        v.co=(a*(1+.18*h)*r,b*(1+.18*h)*r,h*1.21*r)
    finish(o,'Festival balloon',p,c,(0,lean,0),smooth=True)
    def world(a,b,h):return (x+r*(a*cos(lean)+h*sin(lean)),y+b*r,z+r*(h*cos(lean)-a*sin(lean)))
    bpy.ops.mesh.primitive_cone_add(vertices=12,radius1=.17*r,radius2=.066*r,depth=r*.24)
    finish(bpy.context.object,'Flared knot',world(0,0,-1.26),c,(0,lean,0),smooth=True)
    oval('Pinch',world(0,0,-1.18),(.16*r,.16*r,.1*r),c,(0,lean,0))
    oval('Candy gleam',world(-.45,-.82,.61),(.14*r,.048*r,.276*r),white,(-.39,lean+.48,-.41))
    oval('Bounce light',world(-.68,-.75,.286),(.074*r,.074*r,.074*r),white)
    return world(0,0,-1.36)
group('01 • Floating cushion')
for z,r,d,c in [(-4.6,55,2.8,navy),(-3.22,59,2.35,blue),(-2.2,61,1.4,sky),(-1.1,62,2.2,mint)]:
    disk('Layered float',(0,0,z),r,d,c,.48,96)
for i in range(32):
    a=pi*i/16
    ring=[(r*cos(a+(j-2)*pi/64),r*sin(a+(j-2)*pi/64)) for r,s in [(61.1,1),(59,-1)] for j in (range(5) if s==1 else reversed(range(5)))]
    prism('Soft bumper',(0,0,.59),ring,1.5,white if i%4 else yellow,b=.26)
group('02 • Painted paths')
for x,y in [(-39,5),(39,7),(0,48),(-33,-21),(0,-29)]:
    length=sqrt(x*x+y*y);direction=atan2(-x,y)
    w=12 if not x else 9.8
    box('Path',(x/2,y/2,.001),(w,length,.017),cream,0,(0,0,direction))
    disk('Welcome mat',(x,y,.01),w*.5+2,.012,cream,0,36)
    for j in range(21,round(length)-6,5):
        disk('Candy dots',(x*j/length,y*j/length,.025),.55,.012,honey,0,12)
for r,z,c in [(18.7,.035,teal),(18,.049,white),(16.9,.062,blue),(15.1,.075,sky),(8.56,.09,white),(7.85,.104,red)]:
    disk('Court print',(0,1.85 if r<9 else 0,z),r,.014,c)
for i in range(28):
    a=i*pi/14
    disk('Marquee dot',(16*cos(a),16*sin(a),.085),.29,.018,white,0,10)
for side in [-1,1]:
    oval('Happy eyes',(side*2.38,1.28,.123),(.56,1.05,.024),navy)
    oval('Cheeks',(side*4.56,.04,.123),(1.1,.56,.024),'FF97BB')
    star((side*11.66,1,.09),1.86,yellow)
ribbon('Smile',[(-1.3,-.83,.132),(0,-1.72,.132),(1.3,-.83,.132)],.245,navy)
prism('Printed knot',(0,-6.74,.115),[(-1.53,-.72),(1.53,-.72),(0,1.73)],.016,red)
ribbon('Twirly string',[(0,-7.15,.104),(-1.1,-9,.104),(1.42,-10.8,.104),(-.7,-13,.104)],.153,white)
oval('Printed gleam',(-3.7,6.62,.118),(1.87,.83,.022),white,(0,0,.68))
disk('Dot',(-5.56,4.6,.12),.46,.02,white,0,14)
# Curved inlaid confetti sets a rhythm at the edge without obstructing players.
for i in range(24):
    a=pi*i/12
    if abs(cos(a))<.23 or abs(sin(a))<.39:continue
    for j in (0,1,2):
        r=52+j%2*2.4
        b=a+.06*j
        box('Sprinkle',(r*cos(b),r*sin(b),.012),(.67,1.85,.02),[white,sky,yellow][j],0,(0,0,a+j))
group('03 • High score')
box('Score housing',(0,52.12,7),(28.4,1.62,12.1),navy,.66)
box('Lemon bezel',(0,51.65,7),(27.3,.66,11.1),yellow,.3)
box('Live display inset',(0,51.379,7),(25.8,.15,9.8),cream,.06)
for s in [-1,1]:
    box('Score foot',(s*9,51.9,.72),(4.7,3.6,1.45),blue,.49)
    for dx,z,r,c in [(19.95,16.76,2.86,sky if s==1 else yellow),(16.94,21.68,3.65,red)]:
        p=balloon((dx*s,52.52,z),r,c,.18*s)
        ribbon('Thread',[(s*13,52.2,11.6),(s*14,51.76,12.45),p],.065,navy)
plaque('Title shadow',(0,52.16,15.35),31.9,6.83,.94,navy)
plaque('Title',(0,51.61,15.46),31.2,6.12,.57,blue)
for s in [-1,1]:
    star((s*13.65,51.1,15.45),1.56,yellow,True)
group('04 • Quest station')
def local(x,y,h,angle):
    return Vector((x,y,h)),Matrix.Rotation(angle,3,'Z')
p,m=local(-33,-22,0,radians(110))
def place(item):
    item.matrix_world=Matrix.Translation(p)@m.to_4x4()@Matrix.Translation(item.location)@item.rotation_euler.to_matrix().to_4x4()
place(box('Quest foot',(0,0,1.25),(3.36,2.7,2.5),navy,.44))
place(box('Clipboard',(0,0,5.35),(8.5,.92,7.8),honey,.38))
place(box('Paper',(0,-.46,5.29),(7.5,.2,6.83),white))
for i in range(3):
    z=6.98-1.62*i
    place(box('Task line',(.94,-.62,z),(3.9,.18,.48),sky,.08))
    place(box('Check',(-2.56,-.62,z-.1),(.86,.24,.4),teal,.09,(0,.73,0)))
    place(box('Check',(-1.94,-.62,z+.14),(1.33,.24,.4),teal,.09,(0,-.87,0)))
place(plaque('Quest border',(0,-.31,9.4),12,3.9,.91,navy))
place(plaque('Quest plaque',(0,-.64,9.45),11.51,3.43,.5,teal))
group('05 • Benches')
for s in [-1,1]:
    p,m=local(s*24,29,0,radians(-35*s))
    place(box('Padded bench',(0,0,1.76),(9,2.45,.56),yellow,.26))
    place(box('Bench trim',(0,0,1.45),(8.87,2.41,.29),honey,.12))
    for j in [-1,1]:place(box('Bench leg',(j*3.27,0,.72),(1.23,2.18,1.44),blue,.3))
group('06 • Cloud sea')
for i in range(1,12):
    a=i*2*pi/11
    for dx,z,r in [(-12,0,9),(-4,3.8,11),(6,1.6,9),(14,-.5,7)]:
        x,y=dx,96+i%3*20
        oval('Cloud',(x*cos(a)-y*sin(a),y*cos(a)+x*sin(a),-6+i*7%16+z),(r*1.2,r,r*.79),white,(0,0,a),12)
for x,y,z,c in [(-63,91,32,yellow),(80,76,24,grape),(24,-97,30,red)]:
    tip=balloon((x,y,z),6.1,c,-.12)
    ribbon('Ribbon',[tip,(x+1,y,z-10),(x-1,y,z-13),(x+1,y,z-16)],.133,navy)
group('07 • Carnival counters')
import plaza_kiosks
plaza_kiosks.build()
# Sign lettering is a live surface GUI in the game. These are only for the editor preview.
group('08 • Preview labels')
for title,x,y,z,angle,offset,height in [("DON'T DROP IT!",0,51.28,15.46,0,.12,2.39),('ABILITIES',-41,6.3,11.16,60,2.45,2.11),('BALLOONS',41,8.3,11.16,-60,2.45,2.11),('QUESTS',-33,-22,9.45,110,1.04,1.97),('LEADERBOARD',0,51.28,9.74,0,.07,1.55)]:
    a=radians(angle);data=bpy.data.curves.new(title,'FONT');data.body=title;data.align_x='CENTER';data.align_y='CENTER';data.size=height;data.extrude=.035;data.offset=.035
    finish(bpy.data.objects.new(title,data),'Preview lettering',(x+offset*sin(a),y-offset*cos(a),z),white if title!='LEADERBOARD' else navy,(pi/2,0,a))
bpy.ops.object.camera_add(location=(0,-76,32))
cam=bpy.context.object;cam.data.lens=28
cam.rotation_euler=(Vector((0,8,4))-cam.location).to_track_quat('-Z','Y').to_euler();scene.camera=cam
scene.world=bpy.data.worlds.new('Soft azure');scene.world.color=(.31,.68,.96)
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background')
bg.inputs[0].default_value=(.31,.75,1,1)
bg.inputs[1].default_value=.95
for mat in bpy.data.materials:
    rgb=tuple(mat.diffuse_color)
    mat.use_nodes=True
    node=mat.node_tree.nodes.get('Principled BSDF')
    if node:
        node.inputs['Base Color'].default_value=rgb
        node.inputs['Roughness'].default_value=.4
        node.inputs['Specular IOR Level'].default_value=.2
        node.inputs['Emission Color'].default_value=rgb
        node.inputs['Emission Strength'].default_value=.14
        mat.cycles.emission_sampling='NONE'

bpy.ops.object.light_add(type='SUN',location=(3,-15,22))
sun=bpy.context.object;sun.rotation_euler=(.53,-.34,-.26);sun.data.energy=1.9;sun.data.angle=.22
scene.render.engine='CYCLES';scene.cycles.samples=5;scene.cycles.max_bounces=2;scene.cycles.use_denoising=True
scene.render.resolution_x=1280;scene.render.resolution_y=768;scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='MATERIAL'
bpy.ops.object.select_all(action='DESELECT')
scene.render.filepath=str(OUT/'BalloonPlaza.png')
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'BalloonPlaza.blend'),compress=True)
bpy.ops.render.render(write_still=True)
