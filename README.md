# 3D Engineering Video (Local Edition — No Higgsfield)

> **Upstream Credit & Attribution**  
> This repository is a local-execution fork and adaptation of [**`davidalfasunarna/3d-engineering-video-claude-skills`**](https://github.com/davidalfasunarna/3d-engineering-video-claude-skills) created by **David Alfa Sunarna** (© 2026, licensed under [GPL-3.0-or-later](LICENSE)). All original Blender scene kit architecture (`explainer_kit.py`, `scene_extras.py`), word-synced caption engine (`captions.py`), audio tightening and alignment algorithms (`vo_prep.py`, `asr.py`, `align.py`), and QA tools (`scene_check.py`, `scan.py`, `qa_final.py`, `ref_teardown.py`) are credited to the upstream project.

---

## About This Local Edition (What Changed in This Fork)

In the upstream repository, the workflow runs inside Claude.ai's cloud workspace and requires a paid **Higgsfield MCP** account to generate voice-overs (ElevenLabs), process audio in a remote sandbox, and rent a cloud GPU (L40S) to render Blender animations.

In this fork, the entire pipeline has been adapted by **Fahri Gunadi** to run **100% locally (zero Higgsfield credits)** using **OpenCode / Claude Code** on Linux (tested on Arch Linux with Intel Core Ultra 7 155H + Intel Arc GPU):

1. **Local Voice-Over Generator + Indonesian Phonetic Dictionary (`kit/audio/tts_gen.py`)**:
   - Replaces Higgsfield's `generate_audio` with **`edge-tts`** (100% free, defaulting to `id-ID-ArdiNeural` / `id-ID-GadisNeural` for Indonesian and `en-US-AndrewMultilingualNeural` for English) while also supporting the **ElevenLabs API** directly when `TTS_PROVIDER=elevenlabs` and `ELEVENLABS_API_KEY` are set.
   - Includes an **Indonesian Phonetic Pronunciation Dictionary (`ID_PHONETICS` & per-job `phonetics.txt`)**: English technical terms are automatically pronounced naturally with an Indonesian accent by the TTS engine (`database` $\rightarrow$ *databes*, `B-Tree` $\rightarrow$ *bitri*, `root node` $\rightarrow$ *rut nod*, `leaf node` $\rightarrow$ *lif nod*, `full table scan` $\rightarrow$ *ful tebel sken*), while the on-screen captions (`script.txt` & `captions.py`) keep their clean technical spelling.
2. **One-Command Local Audio & Alignment Pipeline (`kit/box/local_vo.sh`)**:
   - Runs `tts_gen.py` $\rightarrow$ `vo_prep.py` (pause tightening and `-14 LUFS` loudness normalization) $\rightarrow$ `asr.py` + `align.py` (local `faster-whisper` word-timestamp alignment producing `words.json`) $\rightarrow$ `vo_final.sh` (`vo_final.wav`).
3. **Local GPU Acceleration with EEVEE & Multi-Process Cycles (`kit/explainer_kit.py` & `kit/box/local_render.sh`)**:
   - Adds `KIT_ENGINE=EEVEE` (`BLENDER_EEVEE`) support alongside `CYCLES` in `explainer_kit.py`. On modern integrated or discrete GPUs (such as Intel Arc), full HD `1080x1920` frames render at ~0.85 s/frame (~14 minutes for a ~60-second / 1,700-frame video), followed automatically by multi-process frame scanning (`scan.py`), BT.709 word-by-word caption burn-in (`captions.py`), clean master encoding, and final audio-caption sync verification (`final_check.sh`).
4. **OpenCode Local Skills (`skills/`)**:
   - `skills/3d-engineering-video/SKILL.md`: Main end-to-end local workflow without Higgsfield credit gates.
   - `skills/local-blender-render/SKILL.md`: Local replacement for `higgsfield-blender-render` handling multi-process rendering and QA verification.
   - `skills/reference-short-teardown/SKILL.md`: Local reference video analysis using `ref_teardown.py`, `ffmpeg`, and `tesseract`.

---

## Local Setup & Installation (Arch Linux / Linux)

### 1. Create a Python 3.13 Virtual Environment (`bpy==5.3.0` requires Python 3.13)
```bash
uv venv .venv --python 3.13
uv pip install --python .venv/bin/python bpy==5.3.0 pillow numpy faster-whisper edge-tts scipy pytesseract
```
*(Note: If `PyAV >= 19` is installed alongside `faster-whisper`, remove the `metadata_errors="ignore"` keyword argument in `.venv/lib/python3.13/site-packages/faster_whisper/audio.py` on line 46).*

### 2. Download Caption & 3D Scene Fonts into `kit/`
```bash
cd kit
curl -fsSL -o Baloo2.ttf "https://raw.githubusercontent.com/google/fonts/main/ofl/baloo2/Baloo2%5Bwght%5D.ttf"
curl -fsSL -L -o /tmp/inter.zip "https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip"
unzip -q -o /tmp/inter.zip "extras/otf/Inter-Bold.otf" "extras/otf/Inter-SemiBold.otf" -d /tmp/inter_extract
cp /tmp/inter_extract/extras/otf/Inter-*.otf ./
```

### 3. Run the Local Self-Test
```bash
PY=$PWD/.venv/bin/python bash kit/selftest.sh /tmp/kit_selftest
```
Verify that it finishes with `SELFTEST PASSED`.

### 4. Install Skills into OpenCode / Agent Directory
```bash
mkdir -p ~/.agents/skills
cp -r skills/3d-engineering-video skills/local-blender-render skills/reference-short-teardown ~/.agents/skills/
```

---

## How to Produce a New Video Locally

```bash
export KIT=$PWD/kit
export PY=$PWD/.venv/bin/python
JOB=$PWD/jobs/video01_new_topic

# 1. Initialize the job folder
mkdir -p "$JOB" && cp "$KIT/job.env.example" "$JOB/job.env"
# Edit $JOB/job.env (NAME, SCENE, LANG_CODE=id|en, CAPTION_STYLE=cards|phrases, KIT_ENGINE=EEVEE|CYCLES, SPP=16|32)
bash "$KIT/newjob.sh" "$JOB"
cd "$JOB"

# 2. Write script.txt (S01|text...) and keywords.txt, then run the Voice-Over & Word Alignment pipeline
bash local_vo.sh 62.0

# 3. Write the Blender scene ($SCENE), run the render-free scene checker, and generate preview stills
$PY scene_check.py $SCENE
$PY $SCENE still 270 480 8 st/r1 3.5 15.0 30.0 45.0

# 4. Run the full render, caption burn-in, clean master encoding, and final sync QA check
bash local_render.sh
bash final_check.sh
```
*(The `jobs/` and `.venv/` directories are git-ignored so rendered outputs and virtual environments stay outside the repository).*

---

## Upstream Overview

Three skills and a code kit that produce short vertical videos (9:16, 60 to 75 seconds) explaining how a machine or an engineered system works. The 3D cutaway is built from Blender code, the narration is an AI voice, captions appear word by word, and every motion is timed to the words of the narration.

Three videos were made in the upstream repository: "How a Septic System Works" (English), "Cara kerja kolam renang" (how a swimming pool works, Indonesian), and "Mesin CR-V tembus seribu tenaga kuda" (how a CR-V engine reaches 1,000 hp, Indonesian, made from an English reference video).

![How a CR-V engine reaches 1,000 hp](examples/video03-crv-engine-id/preview/contact_sheet_1.jpg)
![How a swimming pool works](examples/video02-swimming-pool-id/preview/contact_sheet_1.jpg)
![How a Septic System Works](examples/video01-septic-system-en/preview/contact_sheet_1.jpg)

### What you can make

| You give the agent | The agent makes |
|---|---|
| A script in English | a video in English; your script is used as written |
| A script in Indonesian | a video in Indonesian |
| A reference video (English or Indonesian) | a new video in the other language, with a script rewritten from facts that were checked independently |
| Only a topic | researches it, writes the script, then makes the video |

### What is in this repo

| Folder | Contents |
|---|---|
| [`skills/`](skills/) | `SKILL.md` files: `3d-engineering-video` (main local workflow), `local-blender-render` (local multi-process render & QA), `reference-short-teardown` (analysing a reference video), plus original `higgsfield-blender-render` |
| [`dist/`](dist/) | one ZIP per skill from upstream |
| [`kit/`](kit/) | the code: Blender scene builder, captions, audio tools (`tts_gen.py`, `vo_prep.py`, `asr.py`, `align.py`), render and QA scripts (`local_vo.sh`, `local_render.sh`). Start with [`kit/README.md`](kit/README.md) and [`kit/GUIDE.md`](kit/GUIDE.md) |
| [`examples/`](examples/) | three real jobs from upstream: scene script, narration script, word timings, fact check |
| [`docs/`](docs/) | production records of the three upstream videos, two sample reference teardowns, and the runbook |

## License and credits

Licensed under [GPL-3.0-or-later](LICENSE).
- **Original Project & Kit**: © 2026 [David Alfa Sunarna](https://github.com/davidalfasunarna/3d-engineering-video-claude-skills), written together with Claude (Anthropic).
- **Local Edition Adaptation (No-Higgsfield Pipeline, Local TTS + Indonesian Phonetics, EEVEE GPU Acceleration, OpenCode Skills)**: © 2026 [Fahri Gunadi](https://github.com/fahrigunadi).

GPL was chosen because the scene scripts call Blender's Python API, and Blender asks that such scripts be shared under a GPL-compatible license ([Blender license](https://www.blender.org/about/license/)). The license covers the code and documents in this repo, not the videos you make with them.

Blender (`bpy`), ffmpeg, faster-whisper, edge-tts, and the Inter and Baloo 2 fonts are installed or downloaded when needed and are not included in this repo. This project is not affiliated with Anthropic, Higgsfield, ElevenLabs, Microsoft, or the Blender Foundation.
