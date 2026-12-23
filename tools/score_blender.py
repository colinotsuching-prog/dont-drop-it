"""Rebuild the score mesh library, keyed animation studies and FBX from Blender.
Blender --background --factory-startup --python-exit-code 1 --python tools/score_blender.py
The FBX and Luau module share exactly the same Y-up vertices and winding.
"""
from pathlib import Path
from math import cos, sin, pi, tau, radians
import random
import json
import hashlib
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Vector
from io_scene_fbx import parse_fbx

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/score/blender"
SOURCE = ROOT / "src/shared/ScoreGeometry.lua"
(OUT / "frames").mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = .01
models = {}
sizes = {}
vertices = []
faces = []


def section(points):
    indices = []
    for v in points:
        indices.append(len(vertices))
        vertices.append(tuple(v))
    return indices


def join(a, b):
    if len(a) == 1:
        for j in range(len(b)):
            faces.append((a[0], b[j - 1], b[j]))
    elif len(b) == 1:
        for j in range(len(a)):
            faces.append((a[j], a[j - 1], b[0]))
    else:
        assert len(a) == len(b)
        for j in range(len(a)):
            faces.extend(((a[j], a[j - 1], b[j]), (b[j], a[j - 1], b[j - 1])))


def sweep(segments, profile):
    """Close a series of oriented, variable-width sections into a pointed solid."""
    prev = None
    for i in range(segments + 1):
        center, across, depth = map(Vector, profile(i / segments, i))
        if i in (0, segments):
            row = section([center])
        else:
            row = section([center - across, center + depth, center + across, center - depth])
        if prev:
            join(prev, row)
        prev = row


def seal(name, size, smooth=True):
    v = np.array(vertices)
    lo, hi = v.min(0), v.max(0)
    xyz = np.round((v - (lo + hi) * .5) * np.array(size) / (hi - lo), 5)
    assert np.max(np.abs(xyz)) <= 1 and len(np.unique(xyz, axis=0)) == len(xyz)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(xyz[:, (0, 2, 1)] * (1, -1, 1), [], faces, shade_flat=not smooth)
    assert not mesh.validate(), name
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    assert all(e.is_manifold and e.is_contiguous for e in bm.edges), name
    assert all(f.calc_area() > 1e-9 for f in bm.faces), name
    assert bm.calc_volume(signed=True) > 0, name
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    models[name] = obj
    sizes[name] = size
    vertices.clear()
    faces.clear()


def polar(a, r, y):
    return Vector((r * cos(a), y, r * sin(a)))


# The tapered edge of the main sheet lifts and rolls. The thin, detached
# filament follows the broad stroke through the fast upper half turn.
def spiral(t, i, filament=False):
    u = (.52 + .455 * t) if filament else t
    a = -1.15 + u * tau * 1.17
    r = .19 + .82 * u ** 1.38 + .027 * sin(15 * u)
    w = sin(pi * t) ** .68 * (.54 + .65 * t) * (.98 + .16 * sin(u * 24.))
    o = .16 if filament else 0
    c = polar(a, r + o, 1.95 * u + .045 * sin(16 * u) - o * .95)
    edge = (.021 if filament else .169) * w
    return c, polar(a, edge * (.6 + .32 * sin(a)), edge), polar(a, -.23 * edge, .107 * edge)


sweep(32, spiral)
sweep(12, lambda t, i: spiral(t, i, True))
seal("Helix", (2, 2, 2))


def slash(t, i, start, end, radius, weight, tilt):
    a = radians(start + (end - start) * t)
    w = weight * sin(pi * t) ** .82 * (.5 + t)
    c = polar(a, radius + .018 * sin(a * 5), .052 * cos(2 * a) + tilt)
    return c, polar(a, w * (1 + .18 * sin(14 * a)), .14 * w), polar(a, .04 * w, -.19 * w)


sweep(18, lambda t, i: slash(t, i, 14, 167, 1, .117, 0))
sweep(10, lambda t, i: slash(t, i, 54, 182, 1.18, .029, -.023))
sweep(7, lambda t, i: slash(t, i, 92, 170, .847, .023, .011))
seal("Scythe", (2, .15, .84))


