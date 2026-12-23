"""Arena ornaments. Run in background with Blender 5.2.

The four collections are in metres, front facing -Y. Each sculpture is exported
as one indexed, colour-batched surface, scaled to unit height for the client.
Edit the collection objects in Blender then run export() in the Python console
to regenerate the Luau data. No temporary FBX files, network or uploads.
"""
from pathlib import Path
from math import cos, sin, pi, tau, sqrt
import base64, json, struct
import bpy, bmesh
from mathutils import Matrix, Vector as V

ROOT = Path(__file__).resolve().parent
SOURCE = ROOT.parents[1] / "src/client"
GOLD, BRASS, LIGHT = "FFB338", "A84B17", "FFF2AB"
PINK, RED, WINE = "FF4961", "DA203D", "921C38"
TEAL, BLUE, COBALT = "57F4FB", "199BFA", "1450C2"
NAVY, INK, SNOW = "18325B", "101C37", "F5FAFF"
GREEN, PINE, JADE, MINT = "0D7758", "104342", "0CB177", "5AE3B1"
KINDS = ("Emblem", "Wreath", "Tree", "Gifts")


def material(color):
    m = bpy.data.materials.get(color)
    if m:
        return m
    m = bpy.data.materials.new(color)
    rgb = [int(color[i:i+2], 16)/255 for i in (0, 2, 4)]
    m.diffuse_color = [c/12.92 if c < .04045 else ((c+.055)/1.055)**2.4 for c in rgb]+[1]
    if not m.node_tree: m.use_nodes = True
    shader = m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = m.diffuse_color
    shader.inputs["Metallic"].default_value = .43 if color in (GOLD, BRASS, LIGHT) else .09
    shader.inputs["Roughness"].default_value = .27 if color not in (PINE, GREEN, JADE) else .5
    return m


def obj(name, vertices, faces, colors, smooth=False, bevel=0):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    if isinstance(colors, str):
        colors = [colors]*len(faces)
    palette = list(dict.fromkeys(colors))
    for color in palette:
        mesh.materials.append(material(color))
    for p, c in zip(mesh.polygons, colors, strict=True):
        p.material_index = palette.index(c)
        p.use_smooth = smooth
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    o = bpy.data.objects.new(name, mesh)
    collection.objects.link(o)
    if bevel:
        mod = o.modifiers.new("Chamfer", "BEVEL")
        mod.width, mod.segments = bevel, 1
    return o


def hull(name, loops, colors, smooth=False, caps=True, bevel=0):
    n = len(loops[0])
    faces, shades = [], []
    if isinstance(colors, str):
        colors = [colors]*(len(loops)-1)
    for i, shade in enumerate(colors):
        for j in range(n):
            a, b = i*n+j, i*n+(j+1)%n
            faces.append((a, b, b+n, a+n))
            shades.append(shade if isinstance(shade, str) else shade[j])
    if caps:
        faces.extend([tuple(reversed(range(n))), tuple(range(n*(len(loops)-1), n*len(loops)))])
        shades.extend([shades[0], shades[-1]])
    return obj(name, [p for ring in loops for p in ring], faces, shades, smooth, bevel)


def angles(n):
    return (j*tau/n for j in range(n))


def revolve(name, p, rings, color, n=12, smooth=False, rot=0, aspect=1, phase=0):
    m = Matrix.Rotation(rot, 3, "Y")
    return hull(name, [[V(p)+m@V((r*cos(a+phase), aspect*r*sin(a+phase), z)) for a in angles(n)]
                       for z, r in rings], color, smooth)


def pearl(name, p, r, color, n=6, m=4, aspect=1):
    rings = [(r*sin(a), r*cos(a)) for a in [(k/(m-1)-.5)*2.38 for k in range(m)]]
    return revolve(name, p, rings, color, n, True, aspect=aspect)


def plaque(name, outline, y, depth, color, bevel=0):
    return hull(name, [[(x, t, z) for x,z in outline] for t in (y, y+depth)], color, bevel=bevel)


