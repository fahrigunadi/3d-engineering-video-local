#!/bin/bash
# final_check.sh [url_or_local_path_of_final_mp4] [expected_md5] [lang]: independent check of the finished file in the job folder
cd "$(dirname "$0")" && . ./job.sh 2>/dev/null || true
PY=${PY:-/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python}
SRC="${1:-$OUT}"; rm -f final.mp4 asr_final.json
if [[ "$SRC" =~ ^https?:// ]]; then curl -fsSL -o final.mp4 "$SRC"; else cp "$SRC" final.mp4; fi
ls -la final.mp4 && m=$(md5sum final.mp4 | cut -d' ' -f1) && echo "md5 $m $([ -z "$2" ] || [ "$m" = "$2" ] && echo MATCH || echo DIFFERENT)"
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,pix_fmt,color_space,nb_frames,sample_rate,channels:format=duration,size -of compact=p=0:nk=0 final.mp4 | tr '\n' ' '; echo
ffmpeg -hide_banner -nostats -i final.mp4 -af ebur128=peak=true -f null - 2>&1 | grep -E "^\s+I:|Peak:" | tr -s ' ' | tr '\n' ' '; echo
$PY asr.py final.mp4 asr_final.json ${3:-${LANG_CODE:-id}} && $PY sync_check.py
echo FINAL_CHECK_DONE
