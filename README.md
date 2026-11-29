# 3D Engineering Video (Local Edition — No Higgsfield)

> **Upstream Credit & Attribution**  
> This repository is a local-execution fork and adaptation of [**`davidalfasunarna/3d-engineering-video-claude-skills`**](https://github.com/davidalfasunarna/3d-engineering-video-claude-skills) created by **David Alfa Sunarna** (© 2026, licensed under [GPL-3.0-or-later](LICENSE)). All original Blender scene kit architecture (`explainer_kit.py`, `scene_extras.py`), word-synced caption engine (`captions.py`), audio tightening/alignment algorithms (`vo_prep.py`, `asr.py`, `align.py`), and QA tools (`scene_check.py`, `scan.py`, `qa_final.py`, `ref_teardown.py`) are credited to the upstream project.

---

## Tentang Versi Lokal Ini (What Changed in This Fork)

Pada repo asli, workflow dijalankan di dalam *cloud workspace* Claude.ai dan membutuhkan akun berbayar **Higgsfield MCP** untuk men-generate voice-over (ElevenLabs), memproses audio di sandbox, dan menyewa GPU cloud (L40S) untuk merender Blender.

Di repo ini, seluruh pipeline telah diadaptasi oleh **Fahri Gunadi** agar berjalan **100% lokal (0 kredit Higgsfield)** menggunakan **OpenCode / Claude Code** di Linux (Arch Linux, Intel Core Ultra 7 155H + Intel Arc GPU):

1. **Generator Voice-Over Lokal + Kamus Fonetik Indonesia (`kit/audio/tts_gen.py`)**:
   - Menggantikan `generate_audio` Higgsfield dengan **`edge-tts`** (100% gratis, default Bahasa Indonesia `id-ID-ArdiNeural` / `id-ID-GadisNeural` & Bahasa Inggris `en-US-AndrewMultilingualNeural`) serta tetap mendukung **ElevenLabs API** langsung jika `ELEVENLABS_API_KEY` diset.
   - Dilengkapi **Indonesian Phonetic Pronunciation Dictionary (`ID_PHONETICS` & `phonetics.txt`)**: istilah teknis Inggris otomatis dilafalkan secara natural dalam logat Indonesia oleh TTS (`database` $\rightarrow$ *databes*, `B-Tree` $\rightarrow$ *bitri*, `root node` $\rightarrow$ *rut nod*, `leaf node` $\rightarrow$ *lif nod*, `full table scan` $\rightarrow$ *ful tebel sken*), sementara teks di layar (`script.txt` & `captions.py`) tetap menampilkan ejaan teknis aslinya.
2. **Satu Perintah Pipeline Audio Lokal (`kit/box/local_vo.sh`)**:
   - Menjalankan `tts_gen.py` $\rightarrow$ `vo_prep.py` (pemadatan jeda & normalisasi `-14 LUFS`) $\rightarrow$ `asr.py` + `align.py` (`faster-whisper` lokal untuk menghasilkan `words.json`) $\rightarrow$ `vo_final.sh` (`vo_final.wav`).
3. **Akselerasi GPU Lokal dengan EEVEE & Multi-Process Cycles (`kit/explainer_kit.py` & `kit/box/local_render.sh`)**:
   - Menambahkan opsi `KIT_ENGINE=EEVEE` (`BLENDER_EEVEE`) di `explainer_kit.py` selain `CYCLES`. Pada GPU terintegrasi/modern (seperti Intel Arc), render full HD `1080x1920` berjalan ~0.85 detik/frame (~14 menit untuk video ~60 detik / 1.700 frame), lengkap dengan multi-process frame scan (`scan.py`), burn-in caption BT.709 (`captions.py`), clean master, dan verifikasi sinkronisasi akhir (`final_check.sh`).
4. **OpenCode Local Skills (`skills/`)**:
   - `skills/3d-engineering-video/SKILL.md`: Workflow utama versi lokal tanpa gate kredit Higgsfield.
   - `skills/local-blender-render/SKILL.md`: Pengganti `higgsfield-blender-render` untuk orkestrasi render dan QA lokal.
   - `skills/reference-short-teardown/SKILL.md`: Analisis video referensi menggunakan `ref_teardown.py`, `ffmpeg`, dan `tesseract` lokal.

---

## Setup & Instalasi Lokal (Arch Linux / Linux)

### 1. Buat Virtual Environment Python 3.13 (`bpy==5.3.0` membutuhkan Python 3.13)
```bash
uv venv .venv --python 3.13
uv pip install --python .venv/bin/python bpy==5.3.0 pillow numpy faster-whisper edge-tts scipy pytesseract
```
*(Catatan: Jika `PyAV >= 19` ter-install bersama `faster-whisper`, hapus argumen `metadata_errors="ignore"` pada `.venv/lib/python3.13/site-packages/faster_whisper/audio.py` baris 46).*

### 2. Download Font Caption & 3D Text ke `kit/`
```bash
cd kit
curl -fsSL -o Baloo2.ttf "https://raw.githubusercontent.com/google/fonts/main/ofl/baloo2/Baloo2%5Bwght%5D.ttf"
curl -fsSL -L -o /tmp/inter.zip "https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip"
unzip -q -o /tmp/inter.zip "extras/otf/Inter-Bold.otf" "extras/otf/Inter-SemiBold.otf" -d /tmp/inter_extract
cp /tmp/inter_extract/extras/otf/Inter-*.otf ./
```

### 3. Jalankan Self-Test Lokal
```bash
PY=$PWD/.venv/bin/python bash kit/selftest.sh /tmp/kit_selftest
```
Pastikan diakhiri dengan `SELFTEST PASSED`.

### 4. Pasang Skills ke OpenCode / Agent
```bash
mkdir -p ~/.agents/skills
cp -r skills/3d-engineering-video skills/local-blender-render skills/reference-short-teardown ~/.agents/skills/
```

---

## Cara Membuat Video Baru Secara Lokal

```bash
export KIT=$PWD/kit
export PY=$PWD/.venv/bin/python
JOB=$PWD/jobs/video01_topik_baru

# 1. Inisialisasi folder job
mkdir -p "$JOB" && cp "$KIT/job.env.example" "$JOB/job.env"
# Edit $JOB/job.env (NAME, SCENE, LANG_CODE=id|en, CAPTION_STYLE=cards|phrases, KIT_ENGINE=EEVEE|CYCLES, SPP=16|32)
bash "$KIT/newjob.sh" "$JOB"
cd "$JOB"

# 2. Tulis script.txt (S01|teks...) dan keywords.txt, lalu jalankan pipeline Voice-Over & Word Timing
bash local_vo.sh 62.0

# 3. Tulis scene Blender ($SCENE), cek struktur animasi & preview still
$PY scene_check.py $SCENE
$PY $SCENE still 270 480 8 st/r1 3.5 15.0 30.0 45.0

# 4. Render full video + burn-in captions + clean master + QA checks
bash local_render.sh
bash final_check.sh
```
*(Folder `jobs/` dan `.venv/` sudah dimasukkan ke `.gitignore` agar file hasil render dan environment tidak mengotori repository).*

---

## Dokumentasi Asli (Upstream README)

Di bawah ini adalah dokumentasi dari repository asli [`davidalfasunarna/3d-engineering-video-claude-skills`](https://github.com/davidalfasunarna/3d-engineering-video-claude-skills):

Three skills for Claude and a code kit that produce short vertical videos (9:16, 60 to 75 seconds) explaining how a machine or an engineered system works. The 3D cutaway is built from Blender code, the narration is an AI voice, captions appear word by word, and every motion is timed to the words of the narration.

Three videos have been made this way in the original repository: "How a Septic System Works" (English), "Cara kerja kolam renang" (how a swimming pool works, Indonesian), and "Mesin CR-V tembus seribu tenaga kuda" (how a CR-V engine reaches 1,000 hp, Indonesian, made from an English reference video).

![How a CR-V engine reaches 1,000 hp](examples/video03-crv-engine-id/preview/contact_sheet_1.jpg)
![How a swimming pool works](examples/video02-swimming-pool-id/preview/contact_sheet_1.jpg)
![How a Septic System Works](examples/video01-septic-system-en/preview/contact_sheet_1.jpg)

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
