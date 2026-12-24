"""Bundle exported kit parts into a few light GLBs, one set per tag.
Run: tools/rebuild/blender.sh art/rebuild/src/pack_kit.py -- [district props ...]      (no names = every tag)
Writes art/rebuild/pack/<tag>_<n>.glb and <tag>.json (the numbers build_kit.luau restores after import).

What it does to keep loading short:
- plain painted materials (enamel, steel, rubber, cloth trims, skyline) become swatches of ONE small atlas, and all such parts
  of an asset are joined into one mesh with material "painted". A single painted part keeps its own key and name, only its UVs move.
- every other texture gets a size: colour 1024 for the few listed hero surfaces, else 512 or 256. A normal map is kept only when it
  bends light visibly, and look-alike materials share one. A nearly even roughness map becomes one of four tiny shared ones.
- the same material always yields the same pixels in every tag, so Roblox can reuse one upload."""
import bpy, json, sys, tempfile
from pathlib import Path
import numpy as np
from mathutils import Matrix
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import dd
ROOT = Path(__file__).resolve().parents[3]; R = ROOT / "art/rebuild"
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
LIMIT = 15e6  # Open Cloud takes 20 MB a file
mats = json.loads((R / "materials/materials.json").read_text())

TAGS = {   # name prefixes of the assets in each tag
    "classroom": ["cls_"], "living": ["lvg_"], "market": ["mkt_"], "gym": ["gym_"], "fountain": ["ability_fountain", "ability_charm", "ability_lantern"],
    "props": ["ability_bench", "crate_wood", "hero_balloon", "plant_", "planter_box", "street_bench", "xmas_", "ring_floor", "ring_barrier", "ring_gate", "ring_mast", "ring_plant"],
    "district": ["lobby_"],
}
OUTDOOR = ("district", "props", "fountain")
# ---- swatches: material -> (roughness, metalness). Order fixes the cell, so only ever append.
SWATCH = {"metal_red": (.36, 0), "metal_blue": (.36, 0), "metal_yellow": (.36, 0), "metal_navy": (.38, 0), "metal_teal": (.36, 0), "metal_green": (.36, 0), "metal_steel": (.42, .8), "metal_brass": (.36, .8),
          "lvg_enamel": (.36, 0), "plastic_white": (.40, 0), "rubber_black": (.75, 0), "paint_line": (.55, 0), "terracotta": (.8, 0), "soil": (.93, 0), "snow": (.65, 0), "bark": (.9, 0),
          "fabric_navy": (.88, 0), "fabric_red": (.88, 0), "fabric_mustard": (.88, 0), "wood_dark": (.65, 0),
          "haze_sand": (.95, 0), "haze_rose": (.95, 0), "haze_lilac": (.95, 0), "haze_blue": (.95, 0), "haze_band": (.95, 0), "haze_hill": (.95, 0)}
OUTDOOR_ONLY = {"fabric_navy", "fabric_red", "fabric_mustard", "wood_dark"}        # seen close as curtains and furniture indoors, so textured there
COLS, ROWS, CELL = 8, 4, 64
# ---- textured materials
HERO = {"paver_stone", "mural_1", "mural_2", "mural_3", "mural_4", "cls_board", "cls_posters", "cls_paper", "cls_floor", "lvg_rug", "lvg_art", "lvg_floor",
        "mkt_goods", "mkt_fresh", "mkt_signs", "mkt_floor", "gym_emblem", "gym_art", "gym_floor"}
SMALL = {"hazard", "glass_window", "leather_brown", "snow", "bark"}
NO_MAPS = {"bulb_warm", "window_warm", "lvg_flame"} | {m for m in mats if m.startswith("glow_")}      # build_kit.luau turns these into Neon
NORMAL_FROM = {**{f"mural_{i}": "mural_1" for i in (2, 3, 4)}, **{m: "wood_paint_teal" for m in mats if m.startswith("wood_paint_")},
               **{m: "fabric_navy" for m in mats if m.startswith("fabric_")}, **{m: "gym_brick_navy" for m in mats if m.startswith("gym_brick_")},
               "lvg_weave_mustard": "lvg_weave_cream", "lvg_weave_teal": "lvg_weave_cream"}
