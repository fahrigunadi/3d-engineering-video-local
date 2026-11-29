#!/usr/bin/env python3
"""tts_gen.py - local voice-over generator replacing Higgsfield generate_audio.
Reads script.txt ("S01|text") or any text file, strips line IDs and " / " phrase marks,
applies natural Indonesian phonetic pronunciations for technical English words (so captions keep
their clean spelling in script.txt while TTS pronounces them naturally), and writes vo_raw.mp3.
"""
import asyncio, os, re, sys, urllib.request, json

VOICES = {
    "id": ["id-ID-ArdiNeural", "id-ID-GadisNeural"],
    "en": ["en-US-AndrewMultilingualNeural", "en-US-BrianMultilingualNeural", "en-GB-RyanNeural", "en-US-ChristopherNeural"],
}

# Built-in Indonesian phonetic overrides for technical English terms (word-for-word count preserved)
ID_PHONETICS = [
    (r"\bdatabase\b", "databes"),
    (r"\bindexing\b", "indeksing"),
    (r"\bindex\b", "indeks"),
    (r"\bfull\b", "ful"),
    (r"\btable\b", "tebel"),
    (r"\bscan\b", "sken"),
    (r"\bB-Tree\b", "bitri"),
    (r"\bb-tree\b", "bitri"),
    (r"\broot\b", "rut"),
    (r"\bleaf\b", "lif"),
    (r"\bnode\b", "nod"),
    (r"\bpointer\b", "pointer"),
    (r"\bcache\b", "kes"),
    (r"\bquery\b", "kueri"),
    (r"\bserver\b", "serfer"),
    (r"\bengine\b", "enjin"),
]

def apply_phonetics(text, lang):
    if lang != "id":
        return text
    rules = list(ID_PHONETICS)
    if os.path.exists("phonetics.txt"):
        for line in open("phonetics.txt", encoding="utf8"):
            line = line.split("#")[0].strip()
            if "=" in line:
                k, v = line.split("=", 1)
                rules.append((rf"\b{re.escape(k.strip())}\b", v.strip()))
    for pat, rep in rules:
        text = re.sub(pat, rep, text, flags=re.IGNORECASE)
    return text

def load_text(path, lang="id"):
    lines = []
    for l in open(path, encoding="utf8"):
        l = l.strip()
        if not l: continue
        if "|" in l and re.match(r"^S\d+\|", l): l = l.split("|", 1)[1]
        l = re.sub(r"\s+/\s+", " ", l)
        l = re.sub(r"\[[^\]]*\]\s*", "", l)
        lines.append(l.strip())
    return apply_phonetics(" ".join(lines), lang)

async def gen_edge(text, out, voice, rate):
    import edge_tts
    c = edge_tts.Communicate(text, voice, rate=rate)
    await c.save(out)

def gen_elevenlabs(text, out, voice_id):
    key = os.environ["ELEVENLABS_API_KEY"]
    model = os.environ.get("ELEVENLABS_MODEL", "eleven_multilingual_v2")
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}",
        data=json.dumps({"text": text, "model_id": model}).encode("utf8"),
        headers={"xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"},
    )
    with urllib.request.urlopen(req) as r:
        open(out, "wb").write(r.read())

def main():
    if len(sys.argv) > 1 and sys.argv[1] == "audition":
        ref = sys.argv[2] if len(sys.argv) > 2 else "script.txt"
        lang = sys.argv[3] if len(sys.argv) > 3 else os.environ.get("LANG_CODE", "id")
        text = load_text(ref, lang)
        cands = [(v, r) for v in VOICES.get(lang, VOICES["id"]) for r in ("+8%", "+15%")][:4]
        for i, (v, r) in enumerate(cands, 1):
            out = f"a{i}_{v.split('-')[-1].replace('Neural','')}_{r.replace('+','p').replace('%','')}.mp3"
            asyncio.run(gen_edge(text, out, v, r))
            print(f"wrote {out} ({v}, rate={r})")
        return

    src = sys.argv[1] if len(sys.argv) > 1 else "script.txt"
    out = sys.argv[2] if len(sys.argv) > 2 else "vo_raw.mp3"
    lang = sys.argv[3] if len(sys.argv) > 3 else os.environ.get("LANG_CODE", "id")
    default_voice = VOICES.get(lang, VOICES["id"])[0]
    voice = sys.argv[4] if len(sys.argv) > 4 else os.environ.get("TTS_VOICE", default_voice)
    rate = sys.argv[5] if len(sys.argv) > 5 else os.environ.get("TTS_RATE", "+10%" if lang == "id" else "+5%")
    text = load_text(src, lang)
    assert text, f"empty text from {src}"
    print(f"spoken text ({lang}): {text[:140]}...")

    if os.environ.get("TTS_PROVIDER") == "elevenlabs" and os.environ.get("ELEVENLABS_API_KEY"):
        gen_elevenlabs(text, out, voice)
        print(f"elevenlabs -> {out} ({len(text)} chars, voice={voice})")
    else:
        asyncio.run(gen_edge(text, out, voice, rate))
        print(f"edge-tts -> {out} ({len(text)} chars, voice={voice}, rate={rate})")

if __name__ == "__main__":
    main()
