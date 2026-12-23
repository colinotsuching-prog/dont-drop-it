"""Original, non-colliding Blender wall dressing for the four existing arenas.
Run in background Blender. Base scenes/collision exports are never rewritten.
"""
import bpy, bmesh, math, json, random
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art/wall-details';OUT.mkdir(parents=True,exist_ok=True)
DATA=ROOT/'src/server/WallDetailData';DATA.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
random.seed(711)
palette={
 'Oak':'B89A6F','Walnut':'675042','Trim':'DFE0CF','Sage':'AEBFB0','Cork':'A18A64',
 'Paper':'F4EBD6','Ink':'354B52','Teal':'4B887D','Coral':'CF7E65','Gold':'DFB95F',
 'Blue':'5987A5','Leaf':'708D65','Linen':'CEC8B8','Navy':'244968','Metal':'76848A',
 'BrickA':'D1CDBD','BrickB':'D6D3C5','BrickC':'C8C7BA','Mortar':'AAAFA7',
 'TileA':'DDE2CC','TileB':'E9E8D6','TileC':'C8D5BD','Orange':'D9954D','Red':'BA594A'}
materials={}
def linear(x):return x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4
for name,hexcolor in palette.items():
 rgb=[int(hexcolor[i:i+2],16)/255 for i in (0,2,4)]
 mat=bpy.data.materials.new('WD_'+name);mat.diffuse_color=(*rgb,1);mat.use_nodes=True
 p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*map(linear,rgb),1);p.inputs['Roughness'].default_value=.72
 # Editable source retains subtle real material grain. Runtime uses native
 # plaster/wood/fabric/stone texture families over these same authored colors.
 if name in ('Oak','Walnut','Cork','Linen','BrickA','BrickB','BrickC'):
  nodes=mat.node_tree.nodes;links=mat.node_tree.links;noise=nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=24 if name.startswith('Brick')else 45
  bump=nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.16;bump.inputs['Distance'].default_value=.035
  links.new(noise.outputs['Fac'],bump.inputs['Height']);links.new(bump.outputs['Normal'],p.inputs['Normal'])
 if name=='Metal':p.inputs['Metallic'].default_value=.65;p.inputs['Roughness'].default_value=.3
 materials[name]=mat

collections={};current=None;objects=[]
def coord(p):return (p[0],-p[2],p[1])
def mesh(name,verts,faces,mat,bevel=0):
 me=bpy.data.meshes.new(name);me.from_pydata([coord(p)for p in verts],[],faces);me.update()
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(me);bm.free()
 ob=bpy.data.objects.new(name,me);collections[current].objects.link(ob);me.materials.append(materials[mat]);objects.append(ob)
 if bevel:
  mod=ob.modifiers.new('Small rounded edges','BEVEL');mod.width=bevel;mod.segments=2
  ob.modifiers.new('Weighted surface normals','WEIGHTED_NORMAL')
 return ob
