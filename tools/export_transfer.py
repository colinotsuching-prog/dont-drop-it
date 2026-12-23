"""Export the exact runtime mesh streams to uploadable, texture-free Roblox FBX files.

Blender --background --factory-startup --python-exit-code 1 --python tools/export_transfer.py
Optionally append -- FinalGym Club ... to select specific packages.
One Blender unit = one stud. PublishedArt applies a half-turn around Y to
each imported part to correct Studio's local FBX coordinate conversion.
"""
from pathlib import Path
import base64
import hashlib
import json
import re
import struct
import sys

import bpy
import numpy as np
from io_scene_fbx import parse_fbx

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src/server"
OUT = ROOT / "art/transfer"
HEADER = struct.Struct("<3sBHHHfff")
VERTEX = np.dtype([("position", "<i2", 3), ("normal", "i1", 3)])
CLASSROOM = {"ClassroomBase": "MeshData", "ClassroomWalls": "WallDetailData"}


def source(package):
    folder = SRC / CLASSROOM[package] / "Classroom" if package in CLASSROOM else SRC / "ArcadeMeshes" / package
    chunks = re.findall(r"require\(script\.(\w+)\)", (folder / "init.lua").read_text())
    assert chunks, package
    raw = [(folder / f"{chunk}.lua").read_text().strip() for chunk in chunks]
    if package in CLASSROOM:
        return "".join(text.split("[==[")[1].split("]==]")[0] for text in raw).encode()
    return base64.b64decode("".join(text.split('"')[1] for text in raw), validate=True)


def batches(package, raw):
    if package in CLASSROOM:
        for row in json.loads(raw):
            data = np.asarray(row["Vertices"], dtype=np.float64).reshape(-1, 6)
            faces = np.asarray(row["Faces"], dtype=np.int32).reshape(-1, 3) - 1
            attrs = dict(SourceName=row["Name"], Material=row["Material"],
                         Color=[round(255 * v) for v in row["Color"]])
            yield attrs, row["Center"], data[:, :3], data[:, 3:], faces
        return
    pos = 0
    while pos < len(raw):
        rgb, surface, n, t, scale, *center = HEADER.unpack_from(raw, pos)
        pos += HEADER.size
        data = np.frombuffer(raw, dtype=VERTEX, count=n, offset=pos)
        pos += VERTEX.itemsize * n
        faces = np.frombuffer(raw, dtype="<u2", count=t * 3, offset=pos).reshape(-1, 3)
        pos += t * 6
        attrs = dict(SourceName=package + " • " + rgb.hex().upper(), Surface=surface, Color=list(rgb))
        yield attrs, center, data["position"] / scale, data["normal"] / 127., faces
    assert pos == len(raw)


def blender_axes(array):
    return array[:, (0, 2, 1)] * (1, -1, 1)


def add_part(i, attrs, center, vertices, normals, faces):
    name = f"DP{i:03d}"
    assert faces.min() >= 0 and faces.max() < len(vertices)
    # The original streams split positions at every normal discontinuity.
    # Weld identical positions while preserving the normals per face corner.
    a, b, c = vertices[faces].transpose(1, 0, 2)
    cross = np.cross(b - a, c - a)
    good = np.any(cross != 0, axis=1)
    removed = int(len(faces) - good.sum())
    faces = faces[good]
    split = normals[faces].reshape(-1, 3)
    lengths = np.linalg.norm(split, axis=1, keepdims=True)
    split = np.divide(split, lengths, out=np.zeros_like(split), where=lengths > 0)
    points, indices = np.unique(vertices[faces.ravel()], axis=0, return_inverse=True)
    triangles = indices.reshape(-1, 3)
    assert 0 < len(triangles) < 10000 and np.isfinite(points).all(), name
    # Object pivots must be at the actual mesh bounds, including after quantization.
    lo, hi = points.min(axis=0), points.max(axis=0)
    offset = (lo + hi) * .5
    position = np.asarray(center) + offset
    local = points - offset
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(blender_axes(local).tolist(), [], triangles.tolist(), shade_flat=False)
    mesh.update()
    mesh.normals_split_custom_set(blender_axes(split).tolist())
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = blender_axes(position[None, :])[0].tolist()
    attrs.update(Name=name, Center=position.tolist(), Size=(hi - lo).tolist(),
                 Triangles=len(triangles), Vertices=len(points), RemovedDegenerates=removed)
    return local, triangles


