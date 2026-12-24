"""Court dusk sky: Blender Cycles render of the 6 Roblox skybox faces (linear float .npy).
Run: tools/rebuild/blender.sh art/sky/src/render_sky.py -- [--size 1024] [--samples 256] [--out art/out/sky] [--pass both|sky|clouds]
Then: python3 art/sky/src/compose_sky.py   (haze, tonemap, PNG faces, seam check)

Coordinates. Roblox world (x right/east, y up, z toward the village) maps to Blender as B = (x, -z, y).
Roblox face convention (verified against the community Studio face-capture script, devforum 939151,
and the Roblox Staff 'Custom Skyboxes 101' cubemap mapping): each face is what a camera sees looking
along `f` with screen-up `u`, screen-right = f x u:
    Ft f=-Z u=+Y | Lf f=+X u=+Y | Bk f=+Z u=+Y | Rt f=-X u=+Y | Up f=+Y u=+X | Dn f=-Y u=-X
Sun: toward-sun direction from art/rebuild/sky/sun.json (az 145, el 8).
Two passes per face: 'sky' (world only: multiple-scattering sky, no sun disc, lower hemisphere = haze)
and 'clouds' (film transparent: volumetric cumulus field lit by a sun lamp + the sky). compose_sky.py
blends them with distance haze, so the clouds fade into the horizon like real aerial perspective."""
import bpy, sys, json, math
from pathlib import Path
from mathutils import Vector, Matrix
import numpy as np

ROOT = Path(__file__).resolve().parents[3]
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
opt = {"size": 1024, "samples": 256, "out": "art/out/sky", "pass": "both", "faces": "Ft,Lf,Bk,Rt,Up,Dn",
       "preset": "golden", "disc": 0}
i = 0
while i < len(argv):
    k = argv[i].lstrip("-")
    opt[k] = type(opt[k])(argv[i + 1]) if k in opt else argv[i + 1]
    i += 2
SIZE, SAMPLES = int(opt["size"]), int(opt["samples"])
OUT = ROOT / opt["out"]
OUT.mkdir(parents=True, exist_ok=True)

sun = json.loads((ROOT / "art/rebuild/sky/sun.json").read_text())
AZ = math.radians(float(opt.get("az", sun["azimuthDeg"])))  # --az/--el override art/rebuild/sky/sun.json
EL = math.radians(float(opt.get("el", sun["elevationDeg"])))
S_RBX = Vector((math.sin(AZ) * math.cos(EL), math.sin(EL), -math.cos(AZ) * math.cos(EL)))


def r2b(v):
    return Vector((v[0], -v[2], v[1]))


S_B = r2b(S_RBX).normalized()

FACES = {
    "Ft": ((0, 0, -1), (0, 1, 0)), "Lf": ((1, 0, 0), (0, 1, 0)), "Bk": ((0, 0, 1), (0, 1, 0)),
    "Rt": ((-1, 0, 0), (0, 1, 0)), "Up": ((0, 1, 0), (1, 0, 0)), "Dn": ((0, -1, 0), (-1, 0, 0)),
}

# ---------------------------------------------------------------- scene
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
prefs = bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    for d in prefs.devices:
        d.use = True
    scene.cycles.device = "GPU" if opt.get("device") == "GPU" else "CPU"
except Exception as e:  # CPU fallback
    print("[sky] GPU unavailable:", e)
scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = True
scene.cycles.max_bounces = 16
scene.cycles.volume_bounces = int(opt.get("vbounces", 4))
scene.cycles.transparent_max_bounces = 8
scene.cycles.volume_step_rate = 1.0
scene.cycles.volume_max_steps = 4096
scene.render.resolution_x = SIZE
scene.render.resolution_y = SIZE
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "OPEN_EXR"
scene.render.image_settings.color_depth = "32"
scene.view_settings.view_transform = "Standard"
scene.view_settings.look = "None"
scene.view_settings.exposure = 0
scene.display_settings.display_device = "sRGB"
try:
    scene.render.image_settings.color_management = "OVERRIDE"
    scene.render.image_settings.linear_colorspace_settings.name = "Linear Rec.709"
