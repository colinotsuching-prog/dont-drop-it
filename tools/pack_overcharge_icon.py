"""Repack only Overcharge with the shared UI sprite encoder in Blender."""
from pathlib import Path
import runpy

packer = runpy.run_path(str(Path(__file__).with_name('pack_generated_icons.py')))
packer['main'](only='Ability_Overcharge')
