#!/bin/bash
# Run a Blender build script headless while holding one of 2 machine-wide slots (16 GB RAM rule).
# Usage: tools/rebuild/blender.sh art/<area>/build_x.py [-- script args]
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOCKS="$ROOT/.locks"; mkdir -p "$LOCKS"
SLOT=""
while [ -z "$SLOT" ]; do
  for s in 1 2; do
    if mkdir "$LOCKS/blender.$s" 2>/dev/null; then
      echo $$ > "$LOCKS/blender.$s/pid"; SLOT=$s; break
    fi
    # reclaim a slot whose owner died
    p=$(cat "$LOCKS/blender.$s/pid" 2>/dev/null)
    if [ -n "$p" ] && ! kill -0 "$p" 2>/dev/null; then rm -rf "$LOCKS/blender.$s"; fi
  done
  [ -z "$SLOT" ] && sleep 3
done
trap 'rm -rf "$LOCKS/blender.$SLOT"' EXIT INT TERM
SCRIPT="$1"; shift
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python-exit-code 1 --python "$SCRIPT" "$@"