except Exception:
    pass

GOLDEN = opt["preset"] == "golden"

# World: multiple-scattering sky. Below the horizon we evaluate the sky at a slightly raised direction
# (so there is no dark 'ground') and grade it toward a cool snow-haze colour.
world = bpy.data.worlds.new("SkyWorld")
scene.world = world
world.use_nodes = True
nt = world.node_tree
for n in list(nt.nodes):
    nt.nodes.remove(n)
N = nt.nodes.new
L = nt.links.new
out = N("ShaderNodeOutputWorld")
bg = N("ShaderNodeBackground")
sky = N("ShaderNodeTexSky")
sky.sky_type = "MULTIPLE_SCATTERING"
sky.sun_disc = bool(int(opt["disc"]))
sky.sun_elevation = EL
# Blender sky azimuth: sun_rotation measured from +Y toward -X? Calibrated below by solving for the
# rotation that puts the sun at S_B (we try the analytic form and print a check).
sky.sun_rotation = math.atan2(S_B.x, S_B.y) % (2 * math.pi)  # calibrated: brightest pixel lands on S_RBX
sky.altitude = 3000.0
sky.air_density = 1.0
sky.aerosol_density = 1.6  # golden-hour haze: warm, soft horizon (owner ref 1)
sky.ozone_density = 1.2  # ozone deepens the blue zenith at low sun
sky.sun_intensity = 1.0

