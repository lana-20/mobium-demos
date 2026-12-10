# Demo 6 as a video tutorial

A walkthrough of this demo, about four minutes. Its chapters follow the
demo's page:

1. A page inside the app, and how each platform reads it from outside.
2. Into the page, with `contexts` and `context`.
3. The same fill, eval and console on both platforms.
4. An agent that fills the form over MCP, fenced to the app.
5. Mobium's Python client checking its work.
6. The traps.
7. What Mobium refuses.
8. The real phones.

"Into the page" spans chapters 2 and 3, "Two layers" spans 4 and 5, and
"The traps" with its refusals spans 6 and 7.

It is narrated by Kokoro's `af_heart` voice (Apache-2.0, run locally) from
[`voiceover.md`](voiceover.md). Captions are on screen, and the narration is
also an SRT file. Music plays under the voice, ducked while it speaks.

Every frame comes from something that ran:

- **The commands and their output** are the README's: `contexts`, `context`,
  `map`, `fill`, `tap`, `eval` and the refusals. The native maps and the
  console lines are each device's saved transcript in `evidence/`.
- **The agents' phones and calls** are `evidence/agent-android/` and
  `evidence/agent-ios/`: both recordings at twice the speed, and the
  Android transcript's calls. The iOS recording starts where the app is
  back, after WebDriverAgent's start. The request and the agent's words are
  the README's, and are checked against the transcript.
- **The Python** is `check_form.py` and the polling loop from `hybrid.py`.
  The verdicts are each device's saved `check-before.txt` and `check.txt`.
- **The real phones** are `evidence/agent-android-phone/` and
  `evidence/agent-iphone/`: each agent's recording, its status bar blurred,
  at four times the speed, and each phone's saved transcript and checks.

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
   gh release upload demo6-video --clobber out/mobium-demo6-hybrid-apps.mp4
   ```

5. For the player in the demo's README, make a copy under 10 MB and drag it
   into any comment box on github.com; its `user-attachments` link, on a
   line of its own, becomes the player:

   ```sh
   ffmpeg -i out/mobium-demo6-hybrid-apps.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 205k -pass 1 -an -f mp4 /dev/null
   ffmpeg -i out/mobium-demo6-hybrid-apps.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 205k -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo6-hybrid-apps-720p.mp4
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
