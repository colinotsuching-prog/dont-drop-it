"""Arrange a render-only contact sheet and make the editable Blender source easy to inspect."""
import bpy,math
from pathlib import Path
from mathutils import Vector,Quaternion
root=Path(__file__).resolve().parents[1];base=root/'art/vfx'
bpy.ops.wm.open_mainfile(filepath=str(base/'blender/Arcade-VFX-Library.blend'))
names=['WindRibbon','EnergyTendril','CurvedStreak','PressureWave','ImpactPetal','SpiralAura'];collection=bpy.data.collections.get('VFX meshes')or bpy.data.collections.new('VFX meshes')
if collection.name not in bpy.context.scene.collection.children:bpy.context.scene.collection.children.link(collection)
for name in names:
 o=bpy.data.objects[name]
 for c in list(o.users_collection):c.objects.unlink(o)
 collection.objects.link(o);o.hide_viewport=name!='WindRibbon';o.hide_render=True;o.select_set(False)
o=bpy.data.objects['WindRibbon'];o.select_set(True);bpy.context.view_layer.objects.active=o
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_distance=9;area.spaces.active.region_3d.view_location=Vector((0,0,0));area.spaces.active.region_3d.view_rotation=Quaternion((1,0,0,0));area.spaces.active.shading.type='MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(base/'blender/Arcade-VFX-Library.blend'))
scene=bpy.context.scene
for i,name in enumerate(names):
 source=bpy.data.objects[name];o=source.copy();o.data=source.data.copy();scene.collection.objects.link(o);o.hide_viewport=False;o.hide_render=False
 o.location=((i%3-1)*7,(.5-i//3)*7,0)
 mat=bpy.data.materials.new('Preview '+name);mat.diffuse_color=([.22,.65,.84,1]if i%2==0 else[.77,.3,.54,1]);mat.use_nodes=True;p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=mat.diffuse_color;p.inputs['Metallic'].default_value=.15;p.inputs['Roughness'].default_value=.3;o.data.materials.clear();o.data.materials.append(mat)
 text=bpy.data.curves.new(name+' caption','FONT');text.body=name;text.align_x='CENTER';text.size=.36;label=bpy.data.objects.new(name+' caption',text);scene.collection.objects.link(label);label.location=(o.location.x,o.location.y-3.1,.05)
cam=scene.camera;cam.location=(0,-5,26);cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=23
scene.render.resolution_x=1280;scene.render.resolution_y=850;scene.render.resolution_percentage=100;scene.render.film_transparent=False;scene.world.color=(.035,.045,.065)
for o in scene.objects:
 if o.type=='LIGHT':o.location=Vector((3,-4,14));o.data.energy=1800;o.data.size=14
scene.render.filepath=str(base/'previews/mesh-library.png');bpy.ops.render.render(write_still=True)
print('Source organized; mesh preview rendered')
