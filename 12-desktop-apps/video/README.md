# Demo 12 as a video tutorial

A walkthrough of this demo, a little over four minutes: an order that is
wrong by 57 cents; one Python test for a Mac app and a Windows app; the menu
bar, a shortcut and the real pointer; a click behind a dialog, refused; an
agent buying on both; the same agent missing a tax bug, and plain code
catching it; and the limits, with how to run it yourself.
Narrated by Kokoro's `af_heart` voice (Apache-2.0, run locally) from
[`voiceover.md`](voiceover.md), with captions on screen and the narration
in an SRT file. Music plays under the voice, ducked while it speaks.

Every frame of an app comes from something that ran:

- **The apps** are the recordings in `evidence/`, from `shop.py` and
  `agent.py` on each system. The seconds at which they change were read off
  the frames (`timeline.py`, `TIMES`). Their labels give the speed. Some are
  cropped, to show one part larger.
- **The code, the refusal, the task and the checks** are read from the demo's
  own files by `timeline.py`, which also runs `receipt.py` for the wrong
  claim.
- **The poster** is the last frame of each agent's run with the bug on.

There is no chapter on real phones: this demo drives a Mac and a Windows PC.
Each section of the page has its chapter; the page's first one takes two.

## Rebuild it

Needs Google Chrome, ffmpeg, Node 22 or later, and Python 3. Everything else
comes from the evidence.

1. Put the Mobium logo animation at `build/logo-morph.mp4` and the wordmark
   at `build/mobium-wordmark-white.png`. They are not in this repository.
2. Install Kokoro once, in its own environment:

   ```sh
   uv venv -p 3.12 build/tts && VIRTUAL_ENV=build/tts uv pip install kokoro soundfile
   ```

3. Build:

   ```sh
   python3 -I timeline.py      # the demo's files → build/data.js
   VIRTUAL_ENV=$PWD/build/tts build/tts/bin/python voice.py af_heart   # voiceover.md → build/voice/
   node render.mjs             # stage.html → build/scenes/*.mkv, build/thumb.png
   build/tts/bin/python music.py --track <file>   # → build/music.wav
   python3 -I build.py         # → out/: the video, captions, chapters, thumbnail
   ```

4. Make the 720p copy for the player on the page, under GitHub's 10 MB:

   ```sh
   ffmpeg -i out/mobium-demo12-desktop.mp4 -vf scale=1280:720:flags=lanczos \
     -c:v libx264 -preset slow -b:v 205k -pix_fmt yuv420p -pass 1 -an -f null /dev/null
   ffmpeg -i out/mobium-demo12-desktop.mp4 -vf scale=1280:720:flags=lanczos \
     -c:v libx264 -preset slow -b:v 205k -pix_fmt yuv420p -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo12-desktop-720p.mp4
   ```

`node render.mjs --still <scene> <seconds>` draws one frame, for checking a
layout without a full render. `node render.mjs <scene>` draws one scene, and
several of these can run at once.

## Files

| File | What it does |
| --- | --- |
| `stage.html` | Every scene, drawn as a function of time. A hole in the background marks where a recording goes |
| `render.mjs` | Draws each scene frame by frame in headless Chrome, with a transparent background |
| `build.py` | Puts each recording into its hole, the frames over it, and the scenes in order, with the narration and the music |
| `timeline.py` | Collects the demo's outputs into one data file, and the poster's still |
| `voiceover.md` | The narration, line by line, each placed at its second of its section |
| `voice.py` | Speaks each line with Kokoro, and stretches a section whose narration does not fit |
| `music.py` | Lays a given track under the video, looped if it is shorter, or generates a music bed |
| `tts.py` | Speaks any text in a chosen voice, for trying voices |
| `fonts/` | Outfit and JetBrains Mono, both under the SIL Open Font License |
