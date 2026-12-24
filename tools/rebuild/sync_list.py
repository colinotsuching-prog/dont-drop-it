"""Write .locks/sync.json: source files that differ from the v80 import (or were added), in manifest form."""
import json,subprocess
from pathlib import Path
root=Path(__file__).resolve().parents[2]
subprocess.run(["python3",str(root/"tools/sync_manifest.py")],check=True,capture_output=True)
names=set(subprocess.run(["git","diff","--name-only","68e0dde","--","src"],cwd=root,capture_output=True,text=True,check=True).stdout.split())
names|=set(subprocess.run(["git","ls-files","-o","--exclude-standard","src"],cwd=root,capture_output=True,text=True,check=True).stdout.split())
rows=[e for e in json.loads((root/"dist/source-manifest.json").read_text()) if e["url"] in names]
(root/".locks/sync.json").write_text(json.dumps(rows));print([r["path"] for r in rows])
gone=subprocess.run(["git","diff","--name-only","--diff-filter=D","68e0dde","--","src"],cwd=root,capture_output=True,text=True,check=True).stdout.split()
if gone: print("DELETED in source, remove from the place by hand:",gone)
