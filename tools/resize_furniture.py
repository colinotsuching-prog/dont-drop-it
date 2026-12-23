"""Update the original scene authoring to a 5.6-stud avatar reference."""
from pathlib import Path
p=Path(__file__).with_name('build_art.py');s=p.read_text()
if 'def resize_group(' not in s:
 s=s.replace('def chair(x,z):','''def resize_group(first_object,first_collider,origin,factor):
 from mathutils import Matrix
 center=Vector(v(origin));transform=Matrix.Translation(center) @ Matrix.Scale(factor,4) @ Matrix.Translation(-center)
 for obj in objects[first_object:]:obj.matrix_world=transform @ obj.matrix_world
 for collider in colliders[first_collider:]:
  collider['p']=[origin[i]+(collider['p'][i]-origin[i])*factor for i in range(3)]
  collider['s']=[x*factor for x in collider['s']]

def chair(x,z):''')
 s=s.replace("for side in (-1,1):tube('Rear chair leg'", "for side in (-1,1):tube('Rear chair leg'")
 s=s.replace("def desk(x,z,i):\n", "def desk(x,z,i):\n first_object,first_collider=len(objects),len(colliders)\n")
 s=s.replace("for dz in (-2.5,2.5):box('Rubber desk foot',(x+dx,.25,z+dz),(.75,.5,.75),'navy',.1)","for dz in (-2.5,2.5):\n   box('Rubber desk foot',(x+dx,.25,z+dz),(.75,.5,.75),'navy',.1)\n   colliders.append({'name':'Desk leg','p':[x+dx,3.4,z+dz],'s':[.5,6.8,.5],'yaw':0,'floor':False})")
 s=s.replace("def shelf(x,z,w=15):", " resize_group(first_object,first_collider,(x,0,z),.42)\n\ndef shelf(x,z,w=15):\n first_object,first_collider=len(objects),len(colliders)")
 s=s.replace("def room(name,", " resize_group(first_object,first_collider,(x,0,z),.5)\n\ndef room(name,")
 s=s.replace("for x in (-32,32):\n for zi,z in enumerate((-14,13)):desk(x,z,zi+(x>0))", "for x in (-34,-17,17,34):\n for zi,z in enumerate((-18,0,18)):desk(x,z,zi+(x>0))")
 s=s.replace("box('Teacher desk top'", "teacher_start=(len(objects),len(colliders))\nbox('Teacher desk top'",1)
 s=s.replace("book(5,7.6,-35,4)\nshelf", "book(5,7.6,-35,4)\nresize_group(*teacher_start,(0,0,-35),.42)\nshelf")
 s=s.replace("for x in (-34,34):\n box('Sofa base'", "for x in (-34,34):\n furniture_start=(len(objects),len(colliders))\n box('Sofa base'")
 s=s.replace("box('Living rug'", " resize_group(*furniture_start,(x,0,3),.42)\nbox('Living rug'",1)
 s=s.replace("box('Coffee table'", "coffee_start=(len(objects),len(colliders))\nbox('Coffee table'",1)
 s=s.replace("box('TV cabinet'", "resize_group(*coffee_start,(0,0,0),.5)\nbox('TV cabinet'",1)
 s=s.replace(" box('Checkout body'", " checkout_start=(len(objects),len(colliders))\n box('Checkout body'",1)
 s=s.replace("plant(-52,37,1.5);plant(52,37,1.5)", " resize_group(*checkout_start,(x,0,-38),.5)\nplant(-52,37,1.5);plant(52,37,1.5)")
 s=s.replace("  box('Prep island'", "  prep_start=(len(objects),len(colliders))\n  box('Prep island'",1)
 s=s.replace("for x in (-33,-11,11,33):", "  resize_group(*prep_start,(x,0,z),.4)\nfor x in (-33,-11,11,33):\n cooker_start=(len(objects),len(colliders))")
 s=s.replace("shelf(0,46,26);export('Kitchen')", " resize_group(*cooker_start,(x,0,-42),.36)\nshelf(0,46,26);export('Kitchen')")
 p.write_text(s)
print('Furniture authoring updated')
