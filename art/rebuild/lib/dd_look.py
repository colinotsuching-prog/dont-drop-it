"""Shared look preview: real textures, warm low sun, cool sky. Works before or after dd.export_multi.

    import dd, dd_look
    dd_look.render(objs, "bench")                              # -> renders/rebuild/bench_look.png
    dd_look.render(objs, "bench_eye", cam_from=(8, 14, 5.2))   # camera POSITION in studs
    dd_look.render(objs, "x", cam_from=(0, 40, 30), cam_to=(0, 0, 2), lens=35, ground="paver_stone", res=(1600, 900))

- objs: mesh objects using dd.pbr(...) materials. They are not modified (evaluated copies are rendered).
- UVs match the export: box UV at the material's tile size, except uv="custom" materials and keep_uvs, which keep mesh UVs.
- Default camera looks at the asset FRONT (+Y) from the front right, slightly above.
- prepare(obj) bakes UVs once so you can place many linked copies (instances) cheaply; render() then leaves their UVs alone.
- lights: [(pos, "#hex", watts[, radius])] adds point lights (floodlight bulbs, lamps).
- mood: "sun" (default) or "dusk" (dark, lets lights lead).
"""
import math

import bpy
from mathutils import Vector

import dd

TEX = dd.ROOT / "art" / "rebuild" / "materials"
GLOW = {"bulb_warm": 3.0, "window_warm": 1.6}


def _lin(hx):
    hx = hx.lstrip("#")
    v = [int(hx[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in v)


def material(name):
    """Textured Principled material for PBR library entry `name`; plain fallback colour if textures are missing."""
    mname = f"look_{name}"
    m = bpy.data.materials.get(mname)
    if m:
        return m
    e = dd.MATERIALS[name]
    m = bpy.data.materials.new(mname)
    m.use_nodes = True
    nt = m.node_tree
    bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Base Color"].default_value = (*_lin(e["fallback"]["color"]), 1)
    bs.inputs["Roughness"].default_value = .7

    def tex(kind, data):
        p = TEX / name / f"{kind}.png"
        if not p.exists():
            return None
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(str(p), check_existing=True)
        t.image.colorspace_settings.name = "Non-Color" if data else "sRGB"
        return t
    c = tex("color", False)
    if c:
        nt.links.new(c.outputs["Color"], bs.inputs["Base Color"])
        if e.get("alpha"):
            nt.links.new(c.outputs["Alpha"], bs.inputs["Alpha"])
    r = tex("roughness", True)
    if r:
        nt.links.new(r.outputs["Color"], bs.inputs["Roughness"])
    k = tex("metalness", True)
    if k:
        nt.links.new(k.outputs["Color"], bs.inputs["Metallic"])
    n = tex("normal", True)
    if n:
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(n.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bs.inputs["Normal"])
    if name in GLOW:
        if c:
            nt.links.new(c.outputs["Color"], bs.inputs["Emission Color"])
        else:
            bs.inputs["Emission Color"].default_value = (*_lin(e["fallback"]["color"]), 1)
        bs.inputs["Emission Strength"].default_value = GLOW[name]
    return m


def _uvs(me, keep):
    """Per-face version of dd.box_uv, using each face's own material tile."""
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    uv = me.uv_layers.active.data
    info = []
    for m in me.materials:
        k = m.name.split(".")[0][4:] if m else None
        e = dd.MATERIALS.get(k, {})
        info.append(None if (e.get("uv") == "custom" or k in keep) else float(e.get("tile") or 8))
    if not info:
        return
    vs, loops = me.vertices, me.loops
    for p in me.polygons:
        t = info[min(p.material_index, len(info) - 1)]
        if t is None:
            continue
        n = p.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in p.loop_indices:
            co = vs[loops[li].vertex_index].co
            if ax == 0:
                a, b = (co.y if n.x > 0 else -co.y), co.z
            elif ax == 1:
                a, b = (-co.x if n.y > 0 else co.x), co.z
            else:
                a, b = co.x, (co.y if n.z > 0 else -co.y)
            uv[li].uv = (a / t, b / t)


def prepare(obj, keep_uvs=()):
    """Evaluated, textured copy of obj in its own coordinates. Link as many copies of its .data as you like."""
    deps = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(deps), preserve_all_data_layers=True, depsgraph=deps)
    me.transform(obj.matrix_world)
    _uvs(me, keep_uvs)
    for i, m in enumerate(me.materials):
        if m and m.name.startswith("pbr_"):
            me.materials[i] = material(m.name.split(".")[0][4:])
    o = bpy.data.objects.new(f"look_{obj.name}", me)
    o["dd_look"] = True
    return o


def _bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    return lo, Vector([max(p[i] for p in pts) for i in range(3)])


def _world(scene, mood):
    w = bpy.data.worlds.get("dd_sky") or bpy.data.worlds.new("dd_sky")
    scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out, bg = nt.nodes.new("ShaderNodeOutputWorld"), nt.nodes.new("ShaderNodeBackground")
    tc, sep, ramp = nt.nodes.new("ShaderNodeTexCoord"), nt.nodes.new("ShaderNodeSeparateXYZ"), nt.nodes.new("ShaderNodeValToRGB")
    cols = {"sun": ("A9A6A8", "FFE9CC", "8FC4F4", "3B86E0"), "dusk": ("1B2036", "C77A5A", "3A4A86", "141C40")}[mood]
    e = ramp.color_ramp.elements
    e[0].position, e[1].position = .0, 1.0
    e.new(.5)
    e.new(.64)
    for el, p, c in zip(sorted(e, key=lambda q: q.position), (.40, .503, .59, 1.0), cols):
        el.position, el.color = p, (*_lin(c), 1)
    mp = nt.nodes.new("ShaderNodeMapRange")
    mp.inputs["From Min"].default_value = -1
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mp.inputs["Value"])
    nt.links.new(mp.outputs["Result"], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], bg.inputs["Color"])
    nt.links.new(bg.outputs[0], out.inputs["Surface"])
    bg.inputs["Strength"].default_value = {"sun": .95, "dusk": .30}[mood]


