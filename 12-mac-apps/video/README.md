# Demo 12 as a video tutorial

A walkthrough of this demo, about four and a half minutes, from one click to
an agent doing a whole task: your own Mac, and a moved mouse noticed; the
window read through Accessibility; real clicks, keys and menus; a double
click, a drag and a hover; the clicks that would go nowhere, refused; an app
with AI inside; an agent over MCP, and the JavaScript check that decides; and
the limits, with how to run it yourself.
Narrated by Kokoro's `af_heart` voice (Apache-2.0, run locally) from
[`voiceover.md`](voiceover.md), with captions on screen and the narration
in an SRT file. Music plays under the voice, ducked while it speaks.

Every frame comes from something that ran:

- **The app** is `evidence/run.mp4`, from `run.sh`, `evidence/agent/run.mp4`,
  from `agent.sh`, and `evidence/moved.mp4`, where a small program moves the
  pointer: a corner of the Mac's screen, over a plain backdrop. The seconds
  at which it changes were read off the frames (`timeline.py`, `TIMES`). The
  takes are slowed or sped up where their label says so. The agent's plays in real
  time, since it lasts 18 seconds.
- **The terminals** are the README's commands and their real output. In
  chapters 2 to 6, `--device macos` is in the terminal's title, to fit.
- **The poster** is a frame of the script's take.

There is no chapter on real phones: this demo drives a Mac. The page's two
sections on the agent and its check share chapter 7.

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

`node render.mjs --still <scene> <seconds>` draws one frame, for checking a
layout without a full render.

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
