"""Verify each baked Blender action actually ships, with exact cues and continuous loops."""
import base64
import json
import math
from pathlib import Path
import re
import struct

root = Path(__file__).resolve().parents[1]
source = (root/'src/client/CourtMotionData.lua').read_text()
manifest = json.loads((root/'art/motion-pass/actions.json').read_text())
assert (root/'art/motion-pass/Court.blend').stat().st_size > 10000
pattern = r' (\w+)={Duration=([\d.]+),Loop=(true|false),Markers={(.*?)},Bones={(.*?)},Data="([^"]+)"}'
takes = {}
worst = (0,'')
for name, duration, loop, markers, bones, data in re.findall(pattern,source):
    clip = manifest[name]
    payload = base64.b64decode(data,validate=True)
    bones = json.loads('['+bones+']')
    assert len(set(bones))==len(bones)
    assert float(duration)==clip['duration']
    assert len(payload)==clip['bytes']
    marks = {k:float(v) for k,v in re.findall(r'(\w+)=([\d.]+)',markers)}
    assert marks==clip['markers']
    frames = {}
    offset = 0
    prev = None
    while offset < len(payload):
        t = struct.unpack_from('<H',payload,offset)[0]
        assert prev is None or t>prev
        offset += 2
        pose = {}
        for bone in bones:
            q = tuple(c/32767 for c in struct.unpack_from('<4h',payload,offset))
            offset += 8
            assert abs(math.hypot(*q)-1)<.00004
            if prev is not None:
                last = frames[prev][bone]
                similarity = abs(sum(a*b for a,b in zip(last,q))) / (math.hypot(*last)*math.hypot(*q))
                speed = math.degrees(2*math.acos(min(1,similarity)))*100/(t-prev)
                worst = max(worst,(speed,name+' '+bone))
            pose[bone] = q
            if bone=='LowerTorso':
                pos = struct.unpack_from('<3h',payload,offset)
                assert max(abs(c)for c in pos)<5000
                offset += 6
                pose['Position'] = pos
        frames[t] = pose
        prev = t
    assert len(frames)==clip['frames']
    assert min(frames)==0 and max(frames)==round(float(duration)*100)
    assert all(round(t*100)in frames for t in marks.values())
    if loop=='true':
        assert frames[0]==frames[prev],name
    takes[name] = frames
assert len(takes)==len(manifest)==20
assert {name for name,frames in takes.items() if 'Contact' in manifest[name]['markers']}=={'Tap','Hit','PowerHit'}
assert all(manifest[name]['markers']['Contact']==.13 for name in ('Tap','Hit','PowerHit'))
assert len({takes[name][13]['RightUpperArm'] for name in ('Tap','Hit','PowerHit')})==3
for name in ('Walk','Run','Sprint'):
    assert manifest[name]['markers']=={'RightPlant':0,'LeftPlant':.4}
assert all('LowerTorso' not in p for p in takes['Idle'].values())
assert worst[0] < 3000,worst
print(f'PASS Blender motion data: {len(takes)} clips, {sum(map(len,takes.values()))} samples, continuous loops, timed contacts. Peak rotation {worst[0]/60:.1f} degrees/frame at 60 Hz ({worst[1]}).')
