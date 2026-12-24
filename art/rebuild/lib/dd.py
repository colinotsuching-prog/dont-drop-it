"""Don't Drop It shared Blender helpers. Import from any build script run with:

    tools/rebuild/blender.sh art/rebuild/src/build_<thing>.py [-- args]

(tools/rebuild/blender.sh holds the 2-process RAM lock and runs Blender headless.)
In the script:

    import sys, pathlib; sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "lib"))
    import dd

CONVENTIONS (see docs/rebuild/CONTRACTS.md):
- 1 Blender unit = 1 Roblox stud. Model with Blender +Z up.
- Asset FORWARD is Blender +Y. It becomes Roblox CFrame.LookVector (-Z). For a kicker, +Y is the
  direction the rider travels (towards the lip). Blender +X stays Roblox +X (rider's right).
  Mapping: Blender (x, y, z) -> Roblox (x, z, -y).
- Build every asset around the WORLD ORIGIN: (0,0,0) is the placement point (on the snow, at the
  base/centre of the footprint). export() applies all transforms, so colliders/rail_path are given in
  world coordinates of the build scene.
  Roblox meshes pivot at their bounding-box centre, so export() records `center` (bbox centre
  relative to the origin, Roblox axes) and the runtime offsets by it.
- Colour props with palette materials: dd.pal("fir") returns material "pal_fir". export() maps every
  face's UVs onto that swatch of art/palette/palette.png, so the whole mesh uses ONE texture.
  Snow-surface assets (kickers, landings, pipe) use surface="snow" and get Roblox Snow material instead.
"""
import json
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
PALETTE = {}
FBX_DIR = ROOT / "art" / "rebuild" / "export"
MANIFEST_DIR = ROOT / "art" / "rebuild" / "manifest"
PREVIEW_DIR = ROOT / "renders" / "rebuild"

# Blender -> Roblox axis map (row-major), applied as r = M @ b
M = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))

# Hard triangle budgets per category (CONTRACTS section 4). export() refuses to go over.
BUDGET = {
    "tree": 1500, "rock": 900, "prop": 4000, "building": 15000, "lift": 4000,
    "feature": 8000, "backdrop": 19000, "gear": 2500, "cliff": 8000,
}
ROBLOX_MAX_TRIS = 20000