def star(name, p, r, spokes=4, valley=.34):
    x,y,z = p
    v = [V(p)+V((sin(a),0,cos(a)))*r*(valley if j%2 else 1) for j,a in enumerate(angles(spokes*2))]
    v += [(x,y-r*.33,z), (x,y+r*.22,z)]
    f, c = [], []
    for j in range(2*spokes):
        k = (j+1)%(2*spokes)
        f += [(j,k,len(v)-2),(k,j,len(v)-1)]
        c += [GOLD if j%2==0 else LIGHT, BRASS if j%2 else GOLD]
    obj(name,v,f,c)


def cord(name, points, radii, color, n=5, smooth=True):
    """Parallel transport sweep around a sampled three-dimensional path."""
    pts = list(map(V,points))
    rings = []
    side = V((0,0,1))
    for i,pt in enumerate(pts):
        tangent=(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
        if abs(side.dot(tangent))>.99:
            side=V((1,0,0)) if abs(tangent.x)<.95 else V((0,1,0))
        side=(side-tangent*side.dot(tangent)).normalized()
        along=tangent.cross(side)
        r = radii[i] if isinstance(radii,list) else radii
        rings.append([pt+(side*cos(a)+along*sin(a))*r for a in angles(n)])
    return hull(name,rings,color,smooth)


def stroke(name,points,widths,colors):
    rings=[]
    pts=list(map(V,points))
    for i,pt in enumerate(pts):
        along = (pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
        normal = along.cross(V((0,1,0))).normalized()
        depth = normal.cross(along)
        rings.append([pt+(normal*x+depth*y)*widths[i] for x,y in [(0,-.34),(1,.04),(0,.27),(-1,.04)]])
    hull(name,rings,[colors]*(len(pts)-1))


def emblem():
    # Sports crest with inset enamel, brass piping, and a deep bevel.
    shield=[(0, .02),(-.57,.29),(-.86,.71),(-.91,1.29),(0,1.62),(.91,1.29),(.86,.71),(.57,.29)]
    rings = [[(x*s,y,.8+(z-.8)*s) for x,z in shield]
             for s,y in [(1,.14),(1,.04),(.96,-.018),(.91,-.018),(.88,-.038),(.82,-.04)]]
    hull("Triple crown • enamel shield",rings,[INK,BRASS,GOLD,INK,NAVY])
    for k in (-1,1):
        for i in range(3):
            x=1.37-.07*i
            z=1.04-.157*i
            plaque("Speed fin",[(k*(x-.055),z-.10),(k*x,z),(k*.78,z-.024),(k*.71,z-.124)],
                   .022,.088,[LIGHT,GOLD,"F28E31"][i],.012)
    for i in range(3):
        star("Qualifiers • stars",((i-1)*.167, -.085,.208+.069*abs(i-1)),.050 if i!=1 else .077)
    for side in (-1,0,1):
        y = -.252 if side else -.49
        z = 1.172 if side else 1.392
        x = side*.52
        tone = [BLUE,PINK,GOLD][side+1]
        shade = [COBALT,RED,"F48A26"][side+1]
        light = ["5BDDFF","FF7885","FFD164"][side+1]
        ang = side*.32
        r = .90 if side else 1.04
        m=Matrix.Rotation(ang,3,"Y")
        p=V((x,y,z))
        q=lambda a,b,c: p+m@V((a,b,c))*r
        revolve("Balloons • lacquer",p,[(a*r,b*r) for a,b in
            [(-.46,.04),(-.414,.144),(-.306,.253),(-.17,.345),(.02,.406),
             (.174,.385),(.302,.323),(.406,.198),(.446,.096)]],
            [shade,shade,shade,tone,tone,tone,light,light],16,True,ang,.52)
        revolve("Tied valve",q(0,0,-.46),[(-.10*r,.091*r),(-.025*r,.027*r),(.016*r,.05*r)],
                [tone,shade],7,True,ang,.67)
        pearl("Gloss",q(-.173 if side!=1 else .149,-.17,.213),.073,SNOW,8,5,.33)
        pearl("Gloss • dot",q(-.228 if side!=1 else .207,-.173,.112),.029,SNOW,6,4,.36)
        cord("Cords • convergence",[q(0,0,-.548),q(.018,0,-.632),(.16*side,-.256,.493),(0,-.172,.392)],
             [.018,.014,.013,.016],LIGHT,5)
    for j in range(2):
        u=[k/16 for k in range(17)]
        pts = [(2.39*t-1.218+j*.045, -.16-.465*sin(pi*t), .78-.359*sin(pi*t)+.20*t-j*.087) for t in u]
        stroke("Winning arc",pts,[.007+(.066-.039*j)*sin(pi*t)**.75 for t in u],
               [LIGHT,GOLD,BRASS,"F9A126"] if j==0 else [SNOW,TEAL,COBALT,BLUE])
    for x,z,r in [(-.962,1.476,.122),(.916,1.56,.086),(1.094,1.39,.06)]:
        star("Accolade • sparkle",(x,-.129,z),r)


def ribbon(name,p,r,tone,shade,edge):
    """A pinched grosgrain bow. Outer and inner fabric roll through the fold."""
    for sign in (-1,1):
        loops=[]
        for x,y,z,w in [(.02, .02,0,.036),(.104,.064,.018,.073),
                          (.245,.07,.058,.112),(.281,.013,.054,.116),
                          (.254,-.045,.054,.108),(.116,-.067,.02,.075),(.015,-.02,.0,.04)]:
            loops.append([V(p)+V((x*sign,y+offset,z+h*w))*r for offset,h in [(-.009,-1),(-.009,1),(.009,1),(.009,-1)]])
        hull(name+" • bow",loops,[shade,tone,edge,tone,tone,tone])
        x,y,z=p
        plaque(name+" • fork",[(x+sign*a*r,z+b*r) for a,b in [
            (.003,0),(.112,.045),(.221,-.246),(.127,-.211),(.068,-.284)]],y+.004,.03*r,tone,.008*r)
    pearl(name+" • knot",V(p)+V((0,-.058,0))*r,.078*r,edge,8,4)


def wreath():
    # Double twisted leaf wreath, with pine cones replaced by faceted ornaments.
    hull("Pine • core", [[(.72*cos(a)+.153*cos(a)*cos(t), .145*sin(t), .72*sin(a)+.153*sin(a)*cos(t))
                         for t in angles(7)] for a in [i*tau/22 for i in range(23)]], PINE, True)
    for i,a in enumerate(angles(23)):
        p=V((sin(a),0,cos(a)))
        along=V((cos(a),0,-sin(a)))
        for j in (-1,0,1):
            pos=p*.712+V((0,-.135 if j==0 else -.07,0))
            v=[pos+p*(s*j if j else .31*s)+along*t+V((0,depth,0))
               for s,t,depth in [(-.018,-.145,.005),(.207,-.03,-.035),(.282,.213,.02),
                                 (.13,.112,-.092),(.044,.166,-.024),(.10,.016,.061)]]
            if j==0:
                v[1]=pos+p*.086+V((0,-.047,0))
                v[2]=pos+along*.238+V((0,-.025,0))
                v[3]=pos+along*.055+V((0,-.097,0))
                v[4]=pos-p*.095
            shade = [GREEN, "019D75", JADE][(i+j)%3]
            obj("Scotch pine • spray",v,[(k1,k2,h) for h in [3,5] for k1,k2 in [(0,1),(1,2),(2,4),(4,0)]],
                [GREEN,shade,shade,GREEN]+[PINE]*4)
    for i in range(-5,6):
        a=tau*i/12
        pearl("Jingle bauble",(.728*sin(a),-.217,.728*cos(a)),.078,[RED,LIGHT,GOLD][i%3])
        b=a+.245
        if i<5:
            pearl("Fairy pearl",(.825*sin(b),-.182,.825*cos(b)),.041,SNOW,5,3)
    ribbon("Wreath • velvet",(0,-.284,-.687),1.38,RED,WINE,PINK)
    star("Wreath • clasp",(0,-.475,-.683),.128,5,.51)


def tree():
    # Fluted opal planter with gold inlay. A stylized spruce in five curved tiers.
    revolve("Cachepot • porcelain",(0,0,0),[(0,.24),(.042,.25),(.072,.237),(.364,.304),(.381,.333),(.438,.333)],
            [BRASS,GOLD,SNOW,GOLD,LIGHT],16)
    revolve("Cachepot • stripe",(0,0,0),[(.145,.256),(.179,.265)],GOLD,16)
    revolve("Evergreen • trunk",(0,0,0),[(.388,.126),(.705,.11)],"672D22",8)
    tiers=[(.578,.924),(.976,.799),(1.364,.649),(1.711,.483),(2.025,.36)]
    for layer,(z,r) in enumerate(tiers):
        n=22-2*layer
        rings=[]
        for step,(rise,rad) in enumerate([(-.035,.56),(0,1),(.098,.893),(.277,.628),(.573,.32),(.675,.053)]):
            loop=[]
            for j,a in enumerate(angles(n)):
                b=a+layer*.39+step*.036
                tip = (1 if j%2==0 else -.26)
                ext = (1 + .061*tip) if step in (1,2,3) else 1
                t = z+rise-.094*tip*(1-step*.19)+.021*cos(3*b)
                loop.append((r*rad*cos(b)*ext, r*rad*sin(b)*ext, t))
            rings.append(loop)
        darks=["08684E","0A795B","08634D","0F805C"]
        mids=["1B986F","05A174","05835B","18AC72"]
        hull("Spruce • bough %02d"%(layer+1),rings,
             [PINE,["2AB184","17A574",JADE,"13BE84"]*(n//4)+[MINT,JADE],
              [mids[j%4] for j in range(n)],[darks[j%4] for j in range(n)],PINE])
    # Garland hugs a varying radius. Alternate ornament depths and colours.
    def position(t):
        a=t*tau*3.62+.65
        z=.624+t*1.68+.055*sin(3*a)
        r=1.091-.35*z+.024*cos((z-.6)*tau/.389)
        return V((r*cos(a),r*sin(a),z))
    cord("Spiral • gold braid",[position(i/83) for i in range(84)],.021,GOLD,4)
    for i in range(27):
        p=position((i+.26)/27)
        x,y,z=p
        s=.071 if i%2==1 else .054
        pearl("Filigree ornament",(x*1.015,y*1.015,z-.06),s,[PINK,RED,LIGHT,BLUE,SNOW,GOLD][i%6],6,4)
    for i in range(19):
        x,y,z=position((i+.34)/19)
        pearl("Fairy light",(x,y,z+.046),.027,LIGHT,5,3)
    revolve("Star socket",(0,0,2.57),[(0,.061),(.185,.033)],GOLD,8)
    star("Tree • five-point star",(0,0,2.878),.266,5,.49)


def box(name,p,dim,color,bevel=.012):
    x,y,z=p
    a,b,c=dim
    return hull(name,[[(x+sx*a*.5,y+sy*b*.5,z+sz*c*.5) for sx,sy in ((1,1),(-1,1),(-1,-1),(1,-1))]
                      for sz in (-1,1)],color,bevel=bevel)


def gifts():
    for i, (p,dim,twist,base,lit,band,shade,trim) in enumerate([
            ((-.386,.28,0),(.772,.696,.82),-.13,COBALT,BLUE,GOLD,BRASS,LIGHT),
            ((.405,.107,0),(.562,.614,.473),-.26,RED,PINK,SNOW,"D2DCEB",LIGHT),
            ((-.172,-.526,0),(.495,.486,.417),.2,GREEN,JADE,RED,WINE,PINK)]):
        start = len(collection.objects)
        x,y,z=dim
        h=z-.099
        box("Parcel • base",(0,0,h*.5),(x,y,h),base,.024)
        box("Parcel • lid",(0,0,h+.047),(x+.035,y+.035,.119),lit,.02)
        for j in [-1,1]:
            box("Ribbon • warp",(0,j*y*.5,h*.5),(.121,.016,h),band,.003)
            box("Ribbon • weft",(j*x*.5,0,h*.5),(.016,.121,h),band,.003)
        box("Parcel • satin band",(0,0,z-.04),(x+.042,.123,.123),band,.006)
        box("Parcel • wrap",(0,0,z-.038),(.123,y+.044,.127),band,.006)
        ribbon("Gift bow",(0,0,z+.127),x*1.17,band,shade,trim)
        for o in list(collection.objects)[start:]:
            o.matrix_world=Matrix.Translation(p)@Matrix.Rotation(twist,4,"Z")


def export():
    depsgraph=bpy.context.evaluated_depsgraph_get()
    report = {}
    data = []
    for name in KINDS:
        vertices,faces,palette=[],[],[]
        for source in bpy.data.collections[name].objects:
            if source.type!='MESH': continue
            o=source.evaluated_get(depsgraph)
            mesh=o.to_mesh()
            mesh.calc_loop_triangles()
            offset=len(vertices)
            for v in mesh.vertices:
                x,y,z=o.matrix_world @ v.co
                vertices.append(V((-x,z,y)))
            for tri in mesh.loop_triangles:
                tone=mesh.materials[tri.material_index].name[:6]
                if tone not in palette:
                    palette.append(tone)
                color=palette.index(tone)+(0 if mesh.polygons[tri.polygon_index].use_smooth else 128)
                faces.append([offset+i for i in tri.vertices]+[color])
            o.to_mesh_clear()
        lo=V([min(v[i] for v in vertices) for i in range(3)])
        hi=V([max(v[i] for v in vertices) for i in range(3)])
        span=hi-lo
        center=(hi+lo)*.5
        pts=[tuple(round((v[i]-center[i])*16384/span.y) for i in range(3)) for v in vertices]
        idx,used=[],set()
        for a,b,c,k in faces:
            if (V(pts[b])-V(pts[a])).cross(V(pts[c])-V(pts[a])).length < .001:
                continue
            idx.append((a,b,c,k))
            used.update((a,b,c))
        # Position-only quantization. Shared normals are calculated in Studio.
        assert len(used)==len(pts) and len(palette)<128
        raw = b''.join(struct.pack("<hhh",*p) for p in pts)+b''.join(struct.pack("<HHHB",*f) for f in idx)
        b64 = base64.b64encode(raw).decode("ascii")
        chunks=[b64[i:i+2500] for i in range(0,len(b64),2500)]
        blocks=',\n'.join('    "'+c+'"' for c in chunks)
        data.append(f'  {name} = {{count={len(pts)}, colors={{'+','.join('"'+tone+'"' for tone in palette)+'},\n'
            '   bytes=table.concat({\n'+blocks+'\n   })},\n')
        report[name]=dict(triangles=len(idx), vertices=len(pts), colors=len(palette),
                          size=[round(k/span.y,4) for k in span],encodedBytes=len(b64))
    header = "-- Generated from art/lobby-arena/build.py. Signed 16-bit XYZ, then 3x u16 + flat/palette byte.\nreturn {\n"
    src = header+''.join(data)+'}\n'
    assert len(src)<165000, "Reduce triangle count before embedding."
    (SOURCE/'ArenaSculpturesData.lua').write_text(src)
    print(json.dumps(report,indent=2))
    (ROOT/'dimensions.json').write_text(json.dumps(report,indent=2)+'\n')


def preview():
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=6
    scene.cycles.use_denoising=True
    scene.render.resolution_x=1500
    scene.render.resolution_y=780
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    scene.render.filepath=str(ROOT/'Lineup.png')
    scene.view_settings.view_transform="Khronos PBR Neutral"
    scene.world=bpy.data.worlds.new("Soft daylight")
    scene.world.color=(.43,.51,.7)
    def look(o,p):
        o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
    for x,y,z,power,col,size in [(-4,-5,6,680,(1,.88,.71),5),(4,-2,4,250,(.69,.89,1),4)]:
        data=bpy.data.lights.new("Key","AREA")
        data.energy, data.size, data.color=power,size,col
        o=bpy.data.objects.new("Key",data)
        collection.objects.link(o)
        o.location=(x,y,z)
        look(o,(0,0,1.3))
    b=box("Display wall",(0,1.48,2),(14,.19,7),INK)
    b=box("Ground",(0,0,-.12),(14,8,.24),NAVY)
    cam=bpy.data.cameras.new("Lineup")
    c=bpy.data.objects.new("Lineup",cam)
    collection.objects.link(c)
    cam.type='ORTHO'
    cam.ortho_scale=8.24
    c.location=(1,-17,4.68)
    look(c,(0,0,1.52))
    scene.camera=c
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"ArenaSculptures.blend"),compress=True)
    bpy.ops.render.render(write_still=True)


if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name,fun,pos in zip(KINDS,(emblem,wreath,tree,gifts),[(-2.296,.909,.854),(.39,.978,1.747),(2.668,0,0),(-.182,-.396,0)]):
        collection=bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(collection)
        fun()
        for o in collection.objects:
            o.location+=V(pos)
    bpy.context.view_layer.update()
    export()
    collection=bpy.data.collections.new("Studio")
    bpy.context.scene.collection.children.link(collection)
    preview()

