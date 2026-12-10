# Demo 7 as a video tutorial

A walkthrough of this demo, about four minutes: a call, a text, a
notification, the background, a turn of the phone and dark mode, caused on
purpose; the checkout that lost the address and why; `run.sh` with the bugs
off and with `config-reset` on; the same check from Python; what Mobium
refuses; and the same bug on real phones. Narrated by Kokoro's `af_heart`
voice (Apache-2.0, run locally) from [`voiceover.md`](voiceover.md), with
captions on screen and the narration in an SRT file. Music plays under the
voice, ducked while it speaks.

Every frame comes from something that ran:

- **The emulator recordings** are `evidence/rotate-bug-on.mp4` and
  `evidence/rotate-bug-off.mp4`, from `record.sh` on the Android 17
  emulator, in real time.
- **The terminals and the tables** are the README's commands, their real
  output and its tables.
- **The Python code and its output** are `survive.py` and
  `evidence/survive.txt`.
- **The real phones** are `evidence/android-phone.md` and
  `evidence/iphone.md` for the tables, and the recordings in
  `evidence/android-phone/` and `evidence/iphone/`, in real time.

## Rebuild it

Needs Google Chrome, ffmpeg, Node 22 or later, and Python 3. No device:
everything comes from the evidence.

1. Put the Mobium logo animation at `build/logo-morph.mp4`. It is not in
   this repository.
2. Install Kokoro once, in its own environment:

   ```sh
   uv venv -p 3.12 build/tts && VIRTUAL_ENV=build/tts uv pip install kokoro soundfile
   ```

3. Build:

   ```sh
   python3 -I timeline.py      # the demo's files → build/data.js
   VIRTUAL_ENV=$PWD/build/tts build/tts/bin/python voice.py af_heart   # voiceover.md → build/voice/
   node render.mjs             # stage.html → build/scenes/*.mkv, build/thumb.png
   build/tts/bin/python music.py [--track <file> [--body <s>]]  # → build/music.wav
   python3 -I build.py         # → out/: the video, captions, chapters, thumbnail
   ```

4. Put the video on the release:

   ```sh
   gh release upload demo7-video --clobber out/mobium-demo7-interruptions.mp4
   ```

5. For the player in the demo's README, make a copy under 10 MB and drag it
   into any comment box on github.com; its `user-attachments` link, on a
   line of its own, becomes the player:

   ```sh
   ffmpeg -i out/mobium-demo7-interruptions.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 1 -an -f mp4 /dev/null
   ffmpeg -i out/mobium-demo7-interruptions.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo7-interruptions-720p.mp4
   ```

`node render.mjs --still <scene> <seconds>` draws one frame, for checking a
layout without a full render.

## Files

| File | What it does |
| --- | --- |
| `stage.html` | Every scene, drawn as a function of time. A rounded hole in the background marks where a recording goes |
| `render.mjs` | Draws each scene frame by frame in headless Chrome, with a transparent background |
| `build.py` | Puts each recording into its hole, the frames over it, and the scenes in order |
| `timeline.py` | Collects the demo's files and outputs into one data file, and the poster's stills |
| `voiceover.md` | The narration, line by line, each placed at its second of its section |
| `voice.py` | Speaks each line with Kokoro, and stretches a section whose narration does not fit |
| `music.py` | Generates the music bed, or loops a given track to the video's length |
| `tts.py` | Speaks any text in a chosen voice, for trying voices |
| `fonts/` | Outfit and JetBrains Mono, both under the SIL Open Font License |
