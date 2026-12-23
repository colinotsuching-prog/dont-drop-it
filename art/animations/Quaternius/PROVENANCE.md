# Selected vault animation

- User-selected page: https://kinemiq.app/animations/move-vault/
- Public source asset: https://kinemiq.app/wp-content/kinemiq-app/library/clips/safetyvault.glb
- Catalog: https://kinemiq.app/studio/data/catalog.json
- Exact catalog identity: `safetyvault`, source `@quaternius_ual2/UAL2_RM.glb#SafetyVault_Armature.001`.
- Original creator/package: Universal Animation Library 2 by Quaternius, https://quaternius.itch.io/universal-animation-library-2
- License: CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/
- KinemIQ source/license explanation: https://kinemiq.app/sources/

The original downloaded GLB contains the same Quaternius CC0 credit in its glTF
asset copyright. `source-catalog-entry.json` archives the clip's catalog entry.
SHA-256: `9463230dd7117412ebd016dbab9109901a7a1384077d9e8e9ace6b4bb4d8a58b`.

KinemIQ retargeted the original Quaternius SafetyVault onto its humanoid and
resampled it to 30 fps. This project imports that exact GLB into Blender, converts
its anatomical segment rotations into the canonical R15 joint hierarchy, and
samples all 23 frames (0.733333 seconds). Source root translation (3.027435 m
forward) is removed from playback because the authoritative traversal service
controls position and collision clearance. No artificial vault poses replace the
selected clip. Runtime playback retimes the full clip to the server's 0.66-second
vault, or 0.5-second quick vault, with short entry/exit blends.

Rebuild: Blender `--background --python dont-drop/tools/retarget_vault.py`.
Validate/render: Blender `--background --python dont-drop/tools/validate_vault.py`.
The saved `.blend` retains both the original source animation and R15 retarget.
The FBX is a local export; no published Roblox animation asset ID is claimed.