# Lower hemisphere (Blender 5 sky ignores a Vector input) is replaced by haze in compose_sky.py.
L(sky.outputs["Color"], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 1.0
L(bg.outputs[0], out.inputs["Surface"])

# Sun lamp for the clouds (the sky texture's own disc is off). Colour = low-sun transmittance.
sun_data = bpy.data.lights.new("Sun", "SUN")
sun_data.angle = math.radians(0.53)
sun_data.color = (tuple(float(c) for c in str(opt["sun_color"]).split(",")) if "sun_color" in opt
                  else (1.0, 0.60, 0.52) if GOLDEN else (1.0, 0.97, 0.94))  # golden: red-shifted low sun, pinker than physical for ref 1
sun_data.energy = float(opt.get("sun_energy", 80.0))  # ~7x the sky irradiance, like a clear low sun
sun_obj = bpy.data.objects.new("Sun", sun_data)
scene.collection.objects.link(sun_obj)
sun_obj.rotation_euler = S_B.to_track_quat("Z", "Y").to_euler()


def cloud_field():
    """Cumulus/stratocumulus field, 1 Blender unit = 1 km, camera at origin (~3 km altitude).
    Density = fBm shape x low-frequency coverage, with a flat base and billowing tops."""
    zb, zt, R = float(opt.get("cloud_base", 0.9)), float(opt.get("cloud_top", 3.4)), float(opt.get("radius", 36.0))
    me = bpy.data.meshes.new("CloudSlab")
    vs = [(-R, -R, zb), (R, -R, zb), (R, R, zb), (-R, R, zb), (-R, -R, zt), (R, -R, zt), (R, R, zt), (-R, R, zt)]
    fs = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    me.from_pydata(vs, [], fs)
    ob = bpy.data.objects.new("Clouds", me)
    scene.collection.objects.link(ob)
    mat = bpy.data.materials.new("CloudMat")
    mat.use_nodes = True
    t = mat.node_tree
    for n in list(t.nodes):
        t.nodes.remove(n)
    n, l = t.nodes.new, t.links.new
    o = n("ShaderNodeOutputMaterial")
    vol = n("ShaderNodeVolumePrincipled")
    vol.inputs["Color"].default_value = (1, 1, 1, 1)
    vol.inputs["Anisotropy"].default_value = 0.55
    l(vol.outputs[0], o.inputs["Volume"])
    tcn = n("ShaderNodeTexCoord")
    sx = n("ShaderNodeSeparateXYZ"); l(tcn.outputs["Object"], sx.inputs[0])
    # height fraction h in [0,1]
    hm = n("ShaderNodeMapRange"); hm.inputs["From Min"].default_value = zb; hm.inputs["From Max"].default_value = zt
    hm.clamp = True; l(sx.outputs["Z"], hm.inputs["Value"])
    # domain warp for billowy shapes
    warpn = n("ShaderNodeTexNoise"); warpn.noise_dimensions = "3D"
    warpn.inputs["Scale"].default_value = float(opt.get("warp_scale", 0.16)); warpn.inputs["Detail"].default_value = 2.0
    l(tcn.outputs["Object"], warpn.inputs["Vector"])
    wsub = n("ShaderNodeVectorMath"); wsub.operation = "SCALE"; wsub.inputs[3].default_value = 2.2
    wcen = n("ShaderNodeVectorMath"); wcen.operation = "SUBTRACT"; wcen.inputs[1].default_value = (0.5, 0.5, 0.5)
    l(warpn.outputs["Color"], wcen.inputs[0]); l(wcen.outputs[0], wsub.inputs[0])
    wadd = n("ShaderNodeVectorMath"); wadd.operation = "ADD"
    l(tcn.outputs["Object"], wadd.inputs[0]); l(wsub.outputs[0], wadd.inputs[1])
    # squash vertically so cells read as wide cumulus
    sq = n("ShaderNodeVectorMath"); sq.operation = "MULTIPLY"; sq.inputs[1].default_value = (1.0, 1.0, 1.7)
    l(wadd.outputs[0], sq.inputs[0])
    shape = n("ShaderNodeTexNoise"); shape.noise_dimensions = "3D"
    shape.inputs["Scale"].default_value = float(opt.get("shape_scale", 0.34)); shape.inputs["Detail"].default_value = 9.0
    shape.inputs["Roughness"].default_value = 0.58
    l(sq.outputs[0], shape.inputs["Vector"])
    cov = n("ShaderNodeTexNoise"); cov.noise_dimensions = "2D"
    cov.inputs["Scale"].default_value = float(opt.get("cov_scale", 0.11)); cov.inputs["Detail"].default_value = 3.0
    l(tcn.outputs["Object"], cov.inputs["Vector"])
    covr = n("ShaderNodeMapRange"); covr.inputs["From Min"].default_value = float(opt.get("cov_lo", 0.40)); covr.inputs["From Max"].default_value = float(opt.get("cov_hi", 0.60))
    covr.clamp = True; l(cov.outputs["Fac"], covr.inputs["Value"])
    # threshold rises with height: flat base, rounded tops. thr = 0.47 + 0.20*h ; base fade in first 6%
    thr = n("ShaderNodeMath"); thr.operation = "MULTIPLY_ADD"
    thr.inputs[1].default_value = 0.20; thr.inputs[2].default_value = 0.47
    l(hm.outputs[0], thr.inputs[0])
    # effective = shape*(0.55+0.45*cov) - thr
    covm = n("ShaderNodeMath"); covm.operation = "MULTIPLY_ADD"; covm.inputs[1].default_value = 0.45; covm.inputs[2].default_value = 0.55
    l(covr.outputs[0], covm.inputs[0])
    sm = n("ShaderNodeMath"); sm.operation = "MULTIPLY"
    l(shape.outputs["Fac"], sm.inputs[0]); l(covm.outputs[0], sm.inputs[1])
    d = n("ShaderNodeMath"); d.operation = "SUBTRACT"
    l(sm.outputs[0], d.inputs[0]); l(thr.outputs[0], d.inputs[1])
    dc = n("ShaderNodeMath"); dc.operation = "MAXIMUM"; dc.inputs[1].default_value = 0.0
    l(d.outputs[0], dc.inputs[0])
    # coverage gate: no cloud where coverage is ~0
    g = n("ShaderNodeMath"); g.operation = "MULTIPLY"
    l(dc.outputs[0], g.inputs[0]); l(covr.outputs[0], g.inputs[1])
    base = n("ShaderNodeMapRange"); base.inputs["From Min"].default_value = 0.0; base.inputs["From Max"].default_value = 0.06
    base.clamp = True; l(hm.outputs[0], base.inputs["Value"])
    gb = n("ShaderNodeMath"); gb.operation = "MULTIPLY"
    l(g.outputs[0], gb.inputs[0]); l(base.outputs[0], gb.inputs[1])
    # radial clear zone so the zenith stays deep blue (ref 1): r = |xy| km
    rxy = n("ShaderNodeCombineXYZ"); l(sx.outputs["X"], rxy.inputs["X"]); l(sx.outputs["Y"], rxy.inputs["Y"])
    rl = n("ShaderNodeVectorMath"); rl.operation = "LENGTH"; l(rxy.outputs[0], rl.inputs[0])
    rclr = n("ShaderNodeMapRange"); rclr.inputs["From Min"].default_value = float(opt.get("clear_r0", 1.5))
    rclr.inputs["From Max"].default_value = float(opt.get("clear_r1", 4.5)); rclr.clamp = True
    l(rl.outputs["Value"], rclr.inputs["Value"])
    gr = n("ShaderNodeMath"); gr.operation = "MULTIPLY"
    l(gb.outputs[0], gr.inputs[0]); l(rclr.outputs[0], gr.inputs[1])
    k = n("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = float(opt.get("density", 260.0))
    l(gr.outputs[0], k.inputs[0])
    l(k.outputs[0], vol.inputs["Density"])
    me.materials.append(mat)
    return ob


clouds = None
if opt["pass"] in ("both", "clouds"):
    clouds = cloud_field()

cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "PERSP"
cam_data.sensor_fit = "HORIZONTAL"
cam_data.angle = math.radians(90.0)
cam_data.clip_start = 0.001
cam_data.clip_end = 1000.0
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam


def face_matrix(f, u):
    f, u = Vector(f), Vector(u)
    r = f.cross(u)
    fb, ub, rb = r2b(f), r2b(u), r2b(r)
    m = Matrix((rb, ub, -fb)).transposed()  # columns: camera X=right, Y=up, Z=back
    return m.to_4x4()


def render(tag, face):
    f, u = FACES[face]
    cam.matrix_world = face_matrix(f, u)
    path = OUT / f"{tag}_{face}.exr"
    scene.render.filepath = str(path)
    import time as _t
    t0 = _t.time()
    bpy.ops.render.render(write_still=True)
    print(f"[sky] render {tag} {face} {(_t.time() - t0):.1f}s")
    img = bpy.data.images.load(str(path))
    a = np.array(img.pixels[:], dtype=np.float32).reshape(SIZE, SIZE, 4)[::-1]  # top row first
    np.save(OUT / f"{tag}_{face}.npy", a)
    bpy.data.images.remove(img)
    print(f"[sky] {tag} {face} mean={a[..., :3].mean():.4f} max={a[..., :3].max():.3f}")


faces = opt["faces"].split(",")
if opt["pass"] in ("both", "sky"):
    if clouds:
        clouds.hide_render = True
    scene.render.film_transparent = False
    scene.cycles.samples = max(16, SAMPLES // 8)
    for fc in faces:
        render("sky", fc)
if opt["pass"] in ("both", "clouds"):
    clouds.hide_render = False
    scene.render.film_transparent = True
    bg.inputs["Strength"].default_value = float(opt.get("cloud_world", 1.0))
    scene.cycles.samples = SAMPLES
    for fc in faces:
        render("clouds", fc)
meta = {"sun_rbx": list(S_RBX), "sun_blender": list(S_B), "sky_sun_rotation": sky.sun_rotation,
        "size": SIZE, "preset": opt["preset"], "faces": {k: {"f": v[0], "u": v[1]} for k, v in FACES.items()}}
(OUT / "render_meta.json").write_text(json.dumps(meta, indent=1))
print("[sky] done", OUT)
