"""Detailed, text-free school supplies shared by full and incremental Blender builds.

Executed in the build_art helper namespace. Dimensions are Roblox studs.
"""
from mathutils import Matrix

PROP_PALETTE = {
    'pencil_wood': 'CFA976', 'pencil_graphite': '323B40',
    'pencil_eraser': 'DC9295', 'binder_lining': '35414A',
    'page_edge': 'D2CCB9',
}
for name, color in PROP_PALETTE.items():
    COLORS[name] = color
    c = [int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    mat = M.get(name) or bpy.data.materials.new(name)
    M[name] = mat
    mat.diffuse_color = (*c, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*[srgb(x) for x in c], 1)
    shader.inputs['Roughness'].default_value = .62

PROP_COUNTS = {'pencils': 0, 'closed_binders': 0, 'open_binders': 0}

def prop_frustum(name, a, b, r1, r2, material, sides=8):
    """A tapered primitive along an arbitrary Roblox-space segment."""
    av, bv = Vector(v(a)), Vector(v(b))
    delta = bv - av
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r2,
                                   depth=delta.length, location=(av + bv) / 2)
    obj = bpy.context.object
    obj.rotation_euler = delta.to_track_quat('Z', 'Y').to_euler()
    return finish(obj, name, material)

def school_pencil(a, b, color='yellow', radius=.047):
    """Eraser at a, graphite point at b; seven low-poly material sections."""
    av, bv = Vector(a), Vector(b)
    direction = bv - av
    def p(t): return tuple(av + direction * t)
    prop_frustum('Supply pencil eraser', p(0), p(.095), radius * .89, radius, 'pencil_eraser', 10)
    prop_frustum('Supply pencil ferrule', p(.095), p(.18), radius * 1.06, radius * 1.06, 'metal', 10)
    for lo in (.105, .155):
        prop_frustum('Supply pencil ferrule rib', p(lo), p(lo + .014), radius * 1.13, radius * 1.13, 'metal', 10)
    prop_frustum('Supply pencil hexagonal barrel', p(.18), p(.82), radius, radius, color, 6)
    prop_frustum('Supply pencil sharpened wood', p(.82), p(.965), radius, radius * .24, 'pencil_wood', 6)
    prop_frustum('Supply pencil graphite point', p(.965), p(1), radius * .24, .001, 'pencil_graphite', 6)
    PROP_COUNTS['pencils'] += 1

def prop_ring(x, y, z, radius=.145, thickness=.019):
    # Ring lies in the vertical XY plane, seated on a metal mechanism strip.
    verts, faces = [], []
    segments, sides = 18, 6
    for i in range(segments):
        a = i * math.tau / segments
        for j in range(sides):
            b = j * math.tau / sides
            r = radius + thickness * math.cos(b)
            verts.append(v((x + r * math.cos(a), y + r * math.sin(a), z + thickness * math.sin(b))))
    for i in range(segments):
        for j in range(sides):
            faces.append((i*sides+j, ((i+1)%segments)*sides+j,
                          ((i+1)%segments)*sides+(j+1)%sides, i*sides+(j+1)%sides))
    mesh = bpy.data.meshes.new('Binder ring mesh')
    mesh.from_pydata(verts, [], faces); mesh.update()
    obj = bpy.data.objects.new('Supply binder metal ring', mesh)
    bpy.context.collection.objects.link(obj)
    for polygon in mesh.polygons: polygon.use_smooth = True
    return finish(obj, 'Supply binder metal ring', 'metal')

def rotate_prop(first, center, angle):
    origin = Vector(v(center))
    transform = Matrix.Translation(origin) @ Matrix.Rotation(angle, 4, 'Z') @ Matrix.Translation(-origin)
    for obj in objects[first:]: obj.matrix_world = transform @ obj.matrix_world

def school_binder(x, y, z, color='blue', angle=0, opened=False):
    """y is the supporting tabletop. All labels and pages stay blank."""
    first = len(objects)
    if not opened:
        width, depth = 1.18, 1.68
        box('Supply binder bottom cover', (x,y+.035,z), (width,.055,depth), color,.04)
        # A thick spine and overhanging rigid covers distinguish it from a block.
        box('Supply binder curved spine', (x-.55,y+.155,z), (.14,.29,depth), color,.055)
        box('Supply binder inner lining', (x+.015,y+.075,z), (1.04,.025,1.56), 'binder_lining',.015)
        for j in range(3):
            box('Supply binder page section', (x+.035,y+.105+j*.043,z), (.97,.037,1.49), 'paper',.01)
        box('Supply binder top cover', (x,y+.267,z), (width,.055,depth), color,.04)
        box('Supply binder hinge seam', (x-.445,y+.296,z), (.018,.006,1.57), 'binder_lining',.003)
        for j, tab in enumerate(('yellow','blue','red')):
            box('Supply binder divider tab', (x+.555,y+.12+j*.035,z-.45+j*.45), (.14,.014,.21),tab,.025)
        # Small spine end seams reveal the folded cover construction.
        for dz in (-.785,.785):
            box('Supply binder spine seam', (x-.625,y+.155,z+dz), (.007,.17,.014),'binder_lining',.002)
        PROP_COUNTS['closed_binders'] += 1
    else:
        for side in (-1,1):
            xx=x+side*.67
            box('Supply binder open cover',(xx,y+.035,z),(1.18,.055,1.8),color,.045)
            box('Supply binder open lining',(xx,y+.07,z),(1.08,.018,1.68),'binder_lining',.025)
            for j in range(3):
                box('Supply binder open page section',(xx,y+.10+j*.032,z),(1.01,.027,1.57),'paper',.012)
        box('Supply binder flexible spine',(x,y+.045,z),(.24,.055,1.8),color,.025)
        box('Supply binder ring mechanism',(x,y+.105,z),(.21,.045,1.60),'metal',.02)
        for dz in (-.57,0,.57):
            prop_ring(x,y+.17,z+dz)
            for side in (-1,1):
                # Dark paper perforations sit beneath the three real metal rings.
                box('Supply binder punched hole',(x+side*.17,y+.181,z+dz),(.047,.004,.055),'binder_lining',.012)
        for j,tab in enumerate(('yellow','blue','red')):
            box('Supply binder open divider',(x+1.22,y+.12+j*.02,z-.50+j*.50),(.13,.014,.22),tab,.025)
        PROP_COUNTS['open_binders'] += 1
    rotate_prop(first, (x,y,z), angle)

def classroom_desk_props(x, z, ci, row, side):
    bx=x+(.75 if side<0 else -.75); bz=z-.85
    for i in range(5):
        px=bx-.36+i*.18
        school_pencil((px,3.515,bz-.08+(i%2)*.12),
                      (px+(-.07 if i%2 else .06),4.46+(i%3)*.09,bz+.04),
                      ('blue','yellow','red','green','orange')[i])
    school_pencil((x-1.38,3.405,z+.07),(x-.31,3.405,z+.55),'yellow',.041)
    school_binder(x+1.30,3.335,z+.51,('green','blue','red')[row],
                  math.radians(-7 if side<0 else 6))

def classroom_teacher_props():
    school_binder(-1.8,3.335,-34,'navy',math.radians(-4),opened=True)

