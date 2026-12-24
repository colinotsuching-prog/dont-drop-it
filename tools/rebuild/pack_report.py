#!/usr/bin/env python3
"""List SurfaceAppearances in a saved place that have no TexturePack.

usage: pack_report.py [place.rbxlx]   exit 1 if any copy with maps has no pack.
Writes tools/rebuild/pack_todo.json for pack_skins.luau.
"""
import collections, json, pathlib, sys
import xml.etree.ElementTree as ET

root = pathlib.Path(__file__).resolve().parents[2]
place = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else root / "dist/DontDrop-Club.rbxlx"
MAPS = ("ColorMapContent", "NormalMapContent", "RoughnessMapContent", "MetalnessMapContent")
names, sets, packs = [], collections.defaultdict(list), set()
stack = []
for event, el in ET.iterparse(place, events=("start", "end")):
    if el.tag != "Item":
        continue
    if event == "start":
        stack.append(el)
        continue
    stack.pop()
    if el.get("class") != "SurfaceAppearance":
        continue
    props = el.find("Properties")
    got = {}
    for c in props.findall("Content"):
        uri = c.find("uri")
        got[c.get("name")] = (uri.text or "").split("/")[-1] if uri is not None else ""
    if not any(got.get(m) for m in MAPS):
        continue
    alpha = props.find("token[@name='AlphaMode']").text
    path = ".".join(p.find("Properties/string[@name='Name']").text or "" for p in stack)
    pack = got.get("TexturePackContent", "")
    sets["|".join([got.get(m, "") for m in MAPS] + [alpha])].append((pack, path))
    if pack:
        packs.add(pack)
todo, missing = {}, 0
for key, copies in sets.items():
    blank = sum(1 for p, _ in copies if not p)
    if blank:
        missing += blank
        good = [path for p, path in copies if p]
        todo[key] = {"packed": len(good), "path": good[0] if good else "", "copies": len(copies)}
(root / "tools/rebuild/pack_todo.json").write_text(json.dumps(todo, indent=1))
print(f"{sum(map(len, sets.values()))} surfaces, {len(sets)} sets, {len(packs)} packs, "
      f"{missing} without a pack in {len(todo)} sets")
sys.exit(1 if missing else 0)