NORMAL_OFF = {"chainlink", "needles", "crystal", "sand_court", "asphalt", "concrete", "wood_dark", "wood_crate"}
NORMAL_SMALL = {"leaf_broad", "fabric_navy", "mosaic", "leather_brown", "mkt_wicker", "lvg_knit", "carpet_grey"}
FLAT_NORMAL, FLAT_ROUGH = 4.6, .075       # degrees rms, standard deviation
STEPS = (.12, .30, .50, .80)


def read(name, kind):
    f = R / "materials" / name / f"{kind}.png"
    if not f.exists(): return None
    im = bpy.data.images.load(str(f)); im.colorspace_settings.name = "Non-Color"
    a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a)
    a = a.reshape(im.size[1], im.size[0], 4); bpy.data.images.remove(im); return a

def shrink(a, n):
    k = a.shape[0] // n
    if k <= 1: return a
    if a[..., 3].min() < .999:                                     # weigh colour by alpha so cutouts keep clean rims
        w = a[..., 3:4] + 1e-3; c = (a[..., :3] * w).reshape(n, k, n, k, 3).sum((1, 3)) / w.reshape(n, k, n, k, 1).sum((1, 3))
        return np.dstack([c, a[..., 3].reshape(n, k, n, k).mean((1, 3))])
    return a.reshape(n, k, n, k, 4).mean((1, 3))

TMP = Path(tempfile.mkdtemp(prefix="ddpack_"))
made = {}
def image(name, a, data, alpha=False):
    """Write once as PNG, reload per scene: the GLB then holds exactly these bytes."""
    f = TMP / f"{name}.png"
    if name not in made:
        h, w = a.shape[:2]
        im = bpy.data.images.new(name, w, h, alpha=alpha); im.colorspace_settings.name = "Non-Color"; im.alpha_mode = "CHANNEL_PACKED"
        im.pixels.foreach_set(np.ascontiguousarray(a, np.float32).ravel()); im.filepath_raw = str(f); im.file_format = "PNG"; im.save(); bpy.data.images.remove(im); made[name] = (w, h)
    im = bpy.data.images.get(name) or bpy.data.images.load(str(f)); im.name = name
    im.colorspace_settings.name = "Non-Color" if data else "sRGB"; return im

def full(v, n): return np.dstack([np.full((n[1], n[0]), v, np.float32)] * 3 + [np.ones((n[1], n[0]), np.float32)])

def atlas():
    """Swatches, bottom to top a soft shade: painted things sit darker near the ground, far city fades into haze instead."""
    if "painted_color" not in made:
        c, r, m = (full(.5, (COLS * CELL, ROWS * CELL)) for _ in range(3)); v = np.linspace(-1, 1, CELL, dtype=np.float32)[:, None, None]
        for i, (n, (ro, me)) in enumerate(SWATCH.items()):
            y, x = i // COLS * CELL, i % COLS * CELL; q = np.array([int(mats[n]["fallback"]["color"][j:j + 2], 16) / 255 for j in (1, 3, 5)], np.float32)
            if n.startswith("haze_"):
                far = np.array([.90, .85, .80], np.float32); t = np.clip(.38 - .38 * v, 0, .7); cell = q * (1 - t) + far * t
            else: cell = np.where(v < 0, q * (1 + .16 * v), q + (np.array([1, .97, .9], np.float32) - q) * .10 * v)
            c[y:y + CELL, x:x + CELL, :3] = cell; r[y:y + CELL, x:x + CELL, :3] = ro; m[y:y + CELL, x:x + CELL, :3] = me
        return image("painted_color", c, False), image("painted_roughness", r, True), image("painted_metalness", m, True)
    return image("painted_color", None, False), image("painted_roughness", None, True), image("painted_metalness", None, True)