def child(parent, tag):
    return next(item for item in parent.elems if item.id == tag)


def verify(path, rows, expected):
    """Check the emitted FBX itself, including local axes and object transforms."""
    root, _ = parse_fbx.parse(str(path))
    objects = child(root, b"Objects")
    meshes = {}
    transforms = {}
    for item in objects.elems:
        assert item.id not in (b"Texture", b"Video", b"Material", b"AnimationStack")
        if item.id not in (b"Geometry", b"Model"):
            continue
        name = item.props[1].split(b"\x00")[0].decode()
        if item.id == b"Geometry":
            meshes[name] = item
        else:
            transforms[name] = {v.props[0]: v.props[4:] for v in child(item, b"Properties70").elems}
    assert len(rows) == len(meshes) == len(transforms)
    for row, (points, faces) in zip(rows, expected):
        name = row["Name"]
        mesh, tf = meshes[name], transforms[name]
        xyz = np.asarray(child(mesh, b"Vertices").props[0]).reshape(-1, 3)
        ix = np.asarray(child(mesh, b"PolygonVertexIndex").props[0]).reshape(-1, 3)
        n = np.asarray(child(child(mesh, b"LayerElementNormal"), b"Normals").props[0]).reshape(-1, 3)
        assert np.allclose(xyz, points, atol=2e-5) and np.array_equal(np.where(ix < 0, ~ix, ix), faces), name
        assert np.isfinite(n).all() and np.allclose(np.linalg.norm(n, axis=1), 1, atol=.002), name
        assert np.allclose(tf.get(b"Lcl Translation", [0]*3), row["Center"], atol=2e-5), (name, tf, row)
        assert np.allclose(tf.get(b"Lcl Rotation", [0]*3), 0, atol=1e-4), name
        assert np.allclose(tf.get(b"Lcl Scaling", [1]*3), 1), name


def export(package):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = 'METRIC'
    bpy.context.scene.unit_settings.scale_length = .01
    # A large single model can fail processing even below the individual
    # mesh budget. Split only the transport file, preserving each index.
    chunks = {"ClassroomWest": (1, 58), "ClassroomCentral": (59, 116), "ClassroomEast": (117, 173)}
    source_name = "ClassroomBase" if package in chunks else package
    data = source(source_name)
    rows, expected = [], []
    for index, batch in enumerate(batches(source_name, data), 1):
        if package in chunks:
            start, end = chunks[package]
            if index < start or index > end:
                continue
        expected.append(add_part(index, *batch))
        rows.append(batch[0])
    path = OUT / (package + ".fbx")
    bpy.context.view_layer.update()
    bpy.ops.export_scene.fbx(filepath=str(path), object_types={'MESH'}, axis_forward='-Z', axis_up='Y',
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
                             use_mesh_modifiers=False, bake_space_transform=True, mesh_smooth_type='OFF',
                             use_triangles=False, bake_anim=False, add_leaf_bones=False)
    verify(path, rows, expected)
    path.with_suffix(".json").write_text(json.dumps(rows, separators=(",", ":")) + "\n")
    info = dict(parts=len(rows), triangles=sum(r["Triangles"] for r in rows),
                maxTriangles=max(r["Triangles"] for r in rows),
                removedDegenerates=sum(r["RemovedDegenerates"] for r in rows),
                sourceSHA256=hashlib.sha256(data).hexdigest(), fbxSHA256=hashlib.sha256(path.read_bytes()).hexdigest())
    print(package, info, flush=True)
    return info


OUT.mkdir(exist_ok=True)
packages = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
report = OUT / "manifest.json"
summary = json.loads(report.read_text()) if packages and report.exists() else {}
if not packages:
    packages = [p.name for p in sorted((SRC / "ArcadeMeshes").iterdir()) if p.is_dir()]
    packages += ["ClassroomWalls", "ClassroomWest", "ClassroomCentral", "ClassroomEast"]
for package in packages:
    summary[package] = export(package)
    report.write_text(json.dumps(summary, indent=2, sort_keys=True) + "\n")