def b2r(v):
    """Blender vector/tuple -> Roblox [x, y, z] list."""
    v = Vector(v)
    r = M @ v
    return [round(r.x, 4), round(r.y, 4), round(r.z, 4)]


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def pal(name):
    """Material for palette swatch `name` (KeyError if the swatch doesn't exist)."""
    if name not in PALETTE:
        raise KeyError(f"no palette swatch {name!r}; see art/palette/palette.json")
    mname = f"pal_{name}"
    m = bpy.data.materials.get(mname)
    if m is None:
        m = bpy.data.materials.new(mname)
        hx = PALETTE[name]["hex"].lstrip("#")
        rgb = [int(hx[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        m.diffuse_color = (*[c ** 2.2 for c in rgb], 1.0)
    return m


def set_mat(obj, name):
    """Give every face of obj the palette material `name`."""
    obj.data.materials.clear()
    obj.data.materials.append(pal(name))


def join(objs, name):
    """Join objects into one mesh object named `name` (materials preserved). Returns it."""
    objs = [o for o in objs if o is not None]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob


def apply_all(obj):
    """Apply modifiers and ALL transforms, so the object origin becomes the WORLD origin.
    Build every asset around the world origin: (0,0,0) is the placement point."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    for mod in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def tris(obj):
    deps = bpy.context.evaluated_depsgraph_get()
    me = obj.evaluated_get(deps).to_mesh()
    n = sum(len(p.vertices) - 2 for p in me.polygons)
    obj.evaluated_get(deps).to_mesh_clear()
    return n


def _palette_uvs(obj):
    me = obj.data
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    if me.uv_layers.active is None:
        me.uv_layers.active_index = 0
    uv = me.uv_layers.active.data
    for poly in me.polygons:
        mat = me.materials[poly.material_index] if me.materials else None
        key = mat.name[4:] if mat and mat.name.startswith("pal_") else "mid_grey"
        if key not in PALETTE:
            key = "mid_grey"
        u, v = PALETTE[key]["u"], PALETTE[key]["v"]
        for li in poly.loop_indices:
            uv[li].uv = (u, v)


def box(name, size, loc=(0, 0, 0), rot=(0, 0, 0), mat=None, bevel=0.0, segments=1):
    """Axis box (size in studs, centred on loc), optional bevel. Returns the object."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        m = ob.modifiers.new("bevel", "BEVEL")
        m.width = bevel
        m.segments = segments
        m.limit_method = "ANGLE"
    if mat:
        set_mat(ob, mat)
    return ob


def collider_box(center_b, size_b, rot_b=Matrix.Identity(3), surface="snow"):
    """Invisible collision Block for the runtime (Roblox axes). center/size/rot are in Blender local
    space of the asset (relative to its origin). Use these for anything ridden on: kickers, landings,
    pipe walls, boxes. The visible mesh gets CanCollide=false when colliders exist."""
    rr = M @ Matrix(rot_b).to_3x3() @ M.transposed()
    sx, sy, sz = size_b  # Blender x, y, z extents -> Roblox x, z, y
    return {"shape": "Block", "pos": b2r(center_b), "rot": [round(rr[i][j], 6) for i in range(3) for j in range(3)],
            "size": [round(sx, 4), round(sz, 4), round(sy, 4)], "surface": surface}


def collider_cylinder(p0_b, p1_b, radius, surface="rail"):
    """Invisible collision cylinder between two Blender-local points (rails, poles, trunks)."""
    p0, p1 = Vector(p0_b), Vector(p1_b)
    d = p1 - p0
    length = d.length
    x = d.normalized()  # Roblox cylinders run along their local X
    up = Vector((0, 0, 1)) if abs(x.z) < 0.99 else Vector((0, 1, 0))
    y = up - x * up.dot(x)
    y.normalize()
    z = x.cross(y)
    rot_b = Matrix((x, y, z)).transposed()
    c = collider_box((p0 + p1) / 2, (1, 1, 1), rot_b, surface)
    c["shape"] = "Cylinder"
    c["size"] = [round(length, 4), round(radius * 2, 4), round(radius * 2, 4)]
    return c


def export(obj, name, category, area, surface="palette", collision="None", colliders=None,
           rail_path=None, tags=None, extra=None, preview=True):
    """Validate, UV-to-palette, export art/out/fbx/<name>.fbx and write art/manifest/<name>.json.

    surface:   "palette" (props, uses palette.png) | "snow" | "ice" | "wood" | "metal" (Roblox material, no texture)
    collision: CollisionFidelity for the VISIBLE mesh: "None" | "Box" | "Hull" | "Default" | "Precise"
               ("None" -> CanCollide=false). Ridden surfaces should use colliders instead.
    colliders: list from collider_box / collider_cylinder.
    rail_path: list of Blender-local points along the top of a rail/box (rider grind line), in order of travel.
    """
    assert category in BUDGET, f"unknown category {category}; one of {sorted(BUDGET)}"
    apply_all(obj)
    n = tris(obj)
    cap = min(BUDGET[category], ROBLOX_MAX_TRIS)
    if n > cap:
        raise RuntimeError(f"{name}: {n} tris > {category} budget {cap}. Decimate or simplify.")
    if surface == "palette":
        _palette_uvs(obj)

    # bbox in Blender local space
    xs, ys, zs = zip(*[tuple(v.co) for v in obj.data.vertices])
    bmin, bmax = Vector((min(xs), min(ys), min(zs))), Vector((max(xs), max(ys), max(zs)))
    center_b = (bmin + bmax) / 2
    size_b = bmax - bmin

    FBX_DIR.mkdir(parents=True, exist_ok=True)
    MANIFEST_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    obj.name = name
    fbx = FBX_DIR / f"{name}.fbx"
    bpy.ops.export_scene.fbx(filepath=str(fbx), use_selection=True, axis_forward="-Z", axis_up="Y",
                             bake_space_transform=True, path_mode="STRIP", mesh_smooth_type="FACE",
                             object_types={"MESH"}, use_mesh_modifiers=True)
    entry = {
        "name": name, "category": category, "area": area, "fbx": str(fbx.relative_to(ROOT)),
        "tris": n, "size": [round(size_b.x, 4), round(size_b.z, 4), round(size_b.y, 4)],
        "center": b2r(center_b), "surface": surface, "collision": collision,
        "colliders": colliders or [], "rail_path": [b2r(p) for p in (rail_path or [])],
        "tags": tags or [], "extra": extra or {},
    }
    (MANIFEST_DIR / f"{name}.json").write_text(json.dumps(entry, indent=1))
    if preview:
        render_preview(obj, name)
    print(f"[dd] {name}: {n} tris, size {entry['size']} -> {fbx.name}")
    return entry


def render_preview(obj, name, res=512):
    """Cheap Workbench render of one object to renders/assets/<name>.png (material colours).
    Use the Read tool on the PNG to check your model looks right."""
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_shadows = True
    scene.render.resolution_x = scene.render.resolution_y = res
    scene.render.film_transparent = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.color = (0.55, 0.68, 0.82)
    hidden = []
    for o in scene.objects:
        if o.type == "MESH" and o != obj and not o.hide_render:
            o.hide_render = True
            hidden.append(o)
    xs, ys, zs = zip(*[tuple(obj.matrix_world @ v.co) for v in obj.data.vertices])
    c = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2))
    r = max(max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)) or 1
    cam_data = bpy.data.cameras.new("pcam")
    cam = bpy.data.objects.new("pcam", cam_data)
    scene.collection.objects.link(cam)
    d = Vector((1.2, -1.6, 0.9)).normalized() * r * 1.9
    cam.location = c + d
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam_data.lens = 50
    scene.camera = cam
    scene.render.filepath = str(PREVIEW_DIR / f"{name}.png")
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    for o in hidden:
        o.hide_render = False