plan = {}
def textures(name, tag):
    """-> dict slot: image. Pixels depend only on the material, never on the tag."""
    if name in NO_MAPS or name == "glass_window" and tag != "district": return {}
    if name not in plan:
        p = plan[name] = {}; size = 1024 if name in HERO else 256 if name in SMALL else 512
        p["color"] = (f"{name}_color", shrink(read(name, "color"), size), bool(mats[name].get("alpha")))
        src = NORMAL_FROM.get(name, name); a = None if name in NORMAL_OFF else read(src, "normal")
        if a is not None:
            n = shrink(a, 512)[..., :3] * 2 - 1; bend = np.degrees(np.arcsin(min(1, np.sqrt((n[..., :2] ** 2).sum(-1).mean()))))
            if bend > FLAT_NORMAL:
                n = shrink(a, 256 if src in NORMAL_SMALL else 512); q = n[..., :3] * 2 - 1; n[..., :3] = q / np.linalg.norm(q, axis=-1, keepdims=True) * .5 + .5; p["normal"] = (f"{src}_normal", n, False)
        a = read(name, "roughness"); s = shrink(a, 512)[..., 0]
        if s.std() > FLAT_ROUGH and name not in ("chainlink", "roof_corrugated"): p["roughness"] = (f"{name}_roughness", shrink(a, 512), False)
        else:
            v = min(STEPS, key=lambda t: abs(t - s.mean())); p["roughness"] = (f"even_{round(v * 100)}_roughness", full(v, (32, 32)), False)
        print(f"[tex] {name}: " + ", ".join(f"{k} {v[0]} {v[1].shape[1]}" for k, v in p.items()))
    return {k: image(v[0], v[1], k != "color", v[2]) for k, v in plan[name].items()}

