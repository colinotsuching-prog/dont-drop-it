"""Mint the Don't Drop It! coin. Run in Blender's background python environment.
Coordinates are in studs, with the embossed face on +Z in Blender. The 128px
game sprite is a direct transparent render of the same mesh as the GLB.
"""
import bpy, base64, struct, zlib, hashlib, json, math
from math import cos,sin,pi,tau
from mathutils import Vector
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"art"/"balloon-coin"
LUA=ROOT/"src"/"shared"/"CoinArt"
for d in (OUT,LUA):d.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
sc=bpy.context.scene
models=bpy.data.collections.new("Balloon Mint")
sc.collection.children.link(models)
studio=bpy.data.collections.new("Softbox rig")
sc.collection.children.link(studio)

def srgb(v):
    return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4

def mat(label,code,m=.5,r=.32):
    rgb=tuple(srgb(b/255) for b in bytes.fromhex(code))
    tex=bpy.data.materials.new(label)
    tex.diffuse_color=(*rgb,1);tex.use_nodes=True
    shader=tex.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*rgb,1)
    shader.inputs["Metallic"].default_value=m
    shader.inputs["Roughness"].default_value=r
    return tex
brass=mat("Amber | field","A94A04",.38,.45)
shadow=mat("Burnt sugar | recess","944213",.34,.43)
honey=mat("Honey | crown","FFB128",.46,.29)
gold=mat("Butterscotch | relief","FFE25A",.32,.29)
shine=mat("Pale gold | bevel","FFE683",.39,.21)
glint=mat("Cream | glint","FFF8DE",.13,.25)

def mesh(name,vertices,polys,palette,slots,smooth):
    me=bpy.data.meshes.new(name)
    me.from_pydata(vertices,[],polys);me.update()
    assert not me.validate()
    ob=bpy.data.objects.new(name,me);models.objects.link(ob)
    for m in palette:me.materials.append(m)
    layer=me.uv_layers.new(name="Coin projection")
    for f,slot,s in zip(me.polygons,slots,smooth):
        f.material_index=slot;f.use_smooth=s
        for li in f.loop_indices:
            co=me.vertices[me.loops[li].vertex_index].co
            layer.uv[li].vector=(.5+co.x*.49,.5+co.y*.49)
    return ob

def lathe(name,rings,count=48,scalex=1,scaley=1,y=0,pear=False):
    # Radius, height, face material, surface interpolation
    verts=[];polys=[];slots=[];smooth=[]
    palette=[]
    for r,h,m,s in rings:
        if m not in palette:palette.append(m)
        for i in range(count):
            a=i*tau/count
            verts.append((cos(a)*r*scalex*(1+.124*sin(a) if pear else 1),sin(a)*r*scaley+y,h))
    for j,(r,h,m,s) in enumerate(rings[1:]):
        for i in range(count):
            a=j*count+i;b=j*count+(i+1)%count
            polys.append((a,b,b+count,a+count))
            smooth.append(s);slots.append(palette.index(m))
    polys.extend((tuple(reversed(range(count))),tuple(range(len(verts)-count,len(verts)))))
    slots.extend((0,slots[-1]));smooth.extend((False,False))
    return mesh(name,verts,polys,palette,slots,smooth)

lathe("01 | Rim and recessed field",[
    (.908,-.147,brass,False),(.969,-.13,honey,False),(1,-.099,shine,False),
    (1,.112,brass,True),(.976,.149,honey,False),(.95,.164,shine,False),
    (.832,.164,gold,False),(.803,.147,honey,False),(.785,.116,shadow,False),
    (.754,.112,shadow,False),(.728,.116,honey,False),(.714,.114,brass,False)],64)

verts=[];faces=[];slots=[]
for j in range(40):
    off=len(verts)
    for z in (-.095,.107):
        for r,a in [(.994,-.048),(1.024,-.03),(1.024,.03),(.994,.048)]:
            a+=j*tau/40
            verts.append((r*cos(a),r*sin(a),z))
    for i in range(4):
        faces.append((off+i,off+(i+1)%4,off+(i+1)%4+4,off+i+4));slots.append([0,1,2,2][i])
    faces.extend([tuple(off+i for i in row) for row in ((3,2,1,0),(4,5,6,7))]);slots.extend([1,1])
mesh("02 | Reeded edge",verts,faces,[gold,honey,brass],slots,[False]*len(faces))

lathe("03 | Balloon emboss",[
    (.409,.105,shadow,False),(.439,.134,shadow,False),(.431,.159,shadow,False),
    (.393,.207,gold,True),(.337,.251,gold,True),(.249,.297,gold,True),
    (.142,.33,gold,True),(.075,.339,gold,True),(.003,.342,gold,True)],36,1.02,1.094,.13,True)

def plate(name,points,bottom,top,trim,front,side,lip):
    vertices=[];faces=[];slots=[]
    n=len(points)
    cx=sum(p[0] for p in points)/n;cy=sum(p[1] for p in points)/n
    for z,f in [(bottom,1),(top-trim,1),(top,.87)]:
        for x,y in points:vertices.append((cx+(x-cx)*f,cy+(y-cy)*f,z))
    for j in range(2):
        for i in range(n):
            a=n*j+i;b=n*j+(i+1)%n
            faces.append((a,b,b+n,a+n));slots.append(j+1)
    faces.extend((tuple(reversed(range(n))),tuple(range(2*n,3*n))));slots.extend((1,0))
    return mesh(name,vertices,faces,[front,side,lip],slots,[False]*len(faces))
