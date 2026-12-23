"""Embed all five original gym renders at their native camera resolution."""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_card_rgba import PROJECT, pack

art = PROJECT / 'art/matchmaking'
manifest = {}
for mode in range(1, 6):
    name = f'Mode{mode}'
    path = art / (name + '.png')
    card = pack(name, path)
    assert (card['width'], card['height']) == ((756, 712) if mode == 5 else (624, 384))
    manifest[name] = dict(source=path.name, **card)
(art / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
