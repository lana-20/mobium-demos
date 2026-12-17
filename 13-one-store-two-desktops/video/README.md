# Demo 13 as a video tutorial

A walkthrough of this demo, under four minutes, with the Mac and Windows
side by side: the same commands on both; a click behind a dialog, refused;
the agent's task; its whole order on each system, in real time; the receipt,
checked by plain code; the same bug caught twice; and the limits, with how
to run it yourself.
Narrated by Kokoro's `af_heart` voice (Apache-2.0, run locally) from
[`voiceover.md`](voiceover.md), with captions on screen and the narration
in an SRT file. Music plays under the voice, ducked while it speaks.

Every frame comes from something that ran:

- **The screens** are `evidence/*/steps.mp4`, from `steps.sh`, and
  `evidence/*/agent.mp4` and `bug.mp4`, from `agent.sh`. The two systems ran
  one after the other and are shown together. The steps are slowed where
  the label says so. The agent plays in real time.
- **The terminals** are the commands and answers in `evidence/*/steps.txt`,
  without their `next:` lines, and the two verdicts, which are the same for
  both systems.
- **The receipts and the poster** are the last frames of the agent's takes.

There is no chapter on real phones: this demo drives two desktops.

## Rebuild it

Needs Google Chrome, ffmpeg, Node 22 or later, and Python 3. No virtual
machine: everything comes from the evidence.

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
| `timeline.py` | Collects the demo's outputs into one data file, and the stills |
| `voiceover.md` | The narration, line by line, each placed at its second of its section |
| `voice.py` | Speaks each line with Kokoro, and stretches a section whose narration does not fit |
| `music.py` | Lays a given track under the video, looped if it is shorter, or generates a music bed |
| `tts.py` | Speaks any text in a chosen voice, for trying voices |
| `fonts/` | Outfit and JetBrains Mono, both under the SIL Open Font License |