plate("04 | Tied end",[(-.061,-.293),(-.176,-.477),(-.144,-.515),(.144,-.515),(.176,-.477),(.061,-.293)],.105,.242,.022,gold,shadow,shine)
plate("05 | Collar",[(-.084,-.317),(-.103,-.34),(-.079,-.365),(.079,-.365),(.103,-.34),(.084,-.317)],.166,.252,.014,honey,brass,shine)
for side in (-1,1):
    x=side*.588
    plate("06 | Spark %s"%side,[(x+dx,dy+.016) for dx,dy in [(0,.108),(-.024,.028),(-.076,0),(-.024,-.028),(0,-.108),(.024,-.028),(.076,0),(.024,.028)]],.105,.177,.012,shine,brass,gold)
# Softbox highlights are modeled so the design also reads without HDR.
for i,(x,y,w,h,z) in enumerate([(-.206,.35,.057,.102,.265),(-.251,.174,.029,.029,.288)]):
    o=lathe("07 | Balloon specular %d"%i,[(.74,-.037,glint,True),(1,0,glint,True),(.72,.015,glint,True),(.24,.023,glint,True)],12,w,h)
    o.location=(x,y,z);o.rotation_euler=(-.35,-.34,-.7)

def aim(ob,target=(0,0,0)):
    ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler()
def area(name,loc,power,size,c):
    lamp=bpy.data.lights.new(name,'AREA');lamp.energy=power;lamp.shape='DISK';lamp.size=size;lamp.color=c
    ob=bpy.data.objects.new(name,lamp);studio.objects.link(ob);ob.location=loc;aim(ob)
area("Key",(-2.4,3.2,3.4),385,2.6,(1,.95,.86))
area("Rim",(2.2,1.5,-1),220,1.8,(1,.83,.63))
area("Bounce",(2.5,-1.5,2.8),98,3,(1,.84,.75))
sc.world=bpy.data.worlds.new("Warm fill")
sc.world.color=(.28,.26,.29)
cam=bpy.data.cameras.new("Coin portrait")
ob=bpy.data.objects.new("Coin portrait",cam);studio.objects.link(ob);ob.location=(2.92,-1.4,6)
# Keep world +Y upright in the icon while giving it a 10-degree tilt.
from mathutils import Matrix
v=(ob.location-Vector((0,0,.02))).normalized(); r=Vector((0,1,0)).cross(v).normalized()
ob.rotation_euler=(Matrix((r,v.cross(r),v)).transposed()@Matrix.Rotation(-.185,3,'Z')).to_euler()
cam.type='ORTHO';cam.ortho_scale=2.195;sc.camera=ob
sc.render.engine='CYCLES';sc.cycles.samples=24;sc.cycles.use_denoising=True
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
sc.render.image_settings.color_depth='8';sc.render.film_transparent=True
sc.render.resolution_percentage=100
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
sc.view_settings.exposure=-.075
for obj in models.objects:obj.select_set(True)
bpy.context.view_layer.objects.active=models.objects[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/"BalloonCoin.glb"),export_format='GLB',use_selection=True)
for size in [128,512]:
    sc.render.resolution_x=size;sc.render.resolution_y=size
    sc.render.filepath=str(OUT/("BalloonCoin-%d.png"%size))
    bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"BalloonCoin.blend"))

# Unfilter the render's lossless PNG scanlines to populate the game's
# existing texture registry. Do not alter the rendered pixels.
def decode(file):
    data=file.read_bytes();offset=8;payload=bytearray()
    while offset<len(data):
        length,code=struct.unpack('>I4s',data[offset:offset+8])
        buf=data[offset+8:offset+8+length]
        if code==b'IHDR':
            w,h,bits,clr,_,_,interlace=struct.unpack('>IIBBBBB',buf)
            assert bits==8 and clr==6 and not interlace
        if code==b'IDAT':payload.extend(buf)
        offset+=length+12
    raw=zlib.decompress(payload);rows=bytearray()
    for y in range(h):
        k=y*(w*4+1)
        t=raw[k]
        for i,d in enumerate(raw[k+1:k+4*w+1]):
            a=rows[-4] if i>=4 else 0
            b=rows[-w*4] if y else 0
            c=rows[-w*4-4] if y and i>=4 else 0
            p=a+b-c;pa,pb,pc=abs(p-a),abs(p-b),abs(p-c)
            paeth=a if pa<=pb and pa<=pc else b if pb<=pc else c
            rows.append((d+[0,a,b,(a+b)//2,paeth][t])%256)
    return bytes(rows)
rgba=decode(OUT/'BalloonCoin-128.png')
assert len(rgba)==65536
payload=base64.b64encode(rgba).decode()
(LUA/'BalloonCoin.lua').write_text('''-- Direct Blender render from tools/mint_balloon_coin.py.
local codec=game:GetService("EncodingService")
local source="%s"..
 "%s"
return {Width=128,Height=128,RGBA=codec:Base64Decode(buffer.fromstring(source))}
'''%(payload[:44000],payload[44000:]))
count=sum(len(p.vertices)-2 for obj in models.objects for p in obj.data.polygons)
(OUT/'manifest.json').write_text(json.dumps({"triangles":count,"objectCount":len(models.objects),"spriteResolution":128,"rgbaSHA256":hashlib.sha256(rgba).hexdigest(),"runtime":"ReplicatedStorage.DontDrop.CoinArt.BalloonCoin"},indent=2)+'\n')
