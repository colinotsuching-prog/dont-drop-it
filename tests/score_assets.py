"""Offline score export checks. Run with Python 3 and Pillow."""
import hashlib
import json
import re
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art/score"
BLENDER = ART / "blender"
SHEETS = {"Fire", "Lightning", "Smoke", "Energy"}
MASKS = {"Scars", "Shock", "Spiral", "Streak"}
MESHES = {"Comet", "Crown", "Crystal", "Fang", "Flare", "Helix", "Rock", "Scythe", "Star"}


def check_manifest():
    assets = json.loads((ART / "RobloxAssets.json").read_text())
    paths = {"Geometry": "blender/ScoreGeometry.fbx"}
    paths.update({key: f"floor/{key}.png" for key in MASKS})
    paths.update({key: f"flipbooks/{key}.png" for key in SHEETS})
    ids = []
    for key, path in paths.items():
        record = assets[key]
        assert record["f"] == path and record["state"] == "Approved", key
        assert re.fullmatch(r"[1-9]\d*", record["id"]), key
        ids.append(record["id"])
    assert assets["Meshes"].keys() == MESHES
    for key, uri in assets["Meshes"].items():
        assert re.fullmatch(r"rbxassetid://[1-9]\d*", uri), key
        ids.append(uri.split("//")[1])
    assert len(ids) == len(set(ids)), "Duplicate asset IDs"


def alpha(path, size):
    with Image.open(path) as image:
        assert image.format == "PNG" and image.size == size and image.mode == "RGBA", path
        return image.getchannel("A")


def check_textures():
    report = json.loads((ART / "effekseer/render.json").read_text())
    assert report.keys() == SHEETS
    for key in MASKS | SHEETS:
        path = ART / ("floor" if key in MASKS else "flipbooks") / f"{key}.png"
        channel = alpha(path, (1024, 1024))
        low, high = channel.getextrema()
        assert low == 0 and high > 0, path
        if key in MASKS:
            continue
        assert hashlib.sha256(path.read_bytes()).hexdigest() == report[key]["sha256"], key
        nodes = ET.parse(ART / f"effekseer/{key}.efkproj").findall("./Root/Children/Node")
        assert len(nodes) == report[key]["nodeCount"] > 0, key
        frames = [channel.crop((x, y, x+256, y+256)).tobytes()
                  for y in range(0, 1024, 256) for x in range(0, 1024, 256)]
        assert len({hashlib.sha256(frame).digest() for frame in frames}) == 16, key
        coverage = [round(sum(frame) / (255 * len(frame)), 4) for frame in frames]
        assert coverage == report[key]["coverage"], key


def check_geometry():
    report = json.loads((BLENDER / "ScoreGeometry.json").read_text())
    fbx = (BLENDER / "ScoreGeometry.fbx").read_bytes()
    assert hashlib.sha256(fbx).hexdigest() == report["fbxSHA256"]
    module = (ROOT / "src/shared/ScoreGeometry.lua").read_bytes()
    assert len(module) == report["moduleBytes"]
    # The generator emits four numeric tables per shape. Parse them as data.
    rows = re.findall(r"(\w+)=\{V=(.+),\nF=(.+),\nSize=(.+),\nKeys=(.+?\}\})\}", module.decode())
    assert {row[0] for row in rows} == report["shapes"].keys() == MESHES
    triangles = 0
    for name, *fields in rows:
        vertices, faces, size, keys = [json.loads(s.replace("{", "[").replace("}", "]")) for s in fields]
        assert report["shapes"][name] == dict(vertices=len(vertices), triangles=len(faces), size=size), name
        assert all(len(f) == len(set(f)) == 3 and 1 <= min(f) <= max(f) <= len(vertices) for f in faces), name
        assert [round(max(axis)-min(axis), 5) for axis in zip(*vertices)] == size, name
        times = [t for t, scale, yaw, lift in keys]
        assert times[0] == 0 and times[-1] == 1 and times == sorted(set(times)), name
        triangles += len(faces)
    assert triangles == report["triangles"]
    study = report["study"]
    frames = sorted((BLENDER / "frames").glob("Tide_*.png"))
    assert len(frames) == study["frames"] == 61 and study["fps"] == 30
    coverage = []
    for i, path in enumerate(frames, 1):
        assert path.name == f"Tide_{i:02d}.png"
        channel = alpha(path, (896, 560))
        box = channel.getbbox()
        assert not box or (min(box[:2]) > 0 and box[2] < 896 and box[3] < 560), path
        coverage.append(sum(value * count for value, count in enumerate(channel.histogram())))
    assert coverage[-1] == 0 and coverage.index(max(coverage)) + 1 == study["peak"]


if __name__ == "__main__":
    check_manifest()
    check_textures()
    check_geometry()
    print("PASS 9 meshes, 61 Blender frames, 4 masks, 64 Effekseer frames and 18 Roblox asset IDs")