def lick(t, i, base, ending, width, curl, z, reach, high):
    w = width * sin(pi * t) ** .68 * (1.47 - 1.28 * t)
    x = base + (ending - base) * t + curl * sin(tau * t) + .045 * sin(3 * pi * t)
    c = (x, high + t * reach, z + .146 * cos(t * 5.1))
    return c, (w, .33 * w * sin(t * 8), .58 * w * sin(t * 5)), (0, 0, .49 * w)


sweep(13, lambda t, i: lick(t, i, -.27, .52, .28, .22, 0, 2, 0))
sweep(7, lambda t, i: lick(t, i, -.32, -.026, .115, -.12, -.09, 1.24, .09))
sweep(7, lambda t, i: lick(t, i, .24, .56, .094, .105, .095, .995, .41))
seal("Flare", (1.2, 2, .5))


# Each detached crescent has a raised serrated outer edge and an angled
# cutting face. Gaps admit small sections of visible arena floor.
rng = random.Random(2917)
for k in range(8):
    angle = tau * k / 8
    extent = tau / 8 * rng.uniform(.835, .988)
    previous = None
    for i in range(8):
        t = i / 7
        a = angle + extent * t
        r = .926 + .028 * sin(3 * a) + .015 * sin(13 * a)
        if i in (0, 7):
            row = section([polar(a, r, .008)])
        else:
            h = rng.uniform(.17, .42) if i % 2 == k % 2 else rng.uniform(.041, .12)
            row = section([polar(a, r - .087, .003),
                           polar(a + .025, r + .34 * h, h),
                           polar(a, r + .049, 0)])
        if previous:
            join(previous, row)
        previous = row
seal("Crown", (2, .42, 2), False)


def mineral(profiles, sides, noise):
    previous = None
    for radius, y, lean, twist, irregular in profiles:
        if not radius:
            row = section([(lean, y, .011)])
        else:
            row = section([polar(j * tau / sides + twist, radius * rng.uniform(1 - noise, 1 + noise),
                                 y + rng.uniform(-irregular, irregular)) + Vector((lean, 0, 0))
                           for j in range(sides)])
        if previous:
            join(previous, row)
        previous = row


mineral([(0, -1, -.16, 0, 0), (.136, -.85, -.12, .1, .064),
         (.271, -.31, -.06, .18, .125), (.209, .52, .047, .27, .186),
         (0, 1, .178, 0, 0)], 6, .14)
seal("Crystal", (.55, 2, .53), False)


def breaker(t, i, start, reach, width, z, elevation):
    # A crest folds back on itself, spinning off two smaller tongues.
    a = .4 + 3.31 * t
    r = reach * (1.36 - .904 * t)
    w = width * sin(pi * t) ** .72 * (1.235 - .74 * t)
    return ((start - cos(a) * r + t * .42, elevation + r * sin(a), z + .17 * sin(5 * t)),
            (-cos(a) * w, sin(a) * w, w * sin(a * 2) * .4), (0, 0, .64 * w))


sweep(16, lambda t, i: breaker(t, i, 0, 1.27, .29, 0, 0))
sweep(9, lambda t, i: breaker(t, i, -.25, 1.18, .091, -.18, .36))
sweep(8, lambda t, i: breaker(t, i, .15, .73, .143, .29, .018))
for x, y, z, size in ((1.14, .78, .083, .158), (.98, .68, -.28, .085), (1.27, .23, .05, .104)):
    sweep(3, lambda t, i: ((x + size * t, y + size * t * .83, z), (size * .4, -size * .37, 0), (0, 0, size * .38)))
seal("Comet", (2, 1.65, .55))


prev = section([(0, 0, -.26)])
for scale, z in ((.82, -.15), (1, -.05), (1, .05), (.82, .15)):
    row = section([(scale * (1 if j % 2 == 0 else .47) * sin(j * pi / 5),
                    scale * (1 if j % 2 == 0 else .47) * cos(j * pi / 5), z) for j in range(10)])
    join(prev, row)
    prev = row
