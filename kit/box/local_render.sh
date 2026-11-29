#!/bin/bash
# local_render.sh - full local render, QA scan, caption burn-in, encoding, and sync verification (no Higgsfield needed).
# usage: bash local_render.sh [first_frame] [last_frame]
set -e
cd "$(dirname "$0")"
[ -f vo_final.wav ] || bash vo_final.sh
. ./job.sh
echo "== Starting local render: $NAME ($DUR s, $FRAMES frames, $PROCS processes, SPP=$SPP, device=$KIT_DEVICE) =="
t0=$(date +%s)
bash render.sh "$@"
bash finish.sh > logs/finish.log 2>&1
cat logs/finish.log
TOP=$($PY - << 'EOF_PY'
import json, os, numpy as np
q = os.environ['QA']
if not os.path.exists(q + '/scan_th.npy') or not os.path.exists(q + '/scan_list.json'): raise SystemExit()
x = np.load(q + '/scan_th.npy').astype(np.float32); sus = json.load(open(q + '/scan_list.json'))['suspects']
def blocks(v): return v.reshape(v.shape[0], 8, 24, 6, 18, 3).mean(axis=(2, 4, 5))
sc = {}
for f in sus:
    i = f - 1; a = blocks(np.abs(x[i:i + 1] - x[i - 1:i]))[0]; b = blocks(np.abs(x[i + 1:i + 2] - x[i:i + 1]))[0]; c = blocks(np.abs(x[i + 1:i + 2] - x[i - 1:i]))[0]; sc[f] = float((np.minimum(a, b) - c).max())
print(' '.join(str(f) for f in sorted(sorted(sc, key=lambda f: -sc[f])[:12])))
EOF_PY
)
if [ -n "$TOP" ]; then
  echo "Building suspect crops for frames: $TOP"
  set -- $TOP
  $PY trip_png.py "$FR" "$QA/scan" "$QA/trip_1.jpg" ${@:1:6}
  [ $# -gt 6 ] && $PY trip_png.py "$FR" "$QA/scan" "$QA/trip_2.jpg" ${@:7:6}
fi
echo "LOCAL_RENDER_DONE in $(( $(date +%s) - t0 )) s -> $PWD/$OUT and $PWD/$CLEAN"
