"""Check the saved XML place against the project source, including embedded assets."""
from pathlib import Path
import os, shutil, struct, sys, xml.etree.ElementTree as ET, json, hashlib, subprocess, re
root=Path(__file__).resolve().parents[1]
build=root/'dist'/((sys.argv[1] if len(sys.argv)>1 else 'DontDrop-VisualOverhaul')+'.rbxlx')
entries=json.loads((root/'dist/source-manifest.json').read_text())
by_path={entry['path']:entry for entry in entries}
seen=set()
hosted={}
def verify_packages(folder):
    """Catch a source-only rebuild or a missing package before a Studio handoff."""
    files=root/'art/transfer'
    rows=json.loads((files/'RobloxAssets.json').read_text())
    assert all(row['state']=='Approved' for row in rows)
    images={row['name']:row['assetId'] for row in rows if row['typ']=='Image'}
    packages={'DDI'+row['name']:row['assetId'] for row in rows if row['typ']=='Model'}
    assert len(images)==46 and len(packages)==10
    # The hosted loft still shows the old staircase. Verify the embedded
    # two-pad render and the separate cinematic assets in its place.
    assert images.pop("MapLivingRoom")=="137571430583175"
    card=json.loads((root/'art/reference/cards.json').read_text())["MapLivingRoom"]
    assert card["png"]=="reference/LoftCard.png" and (card["width"],card["height"])==(960,840)
    parts=sorted((root/'src/shared/VisualTextureData/MapLivingRoom').glob("Part*.lua"))
    assert len(parts)==card["chunks"]
    import base64
    compressed=base64.b64decode("".join(p.read_text().split('"')[1] for p in parts),validate=True)
    assert len(compressed)==card["zstdBytes"]
    cinema=json.loads((root/'art/phantom/RobloxAssets.json').read_text())
    embedded=(root/'src/shared/CineAssets.lua').read_text().split("[==[",1)[1].split("]==]",1)[0]
    assert json.loads(embedded)==cinema
    assert all(cinema[k].isdigit() for k in ("Volt","Phantom","Plasma","Arc","Flames","Vortex","Shockwave","Sky","Stage"))
    assert len(cinema["Meshes"])==82 and all(re.fullmatch(r"rbxassetid://\d+",x) for x in cinema["Meshes"].values())
    hosted.update(cinematicMeshes=len(cinema["Meshes"]),loftCard=card["png"])
    script=(root/'src/shared/VisualAssets.lua').read_text()
    assert dict(re.findall(r'(\w+)="rbxassetid://(\d+)"',script))==images
    def name(item):
        return item.findtext('Properties/*[@name="Name"]')
    def asset(item,prop):
        uri=item.findtext(f'Properties/Content[@name="{prop}"]/uri','')
        assert re.fullmatch('rbxassetid://[0-9]+',uri), (name(item),prop)
        return uri.split('//')[1]
    assert sorted(map(name,folder.findall('Item')))==sorted(packages)
    unique=set()
    counts={}
    for model in folder.findall('Item'):
        key=name(model)
        links=list(model.iterfind('.//Item[@class="PackageLink"]'))
        assert len(links)==1 and asset(links[0],'PackageContentSerialize')==packages[key],key
        parts=list(model.iterfind('.//Item[@class="MeshPart"]'))
        entries=json.loads((files/(key[3:]+'.json')).read_text())
        expected=list(entries) if isinstance(entries,dict) else [row['Name'] for row in entries]
        assert sorted(map(name,parts))==sorted(expected),key
        unique.update(asset(p,'MeshContent') for p in parts)
        counts[key]=len(parts)
    assert sum(counts.values())==394
    hosted.update(images=len(images),partsByPackage=counts,uniqueMeshIds=len(unique))
def visit(node,path=''):
    for child in node.findall('Item'):
        name=child.findtext('Properties/*[@name="Name"]') or child.get('class')
        here=path+'.'+name if path else name
        assert name!='DDReferenceQA', 'Temporary test runner included'
        if here=='ServerStorage.DontDropSources':
            assert not hosted,'Duplicate package folder'
            verify_packages(child)
        item=by_path.get(here)
        if item:
            assert here not in seen, 'Duplicate '+here
            assert child.get('class')==item['class'],here
            content=child.findtext('Properties/*[@name="Source"]')
            assert content==(root/item['url']).read_text(), 'Stale source in '+here
            seen.add(here)
        if here=='Workspace.DontDropWorld.Lobby.LobbySpawn':
            pos=child.find('Properties/CoordinateFrame[@name="CFrame"]')
            assert float(pos.findtext('Z'))==(2014 if 'ServerScriptService.DontDropServer.ClubLobby' in by_path else 2029)
            seen.add('spawn')
        if here=='Workspace.DontDropWorld.Lobby.PipBalloonVendor':seen.add('Pip')
        visit(child,here)
visit(ET.parse(build).getroot())
if build.stem in {'DontDrop-Club','DontDrop-PublishReady'}:
    assert hosted,'Studio place is missing the hosted Blender packages'
assert seen==set(by_path)|{'spawn','Pip'},list((set(by_path)|{'spawn','Pip'})-seen)[:10]
compiler=os.environ.get('LUAU_COMPILE') or shutil.which('luau-compile') or root.parent/'tools/bin/luau-compile'
if not Path(compiler).is_file():
    sys.exit("Install luau-compile on PATH or set LUAU_COMPILE to the compiler executable.")
for i in range(0,len(entries),70):
    subprocess.run([str(compiler),'--null',*[str(root/entry['url']) for entry in entries[i:i+70]]],check=True,stdout=subprocess.DEVNULL)
triangles={}
for directory in (root/'art/arcade',root/'art/garden',root/'art/club',root/'art/reference'):
    batches=json.loads((directory/'meshes.json').read_text())
    for key,mesh in batches.items():
        source=directory/mesh['source']
        assert mesh['sha256']==hashlib.sha256(source.read_bytes()).hexdigest(),source
        triangles[directory.name+'/'+key]=mesh['triangles']
        if directory.name=='arcade':continue
        glb=source.with_suffix('.glb').read_bytes()
        assert struct.unpack_from('<4sII',glb)==(b'glTF',2,len(glb)),source
        length,tag=struct.unpack_from('<I4s',glb,12)
        assert tag==b'JSON',source
        doc=json.loads(glb[20:20+length])
        assert doc['meshes'],source
        for geometry in doc['meshes']:
            for primitive in geometry['primitives']:
                assert {'NORMAL','TEXCOORD_0','POSITION'}<=primitive['attributes'].keys(),(source,geometry.get('name'))
                assert primitive.get('mode',4)==4,source
cards=json.loads((root/'art/reference/cards.json').read_text())
for card in cards.values():
    png=root/'art'/card['png']
    assert hashlib.sha256(png.read_bytes()).hexdigest()==card['sha256'],png
print(json.dumps({'file':build.name,'scriptsCompiledAndMatched':len(entries),'sha256':hashlib.sha256(build.read_bytes()).hexdigest(),'bytes':build.stat().st_size,'blenderTriangles':triangles,'verifiedRenderSources':len(cards),'hosted':hosted},indent=2))
