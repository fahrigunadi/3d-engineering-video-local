---
name: 3d-engineering-video
description: Makes a short vertical 3D video that explains how a machine or engineered system works (Blender code, AI narration, word-by-word captions) from a script, a topic, or a reference video. Runs 100% locally without Higgsfield.
---

# 3D engineering video (Local Edition — No Higgsfield)

The result is an MP4 at 1080x1920 and 30 fps (saved locally in the job folder) with narration and captions, a clean master without captions or sound, the scene script, the narration script with its fact check, and a production record. Every picture is built from Blender code and every motion follows the timing of a word in the narration. That fixes the order of work: script, voice, word timings, scene, render.

This skill describes the workflow. The tools and Python 3.13 environment are pre-installed in `/home/fahri/opencode-lab/3d-engineering-video/`:
- Kit folder: `/home/fahri/opencode-lab/3d-engineering-video/kit`
- Python 3.13 with `bpy==5.3.0`, `faster-whisper`, `edge-tts`, `pillow`, `numpy`, `scipy`, `pytesseract`: `/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python`
- Companion skills: `reference-short-teardown` (analysing a reference video) and `local-blender-render` (rendering locally until the file is done).

Reply to the user in the language they write in. English and Indonesian narration are supported out of the box.

## 0. Set up the job folder

1. Set environment variables:
   ```bash
   export KIT=/home/fahri/opencode-lab/3d-engineering-video/kit
   export PY=/home/fahri/opencode-lab/3d-engineering-video/.venv/bin/python
   ```
2. Verify tools: `$PY -c "import bpy, PIL, numpy, faster_whisper, edge_tts; print(bpy.app.version_string)"`.
3. Read `$KIT/GUIDE.md` one section at a time, when you reach the step it covers. Three example jobs are in `/home/fahri/opencode-lab/3d-engineering-video/examples/`; video #3 is the example for the reference-video route and for mechanical motion.
4. Create the job folder inside `/home/fahri/opencode-lab/3d-engineering-video/jobs/videoNN`:
   ```bash
   JOB=/home/fahri/opencode-lab/3d-engineering-video/jobs/videoNN
   mkdir -p "$JOB" && cp "$KIT/job.env.example" "$JOB/job.env"
   ```
   Edit `$JOB/job.env` to fill in `NAME`, `SCENE`, `LANG_CODE` (`id` or `en`), `CAPTION_STYLE` (`cards` or `phrases`), `SPP` (default `32` or `64`), and `PROCS` (default `3`), then populate the kit scripts into the job folder:
   ```bash
   bash "$KIT/newjob.sh" "$JOB"
   ```

## 1. Four ways in

| What the user gives | Language of the video | Start at |
|---|---|---|
| A script in English | English | 1A |
| A script in Indonesian | Indonesian | 1A |
| A reference video (English or Indonesian) | the other language, unless they ask otherwise | 1B, then 1A |
| Only a topic | ask which language | 1B steps 2 and 3, then 1A |

### 1A. From a script

1. Use the user's script as written. You may tidy the following without asking, as long as you show the changes: numbers written out as words ("fifty tons", "one in five", "seribu tenaga kuda"), abbreviations written the way they are read, and punctuation for pauses. The reason is technical: a group of digits is read as several words, so captions and word timings cannot be matched to it.
2. Split it into `$JOB/script.txt`, one line per sentence-picture: `S01|text`. One line is one change on screen. Break long sentences at a comma.
3. Work out the duration before generating the voice: English is about words / 2.7 seconds, Indonesian about syllables / 6.3 seconds, plus about 2 seconds. The format works best at 60 to 75 seconds.
4. Check the facts with web search: numbers and cause-and-effect claims. Report anything doubtful with its source and propose a replacement sentence. Never change what the script says silently.
5. Draft the visuals: a table of line, what is seen and what moves, and the tag or number on screen. Use one set (location) for the whole video, with the cut face toward the camera. A number may appear on screen only if it is in the fact-check table. If you have no checked number, use a label without one.

### 1B. From a reference video