class Wall:
 def __init__(self,p,u,n):self.p=Vector(p);self.u=Vector(u);self.n=Vector(n)
 def point(self,u,y,d):return self.p+self.u*u+Vector((0,y,0))+self.n*d
 def box(self,name,u,y,d,w,h,depth,mat,bevel=0):
  verts=[self.point(u+sx*w/2,y+sy*h/2,d+sz*depth/2)for sx,sy,sz in [(-1,-1,-1),(-1,-1,1),(-1,1,-1),(-1,1,1),(1,-1,-1),(1,-1,1),(1,1,-1),(1,1,1)]]
  return mesh(name,verts,[(0,4,6,2),(1,3,7,5),(0,1,5,4),(2,6,7,3),(0,2,3,1),(4,5,7,6)],mat,bevel)
 def shape(self,name,points,d,mat):
  # Thin relief remains visible from both sides; no flat backface surprises.
  count=len(points);verts=[self.point(u,y,dep)for dep in (d-.018,d+.018)for u,y in points]
  return mesh(name,verts,[tuple(range(count-1,-1,-1)),tuple(range(count,count*2))]+[(i,(i+1)%count,(i+1)%count+count,i+count)for i in range(count)],mat)
 def ellipse(self,name,u,y,rx,ry,d,mat):return self.shape(name,[(u+math.cos(i*math.tau/32)*rx,y+math.sin(i*math.tau/32)*ry)for i in range(32)],d,mat)
 def frame(self,name,u,y,w,h,d,mat='Oak',width=.15):
  for x in(-w/2,w/2):self.box(name+' side',u+x,y,d,width,h+.15,.16,mat,.025)
  for yy in(-h/2,h/2):self.box(name+' rail',u,y+yy,d,w,width,.16,mat,.025)
 def star(self,u,y,r,d,mat):
  return self.shape('Inset star',[(u+math.sin(i*math.pi/5)*(r if i%2==0 else r*.43),y+math.cos(i*math.pi/5)*(r if i%2==0 else r*.43))for i in range(10)],d,mat)

def start(name):
 global current,objects
 current=name;objects=[];c=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(c);collections[name]=c
def paneling(wall,left,right,height=3.7,mat='Sage'):
 wall.box('Painted wall dado',(left+right)/2,(height+.65)/2,.07,right-left,height-.65,.10,mat)
 for y in(.7,height):wall.box('Dado cap molding',(left+right)/2,y,.17,right-left,.18,.21,'Trim',.025)
 for u in range(math.ceil(left+2),int(right),5):wall.box('Dado stile',u,(height+.7)/2,.16,.12,height-.7,.13,'Trim',.015)
def landscape(wall,u,y,w,h,d):
 wall.box('Mounted art canvas',u,y,d,w,h,.06,'Paper');wall.frame('Oak picture frame',u,y,w,h,d+.06)
 wall.ellipse('Painted warm sun',u+w*.21,y+h*.19,w*.12,w*.12,d+.05,'Gold')
 wall.shape('Distant blue hills',[(u-w*.45,y-h*.25),(u-w*.45,y-h*.05),(u-w*.15,y+h*.12),(u+w*.02,y-h*.05),(u+w*.25,y+h*.08),(u+w*.45,y-h*.08),(u+w*.45,y-h*.25)],d+.08,'Blue')
 wall.shape('Botanical foreground',[(u-w*.45,y-h*.4),(u-w*.45,y-h*.16),(u-w*.18,y-h*.02),(u+w*.1,y-h*.2),(u+w*.45,y-h*.09),(u+w*.45,y-h*.4)],d+.12,'Teal')
def botanical(wall,u,y,d,scale=1):
 wall.box('Botanical stem',u,y,d,.065*scale,2.6*scale,.05,'Ink')
 for i in range(4):
  yy=y+(i-.9)*.55*scale;side=1 if i%2 else -1
  wall.shape('Botanical leaf',[(u,yy),(u+side*.8*scale,yy+.05*scale),(u+side*.9*scale,yy+.6*scale),(u+side*.24*scale,yy+.45*scale)],d+.035,'Leaf')

start('Classroom')
front=Wall((0,0,-41.65),(1,0,0),(0,0,1));back=Wall((0,0,41.65),(-1,0,0),(0,0,-1));left=Wall((-35.65,0,0),(0,0,-1),(1,0,0))
paneling(front,-35,35);paneling(back,-18,27)
for w,length in((front,71),(back,71),(left,82)):
 w.box('Upper picture rail',0,17.2,.08,length,.13,.13,'Trim',.02)
# Cork backing fits behind the existing blank rear papers; all art is wordless.
back.box('Warm cork display backing',-5,10,.26,27.6,8.6,.08,'Cork')
back.frame('Class project display frame',-5,10,28,9,.34,'Oak',.22)
for u in(3,-5,-13):
 for dx in(-2.6,2.6):back.ellipse('Colored drawing pin',u+dx,10.85,.10,.10,.44,'Coral'if u==3 else 'Gold')
