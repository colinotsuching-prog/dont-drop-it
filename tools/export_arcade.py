"""Bake evaluated Blender lobby and room trim into compact, per-colour Luau mesh streams.
Each vertex has signed fixed-point XYZ and a signed normalized split normal.
Original scene geometry already lives in MeshData and WallDetailData.
"""
import sys
import bpy,base64,struct,hashlib,math,json
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
station='--station' in sys.argv
club='--club' in sys.argv
garden='--garden' in sys.argv
reference='--reference' in sys.argv
def channel(n):
    return max(0,min(255,round(255*(12.92*n if n<=.0031308 else 1.055*n**(1/2.4)-.055))))
def surface(mat,ob):
    if station:
        color=mat.name[:6]
        return bytes.fromhex(color),2 if color=="A9DEF5" else 3 if color in ("FFF2C1","C6E9F7") else 0
    if club:
        color=mat.name[:6]
        flag=3 if color in {'FFCE85','FFF0CD','ABDDFF','399AFF','FFE0AF','7BFFC4'} else 2 if color=='C4E5F7' else 4 if ob.name.startswith('Plank') else 1 if color=='62B3EC' else 0
        return bytes.fromhex(color),flag
    if not reference:
        rgb=bytes.fromhex(mat.name[:6])
        return rgb,(3 if mat.name=='9BE9FF' else int(ob.name.startswith('Cloud')))
    key=mat.name.lower()
    flag=2 if key.startswith('glass') else 3 if key.startswith('light') else 1 if key.startswith(('sky','cloud')) else 4 if key.startswith(('court','maple','floor','tile','parquet','oak')) else 0
    return bytes(channel(i) for i in mat.diffuse_color[:3]),flag
art=root/('art/station' if station else 'art/club' if club else 'art/garden' if garden else 'art/reference' if reference else 'art/arcade');output=root/'src/server/ArcadeMeshes'
output.mkdir(parents=True,exist_ok=True)
manifest={}
for key in (('AbilityPress',) if station else ('Club',) if club else ('Garden',) if garden else ('Gym','Supermarket','LivingRoom') if reference else ('BalloonPlaza','Gym','LivingRoom','Classroom','Supermarket')):
    source=art/((key if station or club or garden or reference or key=='BalloonPlaza' else 'trim/'+key)+'.blend')
    bpy.ops.wm.open_mainfile(filepath=str(source))
    deps=bpy.context.evaluated_depsgraph_get()
    batches={}
    for ob in sorted(bpy.context.scene.objects,key=lambda o:o.name):
        if ob.type not in ({'MESH','CURVE','FONT'} if reference else {'MESH','CURVE'}) or ob.get('native'):continue
        obj=ob.evaluated_get(deps)
        world=obj.matrix_world
        normal=world.to_3x3().inverted().transposed()
        mesh=obj.to_mesh();mesh.calc_loop_triangles()
        def roblox(v):return (v.x,v.z,-v.y)
        coords=[roblox(world@v.co) for v in mesh.vertices]
        normals=[tuple(round(a*127) for a in roblox((normal@v.vector).normalized())) for v in mesh.corner_normals]
        for tri in mesh.loop_triangles:
            mat=mesh.materials[tri.material_index]
            bucket=batches.setdefault(surface(mat,ob),[])
            if not bucket or len(bucket[-1][1])>=6200:bucket.append(({},[]))
            points,faces=bucket[-1]
            ii=[]
            for i,k in zip(tri.vertices,tri.loops):
                v=(coords[i],normals[k])
                ii.append(points.setdefault(v,len(points)))
            faces.append(ii[::-1] if world.is_negative else ii)
        obj.to_mesh_clear()
    data=bytearray();count=0;total=0;skipped=0
    for (color,sky),chunks in sorted(batches.items()):
        for points,faces in chunks:
            center=tuple((min(a)+max(a))*.5 for a in zip(*(v[0] for v in points)))
            scale=min(1024,math.floor(32760/max(abs(v[i]-center[i]) for v,n in points for i in range(3))))
            assert scale>=200
            q=[tuple(round((p[i]-center[i])*scale) for i in range(3)) for p,n in points]
            keep=[]
            for row in faces:
                a,b,c=[Vector(q[i]) for i in row]
                if (b-a).cross(c-a).length_squared>0:keep.append(row)
                else:skipped+=1
            if not keep:continue
            data+=struct.pack('<3sBHHHfff',color,int(sky),len(points),len(keep),scale,*center)
            for i,(_,n) in enumerate(points):data+=struct.pack('<hhhbbb',*q[i],*n)
            for f in keep:data+=struct.pack('<HHH',*f)
            total+=len(keep);count+=1
    encoded=base64.b64encode(data).decode()
    path=output/('Final'+key if reference else key);path.mkdir(exist_ok=True)
    names=[]
    for i,j in enumerate(range(0,len(encoded),85000)):
        name=f'Part{i+1:02}'
        (path/(name+'.lua')).write_text('return "'+encoded[j:j+85000]+'"\n');names.append(name)
    for old in path.glob('Part*.lua'):
        if old.stem not in names:old.unlink()
    (path/'init.lua').write_text('return game:GetService("EncodingService"):Base64Decode(buffer.fromstring(table.concat({'+','.join('require(script.'+n+')' for n in names)+'})))\n')
    manifest[key]={'source':str(source.relative_to(art)),'sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'bytes':len(data),'triangles':total,'removedDegenerates':skipped,'batches':count,'chunks':len(names)}
    print(key,manifest[key])
(art/'meshes.json').write_text(json.dumps(manifest,indent=2)+'\n')