def render(objs, name, cam_from=None, res=1200, cam_to=None, lens=45, keep_uvs=(), ground="concrete", mood="sun",
           lights=(), sun_from=(-.62, .50, .52), samples=48, exposure=0.0, fill_frame=1.0):
    """Eevee look preview -> renders/rebuild/<name>_look.png. Returns the path. LOOK at it."""
    objs = [o for o in ([objs] if isinstance(objs, bpy.types.Object) else list(objs)) if o.type == "MESH"]
    scene = bpy.data.scenes.new("dd_look")
    old = bpy.context.window.scene
    bpy.context.view_layer.update()
    made = []
    for o in objs:
        if o.get("dd_look"):
            c = o.copy()
        else:
            c = prepare(o, keep_uvs)
        scene.collection.objects.link(c)
        made.append(c)
    bpy.context.window.scene = scene
    bpy.context.view_layer.update()
    lo, hi = _bounds(made)
    mid, size = (lo + hi) / 2, max((hi - lo).length, 1)
    if ground:
        G = max(size * 6, 120)
        me = bpy.data.meshes.new("ground")
        z = min(lo.z, 0) - .02
        me.from_pydata([(-G, -G, z), (G, -G, z), (G, G, z), (-G, G, z)], [], [(0, 1, 2, 3)])
        me.materials.append(dd.pbr(ground))
        g = bpy.data.objects.new("ground", me)
        _uvs(me, ())
        me.materials[0] = material(ground)
        scene.collection.objects.link(g)
        made.append(g)
    sd = bpy.data.lights.new("sun", "SUN")
    sd.energy, sd.angle, sd.color = (4.3, .03, _lin("FFE0B4")) if mood == "sun" else (.7, .05, _lin("FF9A66"))
    sun = bpy.data.objects.new("sun", sd)
    sun.rotation_euler = Vector(sun_from).to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(sun)
    made.append(sun)
    for L in lights:
        ld = bpy.data.lights.new("pt", "POINT")
        ld.color, ld.energy, ld.shadow_soft_size = _lin(L[1]), L[2], (L[3] if len(L) > 3 else .5)
        lo_ = bpy.data.objects.new("pt", ld)
        lo_.location = L[0]
        scene.collection.objects.link(lo_)
        made.append(lo_)
    _world(scene, mood)
    cd = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cd)
    cd.lens, cd.clip_end = lens, 5000
    to = Vector(cam_to) if cam_to is not None else mid
    rx, ry = (res, res) if isinstance(res, int) else res
    if cam_from is None:
        d = Vector((.62, 1.0, .48)).normalized()
        half = math.atan(18 / lens) * min(1, ry / rx)
        cam.location = to + d * (size / 2 / math.sin(half)) * .98 / fill_frame
    else:
        cam.location = Vector(cam_from)
    cam.rotation_euler = (to - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    made.append(cam)
    scene.camera = cam
    engines = [i.identifier for i in scene.render.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = samples
    for k, v in (("use_raytracing", True), ("use_shadows", True)):
        if hasattr(scene.eevee, k):
            setattr(scene.eevee, k, v)
    if hasattr(scene.eevee, "shadow_pool_size"):
        scene.eevee.shadow_pool_size = "1024"
    scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = rx, ry, 100
    try:
        scene.view_settings.view_transform = "Khronos PBR Neutral"
    except TypeError:
        scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = exposure
    dd.PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    path = dd.PREVIEW_DIR / f"{name}_look.png"
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True, scene=scene.name)
    bpy.context.window.scene = old
    for o in made:
        data = o.data
        bpy.data.objects.remove(o)
        if data and data.users == 0:
            {"MESH": bpy.data.meshes, "LIGHT": bpy.data.lights, "CAMERA": bpy.data.cameras}[data.id_type if hasattr(data, "id_type") else "MESH"].remove(data)
    bpy.data.scenes.remove(scene)
    print(f"[look] {path}")
    return path