join(prev, section([(0, 0, .26)]))
seal("Star", (2, 1.9, .52), False)


def needle(t, i):
    w = .23 * sin(pi * t) ** .68 * (1 - .91 * t)
    return ((.56 * t ** 2.6, 2 * t, .095 * sin(t * 5.5)),
            (w, -.23 * w, .41 * w * sin(pi * t)), (0, 0, .54 * w))


sweep(12, needle)
seal("Fang", (.7, 2, .28))
mineral([(0, -.74, .35, 0, 0), (.85, -.36, -.11, .56, .15),
         (.65, .36, .017, .11, .19), (0, .63, -.19, 0, 0)], 6, .29)
seal("Rock", (1.7, 1.4, 2), False)


def child(element, key):
    return next(c for c in element.elems if c.id == key)


fbx = OUT / "ScoreGeometry.fbx"
bpy.context.view_layer.update()
if "--preview" not in sys.argv:
    bpy.ops.export_scene.fbx(filepath=str(fbx), object_types={'MESH'}, axis_forward='-Z', axis_up='Y',
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
                             use_mesh_modifiers=False, bake_space_transform=True, mesh_smooth_type='OFF',
                             use_triangles=False, bake_anim=False, add_leaf_bones=False)
parsed, _ = parse_fbx.parse(str(fbx))
geometry = {}
for el in child(parsed, b"Objects").elems:
    assert el.id not in (b"Material", b"Texture", b"AnimationStack")
    if el.id not in (b"Geometry", b"Model"):
        continue
    name = el.props[1].split(b"\x00")[0].decode()
    if el.id == b"Model":
        props = {a.props[0]: a.props[4:] for a in child(el, b"Properties70").elems}
        for prop, expected in ((b"Lcl Translation", 0), (b"Lcl Scaling", 1), (b"Lcl Rotation", 0)):
            assert np.allclose(props.get(prop, [expected] * 3), expected, atol=1e-4)
        continue
    vertices = np.array(child(el, b"Vertices").props[0]).reshape(-1, 3).round(5)
    encoded = np.array(child(el, b"PolygonVertexIndex").props[0]).reshape(-1, 3)
    faces = np.where(encoded < 0, ~encoded, encoded)
    obj = models[name]
    original = np.array([v.co[:] for v in obj.data.vertices])[:, (0, 2, 1)] * (1, 1, -1)
    assert np.allclose(vertices, original, atol=1e-5)
    assert np.array_equal(faces, [f.vertices[:] for f in obj.data.polygons])
    assert np.allclose(vertices.max(0) - vertices.min(0), sizes[name], atol=1e-5)
    geometry[name] = {"V":vertices.tolist(), "F":(faces + 1).tolist(), "Size":sizes[name]}
assert set(geometry) == set(models)
triangles = sum(len(g["F"]) for g in geometry.values())


def lua(value):
    if isinstance(value, (tuple, list)):
        return "{" + ",".join(map(lua, value)) + "}"
    if isinstance(value, dict):
        return "{" + ",\n".join(k + "=" + lua(v) for k, v in value.items()) + "}"
    return str(int(value)) if value == int(value) else str(round(value, 5))


# Normalized animation studies. Each tuple stores time, uniform scale,
# yaw in radians and upward displacement in fractions of full mesh height.
def sequence(name):
    spin = dict(Helix=6.3, Scythe=-3.9, Flare=.68, Crown=.32, Crystal=.13,
                Comet=.54, Star=tau, Fang=-.83, Rock=-3.8)[name]
    lift = dict(Helix=.26, Scythe=1.9, Flare=.33, Crown=.05, Crystal=.13,
                Comet=.38, Star=.91, Fang=.71, Rock=1.38)[name]
    for t, scale, turn, rise in ((0, .005, -.3, -.24), (.1, .19, -.11, -.12),
                                 (.2, .085, 0, 0), (.3, 1.05, .23, .35),
                                 (.43, 1., .425, .71), (.64, .89, .705, 1),
                                 (.83, .52, .905, .73), (1, .005, 1, -.13)):
        yield (t, scale, turn * spin, rise * lift)


