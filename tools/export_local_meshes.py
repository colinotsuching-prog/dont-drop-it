"""Convert original Blender GLBs to embedded geometry for an entirely local Studio build.
No cloud uploads or external asset IDs. Live publication can replace this authoring fallback.
"""
import json,struct,math,re,os
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'src/server/MeshData';OUT.mkdir(exist_ok=True)
def mm(a,b):return [[sum(a[i][k]*b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]
I=[[1,0,0,0],[0,1,0,0],[0,0,1,0],[0,0,0,1]]
def matrix(n):
 if 'matrix' in n:return [[n['matrix'][j*4+i] for j in range(4)] for i in range(4)]
 x,y,z,w=n.get('rotation',[0,0,0,1]);s=n.get('scale',[1,1,1]);t=n.get('translation',[0,0,0])
 a=[[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w,t[0]],[2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w,t[1]],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y,t[2]],[0,0,0,1]]
 for i in range(3):
  for j in range(3):a[i][j]*=s[j]
 return a
def transform(m,v,w=1):return [sum(m[i][j]*v[j] for j in range(3))+m[i][3]*w for i in range(3)]
def srgb(c):return c*12.92 if c<=.0031308 else 1.055*c**(1/2.4)-.055
active_names=re.findall(r'"([^"]+)"',re.search(r'MapNames\s*=\s*\{([^}]+)\}',(ROOT/'src/shared/Config.lua').read_text()).group(1))
active_keys={name.replace(' ','') for name in active_names}|{'Lobby','Balloon'}
for path in (ROOT/'art').glob('*.glb'):
 if path.stem not in active_keys:continue
 if os.environ.get('DONTDROP_MESH_ONLY')and path.stem!=os.environ['DONTDROP_MESH_ONLY']:continue
 raw=path.read_bytes();offset=12;doc=None;binary=None
 while offset<len(raw):
  length,typ=struct.unpack_from('<II',raw,offset);chunk=raw[offset+8:offset+8+length];offset+=8+length
  if typ==0x4e4f534a:doc=json.loads(chunk)
  elif typ==0x004e4942:binary=chunk
 def access(index):
  a=doc['accessors'][index];b=doc['bufferViews'][a['bufferView']];start=b.get('byteOffset',0)+a.get('byteOffset',0)
  fmt={5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']];n={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1}[a['type']];size=struct.calcsize('<'+fmt*n);stride=b.get('byteStride',size)
  return [struct.unpack_from('<'+fmt*n,binary,start+i*stride) for i in range(a['count'])]
 parts=[]
 def visit(idx,parent):
  node=doc['nodes'][idx];world=mm(parent,matrix(node))
  if 'mesh' in node:
   mesh=doc['meshes'][node['mesh']]
   for prim in mesh['primitives']:
    vertices=[transform(world,v) for v in access(prim['attributes']['POSITION'])];normals=[transform(world,v,0) for v in access(prim['attributes']['NORMAL'])]
    faces=[i[0]+1 for i in access(prim['indices'])]
    low=[min(v[i] for v in vertices) for i in range(3)];high=[max(v[i] for v in vertices) for i in range(3)];center=[(a+b)/2 for a,b in zip(low,high)]
    points=[]
    for p,n in zip(vertices,normals):
     mag=math.sqrt(sum(x*x for x in n));points.extend([round(p[i]-center[i],4) for i in range(3)]+[round(x/mag,5) for x in n])
    mat=doc['materials'][prim.get('material',0)];color=mat.get('pbrMetallicRoughness',{}).get('baseColorFactor',[.8,.8,.8,1])
    parts.append({'Name':node.get('name',mesh['name']),'Center':[round(v,4) for v in center],'Color':[round(srgb(c),5) for c in color[:3]],'Material':mat.get('name','cream'),'Vertices':points,'Faces':faces})
  for child in node.get('children',[]):visit(child,world)
 for node in doc['scenes'][doc.get('scene',0)]['nodes']:visit(node,I)
 data=json.dumps(parts,separators=(',',':'));(OUT/(path.stem+'.lua')).write_text('return game:GetService("HttpService"):JSONDecode([==['+data+']==])\n')
 print(path.stem,len(parts),sum(len(p['Faces'])//3 for p in parts),len(data))