1. Run the `reference-short-teardown` skill. It gives the style numbers (pace, caption style, hard cuts or one camera move), the function of each beat, and a list of what is taken and what is not.
2. Research the topic from primary or institutional sources, then build a table of claim, source, and the simplification you chose.
3. Write a new script in the target language. Follow only the reference's format grammar: topic, length, pace, and the function of each beat (hook, problem-solution chain, surprising fact, a closing line that returns to the hook). Write your own sentences, analogies, order of detail, set and characters, and localise examples and units for the target audience.
4. Length budget: the reference's duration x 2.7 words (English) or x 6.3 syllables (Indonesian).
5. Continue at 1A step 2. `CAPTION_STYLE` and the camera style follow the teardown.

## 2. Review gate before full render

Send one message with: the final script line by line, a short visual plan, the voice (`id-ID-ArdiNeural`, `id-ID-GadisNeural`, `en-US-AndrewMultilingualNeural`, or ElevenLabs if API key is configured), the estimated duration, and the render settings (`SPP`, resolution). If the user already said "langsung buat" / "just make it", go ahead and state the assumptions you made.

## 3. Voice and word timings (Local, 100% free)

Run inside the job folder (`cd "$JOB"`):

```bash
bash local_vo.sh <target_seconds>
```

What `local_vo.sh` does automatically:
1. Calls `$PY tts_gen.py script.txt vo_raw.mp3 $LANG_CODE` (uses `edge-tts` by default, or ElevenLabs if `TTS_PROVIDER=elevenlabs` and `ELEVENLABS_API_KEY` are set; skips if `vo_raw.mp3` already exists).
   - If the user wants a voice audition first: `$PY tts_gen.py audition ref.txt $LANG_CODE && $PY audition.py ref.txt $LANG_CODE`.
2. Runs `$PY vo_prep.py <target_seconds> vo_raw.mp3` -> produces `vo_proc.wav` (tightens pauses, adjusts tempo up to 1.10x, normalizes loudness to -14 LUFS).
3. Runs `$PY asr.py vo_proc.wav asr_proc.json $LANG_CODE && $PY align.py $LANG_CODE` -> produces `words.json`.
   - Check the output: the word count equals the script, the line "words that span a pause" is empty, and the `diff` list contains only minor spelling differences.
   - Once you have started writing the scene, do not re-run transcription unless the script changes.
4. Runs `bash vo_final.sh` -> produces `vo_final.wav` (stereo 48 kHz with `OFFSET` lead-in and padded to `DUR`).

## 4. Scene and previews (Local CPU)

1. Start from `scene_template.py`, which `newjob.sh` copied as `$SCENE`. Follow `GUIDE.md` section 1 for function vocabulary and Blender 5.3 keyframe rules.
2. Write `keywords.txt` (for the `cards` style): one or two key words per sentence, as `S01 word [nth]`.
3. Preview in layers (`GUIDE.md` section 2):
   ```bash
   $PY $SCENE still 270 480 4 st/r1 <second of each cue>
   $PY captions.py test st/r1/t_00360.png 3.6 st/r1/c_00360.png
   $PY $SCENE still 540 960 12 st/hi <key seconds>
   ```
   Inspect the rendered images directly with the `read` tool! Add motion strips (5 to 7 consecutive frames) around every part swap and every object that enters or leaves.
4. Run `$PY scene_check.py $SCENE` every time the scene script changes. Without rendering, it prints camera jumps, screen-fixed HUD objects that come back or never leave, and 1-2 frame flashes with their peak second. Render a full-size still at each peak second.

## 5. Render to a finished file

Run the `local-blender-render` skill (`bash local_render.sh` inside `$JOB`, followed by `bash final_check.sh`).

## 6. Report and archive

Report to the user:
- Absolute file paths to the final video (`$JOB/$NAME.mp4`) and the clean master (`$JOB/${NAME}_clean_master.mp4`), duration, and voice used.
- Render time and settings (`SPP`, `PROCS`).
- What was checked: `scene_check.py`, frame scan (`scan.py`), colour (`COLOUR OK`), format, loudness (-14 LUFS), and word-caption sync (`final_check.sh`).
- Words that Whisper heard differently with their timestamps so the user knows where to listen.