botanical(back,3,8.5,.45,1.05)
back.ellipse('Planet illustration',-5,8.8,1.2,1.2,.45,'Blue')
back.shape('Planet orbital band',[(-7.25,8.4),(-3.2,9.5),(-2.9,9.15),(-7.1,8.05)],.50,'Gold')
for u,y in((-7,10),(-3.2,7.4),(-6.8,7.1)):back.star(u,y,.19,.49,'Teal')
landscape(back,-13,8.8,5.25,4.1,.45)
# Subtle wood framing finishes the existing left-wall student gallery.
for z in range(-30,32,7):
 for y in(7.2,10.3):left.frame('Student artwork wood border',-z,y,4.85,2.85,.25,'Oak',.075)
for x in(-25,25):
 front.frame('Bulletin surround',x,9.5,8.5,9.8,.40,'Oak',.16)
 for row in range(3):
  for col in range(2):
   u=x-2+col*4;y=6.7+row*2.65
   if row==0:front.ellipse('Paper sun illustration',u,y,.58,.58,.56,'Gold')
   elif row==1:front.star(u,y,.7,.56,'Blue')
   else:botanical(front,u,y,.56,.45)

start('LivingRoom')
right=Wall((39.5,0,0),(0,0,1),(-1,0,0));front=Wall((0,0,39.5),(-1,0,0),(0,0,-1));upper=Wall((0,0,-26.42),(1,0,0),(0,0,1))
paneling(right,-18,39,5.2,'Linen');paneling(front,-39,39,5.2,'Linen')
right.box('Walnut acoustic feature backing',8,14,.10,23,16,.12,'Walnut')
for i in range(47):right.box('Individual oak feature slat',-3.5+i*.5,14,.23,.22,16,.22,'Oak',.025)
landscape(right,8,14,13,8,.45)
for u in(-13,0,13):landscape(front,u,11,8.5,10,.18)
for u in(-23,23):
 front.box('Brass wall sconce mount',u,11,.13,.55,3.5,.17,'Metal',.04)
 front.box('Linen sconce shade',u,11.4,.4,1.25,2.9,.55,'Paper',.11)
 front.box('Sconce warm lower lip',u,9.92,.41,1.15,.09,.48,'Gold',.02)
for u in(-6,6,18,30):
 upper.frame('Upper loft wall molding',u,23,9,9,.10,'Trim',.13)

start('Supermarket')
rear=Wall((0,0,-41.7),(1,0,0),(0,0,1));right=Wall((43.7,0,0),(0,0,1),(-1,0,0))
# Small glazed tiles above refrigerated displays, visible between timber graphics.
for wall,lo,hi in((rear,-42,42),(right,-35,21)):
 for row in range(5):
  yy=10.8+row*1.32
  for col in range(int((hi-lo)/2.65)):
   u=lo+1.32+col*2.65
   wall.box('Glazed produce wall tile',u,yy,.08,2.60,1.27,.09,random.choice(['TileA','TileA','TileB','TileC']))
 for yy in(10.08,17.0):wall.box('Tile border trim',(lo+hi)/2,yy,.16,hi-lo,.15,.14,'Oak',.02)