def save_blend(path):
    """Optional: keep the source .blend (art/out/ is git-ignored; scripts are the source of truth)."""
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(path))


# REALISM PIPELINE (v2): PBR materials, one MeshPart per material.
# ------------------------------------------------------------------------------------------------
MATERIALS = {k: v for k, v in json.loads((ROOT / "art" / "rebuild" / "materials" / "materials.json").read_text()).items()
             if not k.startswith("_")}

# Realism budgets: TOTAL triangles across all parts of one asset. Each part is still <= 20k (Roblox cap).
BUDGET_V2 = {
    "tree": 14000, "rock": 6000, "prop": 12000, "building": 80000, "lift": 20000,
    "feature": 60000, "room": 200000, "backdrop": 120000, "gear": 6000, "cliff": 40000,
}


def pbr(name):
    """Material for PBR library entry `name` (art/rebuild/materials/materials.json)."""
    if name not in MATERIALS:
        raise KeyError(f"no PBR material {name!r}; see art/rebuild/materials/materials.json")
    mname = f"pbr_{name}"
    m = bpy.data.materials.get(mname)
    if m is None:
        m = bpy.data.materials.new(mname)
        hx = MATERIALS[name]["fallback"]["color"].lstrip("#")
        rgb = [int(hx[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        m.diffuse_color = (*[c ** 2.2 for c in rgb], 1.0)
    return m


def set_pbr(obj, name):
    obj.data.materials.clear()
    obj.data.materials.append(pbr(name))


def box_uv(obj, tile, uv_name="UVMap"):
    """World-scale box projection: each face maps along its dominant axis, 1 UV unit = `tile` studs.
    Gives seamless tiling for SurfaceAppearance textures without manual unwrapping."""
    me = obj.data
    if not me.uv_layers:
        me.uv_layers.new(name=uv_name)
    if me.uv_layers.active is None:
        me.uv_layers.active_index = 0
    uv = me.uv_layers.active.data
    t = float(tile) if tile else 8.0
    verts = me.vertices
    for poly in me.polygons:
        n = poly.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for li in poly.loop_indices:
            co = verts[me.loops[li].vertex_index].co
            if ax == 0:
                u, v = (co.y if n.x > 0 else -co.y), co.z
            elif ax == 1:
                u, v = (-co.x if n.y > 0 else co.x), co.z
            else:
                u, v = co.x, (co.y if n.z > 0 else -co.y)
            uv[li].uv = (u / t, v / t)


def _split_by_material(obj):
    """Separate obj into one object per material. Returns {material_key: object}."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if len(obj.data.materials) > 1:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.separate(type="MATERIAL")
        bpy.ops.object.mode_set(mode="OBJECT")
        objs = list(bpy.context.selected_objects)
    else:
        objs = [obj]
    out = {}
    for o in objs:
        if not o.data.polygons:
            continue
        m = o.data.materials[o.data.polygons[0].material_index] if o.data.materials else None
        key = m.name[4:] if m and m.name.startswith("pbr_") else None
        if key is None or key not in MATERIALS:
            raise RuntimeError(f"part with material {m.name if m else None!r}: every face needs dd.pbr(...) material")
        if key in out:  # same material twice (shouldn't happen after separate) -> join
            out[key] = join([out[key], o], f"tmp_{key}")
        else:
            out[key] = o
    return out


def export_multi(obj, name, category, area, collision="None", colliders=None, rail_path=None, tags=None,
                 extra=None, preview=True, keep_uvs=()):
    """Realism export. Split `obj` by PBR material (dd.pbr names) into parts, box-UV each part at its
    material's tile size (unless the material is uv='custom' or listed in keep_uvs), export
    art/out/fbx/<name>__<material>.fbx per part, and write art/manifest/<name>.json with "parts".
    Same origin/axis conventions as export(). Colliders/rail_path/extra as in export()."""
    assert category in BUDGET_V2, f"unknown category {category}"
    apply_all(obj)
    total = tris(obj)
    if total > BUDGET_V2[category]:
        raise RuntimeError(f"{name}: {total} tris > {category} realism budget {BUDGET_V2[category]}")
    xs, ys, zs = zip(*[tuple(v.co) for v in obj.data.vertices])
    bmin, bmax = Vector((min(xs), min(ys), min(zs))), Vector((max(xs), max(ys), max(zs)))
    if preview:
        render_preview(obj, name)
    parts_objs = _split_by_material(obj)
    FBX_DIR.mkdir(parents=True, exist_ok=True)
    MANIFEST_DIR.mkdir(parents=True, exist_ok=True)
    parts = []
    for key, o in sorted(parts_objs.items()):
        n = tris(o)
        if n > ROBLOX_MAX_TRIS:
            raise RuntimeError(f"{name}: part {key} has {n} tris > 20000; split it or simplify")
        mat = MATERIALS[key]
        if mat.get("uv") != "custom" and key not in keep_uvs:
            box_uv(o, mat.get("tile") or 8)
        pxs, pys, pzs = zip(*[tuple(v.co) for v in o.data.vertices])
        pmin, pmax = Vector((min(pxs), min(pys), min(pzs))), Vector((max(pxs), max(pys), max(pzs)))
        pkey = f"{name}__{key}"
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        o.name = pkey
        fbx = FBX_DIR / f"{pkey}.fbx"
        bpy.ops.export_scene.fbx(filepath=str(fbx), use_selection=True, axis_forward="-Z", axis_up="Y",
                                 bake_space_transform=True, path_mode="STRIP", mesh_smooth_type="FACE",
                                 object_types={"MESH"}, use_mesh_modifiers=True)
        sz = pmax - pmin
        parts.append({"key": pkey, "material": key, "fbx": str(fbx.relative_to(ROOT)), "tris": n,
                      "size": [round(sz.x, 4), round(sz.z, 4), round(sz.y, 4)], "center": b2r((pmin + pmax) / 2)})
    size_b = bmax - bmin
    entry = {
        "name": name, "category": category, "area": area, "fbx": "", "tris": total,
        "size": [round(size_b.x, 4), round(size_b.z, 4), round(size_b.y, 4)],
        "center": b2r((bmin + bmax) / 2), "surface": "pbr", "collision": collision,
        "colliders": colliders or [], "rail_path": [b2r(p) for p in (rail_path or [])],
        "tags": tags or [], "extra": extra or {}, "parts": parts, "version": 2,
    }
    (MANIFEST_DIR / f"{name}.json").write_text(json.dumps(entry, indent=1))
    print(f"[dd] {name}: {total} tris in {len(parts)} parts {[p['material'] for p in parts]}")
    return entry


def smooth(obj, angle_deg=40):
    """Smooth shading with an auto-smooth-like sharp-edge split (realism look). Returns obj."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    try:
        bpy.ops.object.shade_auto_smooth(angle=math.radians(angle_deg))
    except Exception:  # older/newer API
        bpy.ops.object.shade_smooth()
    return obj
