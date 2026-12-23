"""Embed voting thumbnails from Blender masters within the editable-image budget."""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pack_card_rgba import PROJECT, pack

catalog = {}
for name, png, limit in [
    ('MapLivingRoom', 'reference/LoftCard.png', 960),
    ('MapSupermarket', 'reference/Supermarket.png', 1024),
    ('MapGym', 'reference/Gym.png', 1024),
    ('MapClassroom', 'arcade/Classroom-preview.png', 1024),
    ('MapOutlook', 'garden/Chooser.png', 960),
    ('MapEmblem', 'garden/Emblem.png', 256),
]:
    catalog[name] = dict(png=png, **pack(name, PROJECT / 'art' / png, limit))
(PROJECT / 'art/reference/cards.json').write_text(json.dumps(catalog, indent=2) + '\n')