def fruit_picture(wall,u,y,kind):
 wall.box('Produce graphic backing',u,y,.28,8.2,5.6,.15,'Paper',.04);wall.frame('Produce graphic oak frame',u,y,8.3,5.7,.40,'Walnut',.18)
 if kind=='Citrus':
  for dx,dy,r in((-1.2,0,1.35),(1.35,-.35,1.1)):
   wall.ellipse('Orange peel relief',u+dx,y+dy,r,r,.44,'Orange');wall.ellipse('Citrus pith',u+dx,y+dy,r*.86,r*.86,.48,'Paper')
   for i in range(8):
    a=i*math.tau/8+.08;b=(i+1)*math.tau/8-.08
    wall.shape('Citrus segment',[(u+dx+math.cos(a)*.12,y+dy+math.sin(a)*.12),(u+dx+math.cos(a)*r*.77,y+dy+math.sin(a)*r*.77),(u+dx+math.cos(b)*r*.77,y+dy+math.sin(b)*r*.77)],.52,'Orange')
 elif kind=='Apples':
  for dx,col in((-1.3,'Red'),(1.25,'Leaf')):
   wall.ellipse('Apple rounded silhouette',u+dx,y-.1,1.15,1.3,.44,col);wall.box('Apple stalk',u+dx,y+1.25,.46,.12,.5,.08,'Walnut')
   wall.shape('Apple leaf',[(u+dx,y+1.3),(u+dx+.8,y+1.9),(u+dx+1.2,y+1.5),(u+dx+.35,y+1.2)],.48,'Leaf')
 else:
  for dx in(-2,0,2):botanical(wall,u+dx,y-.1,.46,1.05)
for u,kind in((-17,'Citrus'),(3,'Apples'),(23,'Botanical')):fruit_picture(rear,u,13.5,kind)
for u,kind in((-24,'Apples'),(-7,'Citrus'),(10,'Botanical')):fruit_picture(right,u,13.5,kind)

start('Gym')
north=Wall((0,0,-49.7),(1,0,0),(0,0,1));south=Wall((0,0,49.7),(-1,0,0),(0,0,-1))
west=Wall((-55.7,0,0),(0,0,-1),(1,0,0));east=Wall((55.7,0,0),(0,0,1),(-1,0,0))
for wall,width,sidewall in((north,110,False),(south,110,False),(west,98,True),(east,98,True)):
 # Shallow staggered concrete blocks add actual joint relief, not dark lines.
 for row in range(9):
  y=13.0+row*1.65
  for col in range(int(width/5.5)+1):
   u=-width/2+col*5.5+(2.75 if row%2 else 0);lo=max(-width/2,u-2.75);hi=min(width/2,u+2.75)
   if hi-lo<.2:continue
   if sidewall and y>22.8:continue # leave clerestory glazing unobstructed
   wall.box('Painted concrete block',(lo+hi)/2,y,.055,hi-lo-.045,1.60,.08,random.choice(['BrickA','BrickB','BrickB','BrickC']))
 for u in(-45,-35,35,45)if not sidewall else(-45,45):
  wall.box('Acoustic panel backing',u,17.7,.19,4.2,8.2,.22,'Ink',.05)
  wall.box('Fabric acoustic panel',u,17.7,.34,3.85,7.85,.20,'Navy',.08)
  for yy in(14.8,16.3,17.8,19.3,20.8):wall.box('Acoustic panel seam',u,yy,.46,3.75,.045,.025,'Blue')
for u in(-21,-7,7,21):
 south.box('Banner hanging rail',u,24.2,.28,5.8,.17,.20,'Metal',.03)
 south.shape('School pennant',[(u-2.65,24),(u+2.65,24),(u+2.65,17.2),(u,15.8),(u-2.65,17.2)],.30,'Navy')
 south.shape('Pennant inner border',[(u-2.3,23.5),(u+2.3,23.5),(u+2.3,17.4),(u,16.2),(u-2.3,17.4)],.34,'Paper')
 south.shape('Pennant inset',[(u-2.1,23.3),(u+2.1,23.3),(u+2.1,17.55),(u,16.5),(u-2.1,17.55)],.38,'Navy')
 south.star(u,20.4,1.45,.43,'Gold')
 south.box('Pennant stripe',u,18.4,.44,2.5,.18,.045,'Paper')

