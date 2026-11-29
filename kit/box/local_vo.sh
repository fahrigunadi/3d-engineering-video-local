#!/bin/bash
# local_vo.sh [target_seconds] - full local voice-over pipeline without Higgsfield:
# 1. tts_gen.py (edge-tts or ElevenLabs) -> vo_raw.mp3
# 2. vo_prep.py -> vo_proc.wav
# 3. asr.py + align.py (faster-whisper) -> words.json
# 4. vo_final.sh -> vo_final.wav
set -e
cd "$(dirname "$0")"
while IFS= read -r line; do
  [[ "$line" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]] || continue
  k=${line%%=*}; [ -n "${!k+x}" ] && continue
  v=${line#*=}; v=${v%%[[:space:]]#*}; v="${v%"${v##*[![:space:]]}"}"; export "$k=$v"
done < job.env
PY=${PY:-/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python}
TARGET=${1:-${TARGET_SECONDS:-65.0}}
LANG=${LANG_CODE:-id}

if [ ! -f vo_raw.mp3 ]; then
  echo "== [1/4] Generating TTS voice-over (vo_raw.mp3) =="
  $PY tts_gen.py script.txt vo_raw.mp3 "$LANG"
else
  echo "== [1/4] Using existing vo_raw.mp3 (delete it to regenerate) =="
fi

echo "== [2/4] Tightening pauses & loudness (vo_prep.py target=${TARGET}s) =="
$PY vo_prep.py "$TARGET" vo_raw.mp3

echo "== [3/4] Transcribing & aligning word timings (faster-whisper -> words.json) =="
$PY asr.py vo_proc.wav asr_proc.json "$LANG"
$PY align.py "$LANG"

echo "== [4/4] Building final stereo mix track (vo_final.wav) =="
bash vo_final.sh
echo "LOCAL_VO_DONE: words.json and vo_final.wav are ready."