def material(name, tag):
    old = bpy.data.materials.get("ddkit_" + name)
    if old: return old
    m = bpy.data.materials.new("ddkit_" + name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    if name == "painted": t = dict(zip(("color", "roughness", "metalness"), atlas()))
    else: t = textures(name, tag)
    def node(im): n = nt.nodes.new("ShaderNodeTexImage"); n.image = im; return n
    if not t:
        h = mats[name]["fallback"]["color"]; b.inputs["Base Color"].default_value = (*[(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (1, 3, 5)], 1)
    if "color" in t:
        c = node(t["color"]); nt.links.new(c.outputs["Color"], b.inputs["Base Color"])
        if mats.get(name, {}).get("alpha"): nt.links.new(c.outputs["Alpha"], b.inputs["Alpha"])
    for kind, slot in (("roughness", "Roughness"), ("metalness", "Metallic")):
        if kind in t: nt.links.new(node(t[kind]).outputs["Color"], b.inputs[slot])
    if "normal" in t:
        nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(node(t["normal"]).outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    return m

def bring(p):
    """One exported part, in Blender studs around its asset origin."""
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.fbx(filepath=str(ROOT / p["fbx"]))
    obs = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    assert len(obs) == 1, p["key"]
    o = obs[0]; o.data.transform(o.matrix_world); o.parent = None; o.matrix_world = Matrix(); return o

def bounds(o):
    a = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", a); a = a.reshape(-1, 3); return a.min(0), a.max(0)

def pack(tag):
    assets, jobs = [], []                                          # job: (key, bundle material, [source parts], z range)
    swatch = [m for m in SWATCH if tag in OUTDOOR or m not in OUTDOOR_ONLY]
    for f in sorted((R / "manifest").glob("*.json")):
        m = json.loads(f.read_text())
        if not any(m["name"].startswith(o) for o in TAGS[tag]): continue
        paint = [p for p in m["parts"] if p["material"] in swatch]
        z = (min((p["center"][1] - p["size"][1] / 2 for p in paint), default=0), max((p["center"][1] + p["size"][1] / 2 for p in paint), default=0))
        rows = [(p["key"], p["material"], p["material"], [p]) for p in m["parts"] if p["material"] not in swatch]
        if paint: rows.append((paint[0]["key"], paint[0]["material"], "painted", paint) if len(paint) == 1 else (f"{m['name']}__painted", "painted", "painted", paint))
        assets.append((m["name"], [r[0] for r in rows])); jobs += [(*r, z) for r in rows]
    by = {}
    for j in jobs: by.setdefault(j[2], []).append(j)
    weight = lambda n: 2.5e5 + 75 * sum(p["tris"] for j in by[n] for p in j[3]) + (1.6e6 if n in HERO else 0)
    packs = []
    for n in sorted(by, key=weight, reverse=True):
        w = weight(n)
        for p in packs:
            if p[0] + w < LIMIT: p[0] += w; p[1].append(n); break
        else: packs.append([w, [n]])
    out, row = {"tag": tag, "packs": [], "assets": []}, {}
    for old in (R / "pack").glob(f"{tag}_[0-9].glb"): old.unlink()
    for i, (_, names) in enumerate(packs, 1):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        for name in names:
            for key, shown, bundle, parts, (z0, z1) in by[name]:
                obs = []
                for p in parts:
                    o = bring(p); lo, hi = bounds(o)
                    got, want = dd.b2r((lo + hi) / 2), p["center"]
                    assert max(abs(a - b) for a, b in zip(got, want)) < .03, (p["key"], got, want)
                    if bundle == "painted":
                        c = list(SWATCH).index(p["material"]); uv = o.data.uv_layers.active or o.data.uv_layers.new(name="UVMap"); n = len(o.data.loops)
                        vi = np.empty(n, np.int32); o.data.loops.foreach_get("vertex_index", vi); co = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", co)
                        h = np.clip((co[2::3][vi] - z0) / (z1 - z0), 0, 1) if z1 - z0 > 1 else np.full(n, .5)
                        q = np.empty(n * 2, np.float32); q[::2] = (c % COLS + .5) / COLS; q[1::2] = (c // COLS + .14 + .72 * h) / ROWS; uv.data.foreach_set("uv", q); uv.name = "UVMap"
                    o.data.materials.clear(); o.data.materials.append(material(bundle, tag)); obs.append(o)
                if len(obs) > 1:
                    bpy.ops.object.select_all(action="DESELECT")
                    for o in obs: o.select_set(True)
                    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join()
                o = obs[0]; lo, hi = bounds(o); tris = sum(p["tris"] for p in parts)
                assert tris < 20000 and len(o.data.materials) == 1 and sum(len(f.vertices) - 2 for f in o.data.polygons) == tris, (key, tris, sum(len(f.vertices) - 2 for f in o.data.polygons), [(p["key"], p["tris"]) for p in parts])
                o.data.transform(Matrix.Translation([-(a + b) / 2 for a, b in zip(lo, hi)])); o.name = o.data.name = key
                s = hi - lo; mt = mats.get(shown, {})
                row[key] = {"key": key, "material": shown, "size": [round(float(s[0]), 4), round(float(s[2]), 4), round(float(s[1]), 4)], "center": dd.b2r([float(v) for v in (lo + hi) / 2]),
                            "tris": tris, "alpha": bool(mt.get("alpha")), "fallback": mt.get("fallback"), "from": [p["material"] for p in parts]}
        f = R / f"pack/{tag}_{i}.glb"; n = len(bpy.context.scene.objects)
        bpy.ops.export_scene.gltf(filepath=str(f), export_format="GLB", export_yup=True, export_apply=False, export_animations=False, export_cameras=False, export_lights=False)
        out["packs"].append({"file": f.name, "parts": n, "materials": names, "bytes": f.stat().st_size})
        print(f"[pack] {f.name} parts={n} mats={len(names)} {f.stat().st_size / 1e6:.1f} MB")
    out["assets"] = [{"name": a, "parts": [row[k] for k in keys]} for a, keys in assets]
    (R / f"pack/{tag}.json").write_text(json.dumps(out)); print("[pack] assets", len(assets), tag)

for t in [a for a in args if a in TAGS] or TAGS: pack(t)
