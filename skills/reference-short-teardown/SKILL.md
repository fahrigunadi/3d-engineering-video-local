---
name: reference-short-teardown
description: Breaks a reference short (TikTok, Reels, Shorts) down into measured style numbers (pace, captions, camera, beat structure, audio) and a list of what may be borrowed from its format.
---

# Reference video teardown (Local Edition)

There are two goals: numbers you can use to make your own video in a similar style, and a clear line between the format (which may be followed) and someone else's work (which is not copied).

## Files & Tools

- Tool: `/home/fahri/opencode-lab/3d-engineering-video/kit/ref_teardown.py`
- Python environment: `/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python` (includes `numpy`, `pillow`, `scipy`, `pytesseract`, `faster-whisper`)
- System binaries: `ffmpeg`, `ffprobe`, `tesseract`, `yt-dlp` (all installed locally on Arch Linux)

## Steps

```bash
PY=/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python
T=/home/fahri/opencode-lab/3d-engineering-video/kit/ref_teardown.py
mkdir -p /tmp/opencode/ref && cd /tmp/opencode/ref
# Copy or download reference video to src.mp4
$PY -I $T probe    src.mp4                                    # size, fps, duration, audio
$PY -I $T sheets   src.mp4 out/sheets 1 6 6                   # contact sheets, 1 frame per second
$PY -I $T captions src.mp4 out/cap <top_px> <height_px> 15    # OCR of the caption band -> out/cap/ocr_words.json
$PY -I $T pace     out/cap/ocr_words.json transcript.txt      # words per second, length of the caption cards
$PY -I $T motion   src.mp4                                    # hard cuts or continuous camera motion
$PY -I $T audio    src.mp4                                    # loudness, pauses, whether there is music
```

1. Look at the contact sheets (`out/sheets/sheet_01.jpg` etc.) with the `read` tool to find the caption band (`top_px`, `height_px`), then inspect key frames to read the visual language: set, camera angle, colour, characters, how tags appear.
2. Before `pace`, clean the OCR output into `transcript.txt` (sentences separated by `|`). If the reference video has no burned-in captions, transcribe `src.mp4` directly locally using `faster-whisper`.
3. If `motion` finds no cuts, the camera moves continuously.
4. If `audio` finds no pauses and the noise floor stays high, there is music or effects under the narration.

## Output document

Write `videoNN-reference-analysis.md` in the job or docs folder with:
1. **Measured numbers**: size, fps, duration, word count, words per second, number and length of caption cards, number of cuts, loudness, whether there is music.
2. **Beat structure**: each beat with its timing, its word count and its function (hook, problem, solution, surprising fact, close).
3. **Visual language**: set, camera, colour, characters, tags, caption style.
4. **Taken / not taken**: only the format grammar is taken (length, pace, caption style, camera pattern, beat functions). Not taken: sentences, distinctive analogies, characters, footage, audio, set layout.
5. **Production implications**: `CAPTION_STYLE` (`cards` or `phrases`), hard cuts or one camera move, target duration, and script length budget (English: duration x 2.7 words; Indonesian: duration x 6.3 syllables).
6. **Limits of the analysis**.