for name, data in geometry.items():
    data["Keys"] = list(sequence(name))
module = ("-- Generated by tools/score_blender.py from the verified FBX. Centered Y-up geometry.\n"
          "-- Keys contain phase, scale, yaw in radians and height-relative lift.\n"
          "return " + lua(geometry) + "\n")
assert len(module) < 130000
if "--preview" not in sys.argv:
    SOURCE.write_text(module)
else:
    assert SOURCE.read_text() == module
report = {"triangles":triangles, "moduleBytes":len(module), "fbxSHA256":hashlib.sha256(fbx.read_bytes()).hexdigest(),
          "shapes":{k:{"vertices":len(v["V"]), "triangles":len(v["F"]), "size":v["Size"]} for k,v in geometry.items()}}
(OUT / "ScoreGeometry.json").write_text(json.dumps(report, indent=2) + "\n")
print(report, flush=True)


def colors(name, colors):
    """A lit bevel at grazing angles and a hot tip on upward strokes."""
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    material.diffuse_color = (*colors[1], 1)
    nodes, links = material.node_tree.nodes, material.node_tree.links
    nodes.clear()
    def add(kind, x, y):
        node = nodes.new("ShaderNode" + kind)
        node.location = (x, y)
        return node
    uv = add("TexCoord", -680, 150)
    xyz = add("SeparateXYZ", -470, 150)
    grazing = add("LayerWeight", -670, -90)
    grazing.inputs["Blend"].default_value = .39
    links.new(uv.outputs["Generated"], xyz.inputs[0])
    combo = add("Math", -260, 100)
    combo.operation = "MULTIPLY_ADD"
    links.new(xyz.outputs["Z"], combo.inputs[0])
    combo.inputs[1].default_value = .53
    links.new(grazing.outputs["Facing"], combo.inputs[2])
    ramp = add("ValToRGB", -80, 100)
    ramp.color_ramp.elements[0].color = (*colors[0], 1)
    ramp.color_ramp.elements[-1].color = (*colors[2], 1)
    ramp.color_ramp.elements.new(.64).color = (*colors[1], 1)
    ramp.color_ramp.interpolation = 'EASE'
    links.new(combo.outputs[0], ramp.inputs[0])
    glow = add("Emission", 240, 100)
    links.new(ramp.outputs[0], glow.inputs[0])
    glow.inputs[1].default_value = 1.41
    info = add("ObjectInfo", 215, 440)
    clear = add("BsdfTransparent", 240, 235)
    mix = add("MixShader", 465, 210)
    links.new(info.outputs["Alpha"], mix.inputs[0])
    links.new(clear.outputs[0], mix.inputs[1])
    links.new(glow.outputs[0], mix.inputs[2])
    out = add("OutputMaterial", 680, 210)
    links.new(mix.outputs[0], out.inputs[0])
    return material


indigo = colors("Afterglow", [(.023,.005,.17), (.241,.025,1), (.72,.59,1)])
blue = colors("Blue glass", [(.005,.06,.35), (.019,.51,1), (.65,1,1)])
teal = colors("Sea foam", [(.005,.104,.26), (.0,.75,.83), (.66,1,.97)])
pink = colors("Raspberry", [(.326,.004,.27), (1,.029,.317), (1,.67,.61)])
amber = colors("Solar", [(.46,.029,.016), (1,.335,.032), (1,.99,.49)])
ice = colors("Ice cap", [(.008,.20,.52), (.20,.89,1), (.97,1,1)])
stone = colors("Falling stone", [(.006,.016,.035), (.019,.121,.31), (.54,.369,.94)])
gold = colors("New star", [(.68,.16,.01), (1,.68,.07), (1,.985,.779)])


