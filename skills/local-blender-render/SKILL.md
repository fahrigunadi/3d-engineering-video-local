---
name: local-blender-render
description: Renders a Blender animation (bpy, Cycles) locally through to a finished MP4 video, with multi-process rendering, frame scan QA, word-by-word captions, BT.709 encoding, colour/loudness checks, and audio sync verification.
---

# Local Blender Render (No Higgsfield)

Renders a prepared job folder in `/home/fahri/opencode-lab/3d-engineering-video/jobs/<job>` locally on Arch Linux (Intel Core Ultra 7 155H 22 threads) using Blender 5.3 (`bpy`) and `ffmpeg`.

## Environment

- Python 3.13 venv: `PY=/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python`
- Kit path: `KIT=/home/fahri/opencode-lab/3d-engineering-video/kit`
- Job folder: contains `job.env`, `$SCENE`, `script.txt`, `keywords.txt`, `words.json`, `vo_proc.wav`, `vo_final.wav`, and all kit scripts copied by `bash $KIT/newjob.sh <job_dir>`.

## Steps

1. **Pre-flight check.** Inside the job folder:
   ```bash
   export PY=/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python
   $PY scene_check.py $SCENE
   ```
   Verify there are no unintended single-frame camera jumps, stuck HUD labels (`COMES BACK` / `STAYS TO THE END`), or uninspected 1-frame flashes.

2. **Test stills at full resolution.**
   ```bash
   . ./job.sh
   $PY $SCENE still 1080 1920 $SPP st_full <2 or 3 key seconds>
   ```
   Inspect the output PNGs in `st_full/` using the `read` tool and note the seconds per frame.
   - Tip for local rendering speed: `SPP=32` with OpenImageDenoise (enabled by default in `explainer_kit.py`) looks nearly identical to `SPP=64` at half the render time. For fast draft full-video renders, use `SPP=16`.

3. **Full render + post-processing.**
   Run `local_render.sh` (use `background: true` in the shell tool for full-length videos so it never times out):
   ```bash
   bash local_render.sh
   ```
   What `local_render.sh` runs:
   - `bash render.sh`: spawns `$PROCS` (default 3) interleaved background processes rendering frames `f_00001.png .. f_NNNNN.png` into `./frames/`. Resumable: existing frames are skipped.
   - `bash finish.sh`: waits for all frames, then runs in parallel:
     - `$PY captions.py video frames vo_final.wav $NAME.mp4` (burns word-by-word captions, converts RGB to YUV with explicit BT.709 matrix, muxes audio)
     - `$PY captions.py clean frames ${NAME}_clean_master.mp4` (clean master without captions or sound)
     - `$PY scan.py frames qa/scan $FRAMES $PROCS` (scans every frame for black-pixel shading glitches or 1-frame pops)
   - Runs `ffprobe`, `ebur128` loudness measurement, `qa_final.py` (contact sheets `qa/final_1..3.jpg`, caption crops `qa/final_crops.jpg`, and `COLOUR OK` verification), and `trip_png.py` on any top scan suspects.

4. **Inspect QA outputs.**
   - Read `logs/finish.log`: confirm frame count is complete, `h264 1080x1920 30 fps yuv420p bt709`, loudness is around `-14 LUFS`, and `COLOUR OK` is printed.
   - Inspect `qa/final_1.jpg`, `qa/final_2.jpg`, `qa/final_3.jpg`, and `qa/final_crops.jpg` (and `qa/trip_1.jpg` if suspects were flagged) with the `read` tool.

5. **Partial re-render (if a scene defect is found).**
   Fix `$SCENE`, run `$PY scene_check.py $SCENE`, then re-render only the affected frame ranges plus control frames outside the ranges:
   ```bash
   bash rerender.sh "first-last ..." "control_frame1 control_frame2"
   bash finish.sh > logs/finish.log 2>&1
   ```

6. **Final independent sync check.**
   ```bash
   bash final_check.sh
   ```
   Transcribes the muxed `$NAME.mp4` with `faster-whisper` and verifies via `sync_check.py` that spoken words align with the burned-in captions (median offset ~0.00 s, p95 < 0.10 s).