# Keep editable objects in four separate collections; only export temporary copies.
manifest={'source':'Original Blender geometry; no external assets','blender':'Wall-Details.blend','collision_changes':False,'classroom_text':False,'maps':{}}
for name,collection in collections.items():
 batches={}
 for ob in list(collection.objects):
  bpy.context.view_layer.objects.active=ob;ob.select_set(True)
  for mod in list(ob.modifiers):bpy.ops.object.modifier_apply(modifier=mod.name)
  ob.select_set(False);batches.setdefault(ob.data.materials[0].name,[]).append(ob)
 exported=[]
 for mat,parts in batches.items():
  bpy.ops.object.select_all(action='DESELECT');copies=[]
  for ob in parts:
   cp=ob.copy();cp.data=ob.data.copy();bpy.context.scene.collection.objects.link(cp);cp.select_set(True);copies.append(cp)
  bpy.context.view_layer.objects.active=copies[0];bpy.ops.object.join();cp=bpy.context.object;cp.name=name+'Wall_'+mat;exported.append(cp)
 bpy.ops.object.select_all(action='DESELECT')
 for ob in exported:ob.select_set(True)
 bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'Walls.glb')),export_format='GLB',use_selection=True,export_apply=True)
 bpy.ops.export_scene.fbx(filepath=str(OUT/(name+'Walls.fbx')),use_selection=True,object_types={'MESH'},apply_unit_scale=True,axis_forward='-Z',axis_up='Y',bake_anim=False)
 rows=[];geometry=[]
 for ob in exported:
  me=ob.data;me.calc_loop_triangles();verts=[];faces=[];points=[];normals=[]
  for tri in me.loop_triangles:
   for li in tri.loops:
    vertex=ob.matrix_world@me.vertices[me.loops[li].vertex_index].co
    normal=(ob.matrix_world.to_3x3()@me.corner_normals[li].vector).normalized()
    points.append((vertex.x,vertex.z,-vertex.y));normals.append((normal.x,normal.z,-normal.y))
  center=[(min(v[i]for v in points)+max(v[i]for v in points))/2 for i in range(3)]
  for point,normal in zip(points,normals):verts.extend([round(point[i]-center[i],4)for i in range(3)]+[round(x,5)for x in normal]);faces.append(len(faces)+1)
  mat=ob.data.materials[0];geometry.append({'Name':ob.name,'Center':center,'Color':list(mat.diffuse_color)[:3],'Material':mat.name,'Vertices':verts,'Faces':faces})
  assert len(me.loop_triangles)<20000,(name,ob.name,len(me.loop_triangles))
  rows.append({'name':ob.name,'triangles':len(me.loop_triangles),'material':mat.name})
 raw=json.dumps(geometry,separators=(',',':'));folder=DATA/name;folder.mkdir(exist_ok=True)
 for old in folder.glob('Chunk*.lua'):old.unlink()
 chunks=[]
 for i,startoffset in enumerate(range(0,len(raw),60000),1):
  key=f'Chunk{i:03d}';(folder/(key+'.lua')).write_text('return [==['+raw[startoffset:startoffset+60000]+']==]\n');chunks.append('require(script.'+key+')')
 (folder/'init.lua').write_text('return game:GetService("HttpService"):JSONDecode(table.concat({'+','.join(chunks)+'}))\n')
 manifest['maps'][name]={'meshes':rows,'mesh_count':len(rows),'triangles':sum(row['triangles']for row in rows),'source_objects':len(collection.objects),'data_bytes':len(raw),'fbx':name+'Walls.fbx','glb':name+'Walls.glb'}
 for ob in exported:bpy.data.objects.remove(ob,do_unlink=True)
 print('WALL DETAILS',name,len(rows),manifest['maps'][name]['triangles'],flush=True)
for name,collection in collections.items():collection.hide_render=name!='Classroom';collection.hide_viewport=name!='Classroom'
bpy.context.scene.unit_settings.system='NONE'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Wall-Details.blend'))
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
print('Wall detail asset library complete',flush=True)