def setup(s, title, angle, width, height, span):
    s.name = title
    s.render.engine = 'CYCLES'
    s.cycles.samples = 12
    s.cycles.max_bounces = 0
    s.cycles.use_denoising = False
    s.render.fps = 30
    s.frame_start, s.frame_end = 1, 61
    s.render.film_transparent = True
    s.render.resolution_x, s.render.resolution_y = width, height
    s.render.resolution_percentage = 100
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.view_settings.view_transform = 'Standard'
    for frame, phase in ((1,"Gather"), (13,"Contact"), (21,"Bloom"), (41,"Falloff")):
        s.timeline_markers.new(phase,frame=frame)
    cam = bpy.data.objects.new(title+" Camera", bpy.data.cameras.new(title+" Lens"))
    s.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = span
    cam.rotation_euler = (radians(90-angle),0,0)
    cam.location = cam.rotation_euler.to_matrix() @ Vector((0,0,22))
    s.camera = cam
    return cam.rotation_euler.to_matrix()


def key(obj, frame, location, euler, scales):
    obj.location = location
    obj.rotation_euler = euler
    obj.scale = scales
    for prop in ("location","rotation_euler","scale"):
        obj.keyframe_insert(data_path=prop, frame=frame)


basis = setup(scene, "Stroke studies", 25, 1024, 1024, 9.4)
swatches = [indigo, blue, amber, pink, ice, teal, gold, pink, stone]
for i,(name,obj) in enumerate(models.items()):
    obj.data.materials.append(swatches[i])
    base = basis @ Vector((((i%3)-1)*3.05,(1-i//3)*3.05,0))
    for phase, scale, yaw, lift in geometry[name]["Keys"]:
        if name == "Scythe":
            yaw += 1.64
        key(obj, 1+round(phase*60), base + Vector((0,0,sizes[name][1]*lift*.28)),
            (0,0,yaw),(scale,)*3)
scene.frame_set(27)
scene.render.filepath = str(OUT / "Studies.png")
bpy.ops.render.render(scene=scene.name, write_still=True)

# A separate shot combines all nine forms. The mesh library remains unparented
# in its own scene so visual inspection can be done without the rest of the rig.
shot = bpy.data.scenes.new("Tidal star")
setup(shot, "Tidal star", 17, 896, 560, 11.25)
shot.camera.location.z += 1.695


def part(shape, role, palette):
    ob = bpy.data.objects.new(role, models[shape].data)
    shot.collection.objects.link(ob)
    ob.material_slots[0].link = 'OBJECT'
    ob.material_slots[0].material = palette
    return ob


def pulse(ob, origin, extent, keys, angle=0, tilt=0, roll=0):
    for frame, factor, spin, rise, distance in keys:
        a = angle + spin
        location = (origin[0]+distance*cos(a), origin[1]+distance*sin(a), origin[2]+rise)
        key(ob, frame, location, (roll,tilt,a), tuple(max(.0001,s*factor) for s in extent))


center = (0,0,0)
for i in range(3):
    pulse(part("Scythe","Condense", [ice,teal,indigo][i]), center, (1.84,.99,.55),
          [(1,.001,-1.8,.03,2.51),(7,.85,-.95,.12,1.7),(12,.5,.4,.02,.59),(14,.001,1,0,0)],i*tau/3)
for i in range(2):
    ripple = part("Crown","Ripple", [ice,teal][i])
    for frame, radius, height, angle, alpha in ((12,.001,.001,-.5,.0), (14,1.08,.43,-.32,1),
                                                 (18,2.86,1.26,0,1), (25,4.4,.71,.64,.94),
                                                 (32,4.97,.25,1.0,.48), (39,5.21,.01,1.2,.0)):
        offset = frame + 3*i
        key(ripple, offset, (0,0,.21*height), (0,0,angle), (radius,radius,height))
        ripple.color = (1,1,1,alpha)
        ripple.keyframe_insert(data_path="color",frame=offset)
    pulse(part("Helix","Fluted spiral", [indigo,blue][i]),center,(1.38,1.38,1.84),
          [(12,0,-1,0,0),(17,.52,.42,.84,0),(22,1,1.64,1.99,0),
           (31,.95,4.31,2.12,0),(44,.4,6.8,3.2,0),(51,0,8,3.65,0)],i*pi)
    pulse(part("Comet","Breaking crest", [blue,teal][i]),center,(1.36,.93,1.31),
          [(13,0,0,0,.25),(20,.88,.08,.96,1.78),(27,1,.16,1.01,2.75),
           (36,.24,.25,.51,3.35),(43,0,.3,.06,3.65)], i*pi)
    pulse(part("Flare","Refracted tail", [pink,amber][i]),center,(1.12,.62,1.43),
          [(12,0,0,0,.02),(18,.83,.05,1,.45),(26,1,.1,1.34,.66),
           (31,.74,.2,1.09,.89),(42,0,.32,.03,1.04)], i*pi, .29)
    pulse(part("Star","Conjunction", [gold,ice][i]), (0,0,.37), (.71,.71,.71),
          [(1,.001,-.9,3.12,2.5),(8,.53,-.16,1.43,1.28),(13,.43,.19,.06,0),
           (15,0,.23,.03,0)],i*pi)
pulse(part("Star","Corona",gold), center,(.92,.92,.92),
      [(12,0,-1,0,0),(17,.65,-.36,1.96,0),(23,1,.09,3.68,0),
       (30,.73,1,3.64,0),(39,.68,3.8,3.21,0),(52,.14,tau,1.17,0),(57,0,7,.09,0)],roll=.15)
for i in range(12):
    a = i*tau/12
    delay = i%3
    h = rng.uniform(.79,1.4)
    pulse(part("Fang" if i%2 else "Crystal","Rising splinter", [blue,ice,teal][i%3]),
          center, (.71,.71,h), [(13+delay,0,0,.04,.06),(19+delay,.83,0,.6,.98),
                                  (23+delay,1,.19,.82,1.46),(35+delay,.3,.36,.48,2.04),(41+delay,0,.41,.016,2.52)],
          a, rng.uniform(.5,1.12))
for i in range(36):
    angle = i * 2.4
    velocity = rng.uniform(2.5,4.85)
    h = rng.uniform(1.32,3.86)
    delay = i%6
    ob = part("Rock","Ejecta", [stone,ice,teal,gold][i%4])
    size = rng.uniform(.026,.16)
    for frame in range(0,37,3):
        t = frame/36
        s = max(.0001,size*(1-(1-t)**6)*(1-t**3))
        r = .16+velocity*t
        key(ob,13+delay+frame,(r*cos(angle),r*sin(angle),4*h*t*(1-t)),(t*6,t*5,angle+t*3),(s,.58*s,s))
shot.frame_set(23)
bpy.context.window.scene = shot
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.region_3d.view_perspective = 'CAMERA'
        area.spaces.active.shading.color_type = 'MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "ScoreGeometry.blend"))
for frame in range(shot.frame_start, shot.frame_end+1):
    shot.frame_set(frame)
    shot.render.filepath = str(OUT / "frames" / f"Tide_{frame:02d}.png")
    bpy.ops.render.render(scene=shot.name, write_still=True)

# Verify both the bleed margin and clean tail on the exported RGBA frames.
coverage = []
for frame in range(shot.frame_start, shot.frame_end+1):
    image = bpy.data.images.load(str(OUT / "frames" / f"Tide_{frame:02d}.png"))
    pixels = np.empty(len(image.pixels), dtype=np.float32)
    image.pixels.foreach_get(pixels)
    alpha = pixels.reshape((shot.render.resolution_y,shot.render.resolution_x,4))[:,:,3]
    assert not np.any(alpha[[0,-1],:]) and not np.any(alpha[:,[0,-1]]), frame
    coverage.append(round(float(alpha.sum())))
    bpy.data.images.remove(image)
assert max(coverage) > 60000 and coverage[0] <= 5 and coverage[-1] == 0
report["study"] = {"frames":len(coverage), "fps":shot.render.fps,
                   "peak":coverage.index(max(coverage))+1, "clearBorders":True, "clearTail":True}
(OUT / "ScoreGeometry.json").write_text(json.dumps(report, indent=2) + "\n")
