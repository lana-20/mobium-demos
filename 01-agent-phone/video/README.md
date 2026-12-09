# Demo 1 as a video tutorial

A walkthrough of this demo, about four and a quarter minutes: set up, one sentence, the
agent shopping on an Android emulator, the check that grades it, the app
fence, and the same sentence on four devices. Narrated by Kokoro's
`af_heart` voice (Apache-2.0, run locally) from
[`voiceover.md`](voiceover.md), with captions on screen and the narration
in an SRT file. Music plays under the voice, ducked while it speaks:
`music.py` either generates an ambient pad or fits a given track to the
video's length.

Every frame comes from something that ran:

- **The agent's run** is a take recorded with `run.sh` on Mobium `@main`
  (v0.1.1-0.20261208044808-399f49f2df59) and `claude-opus-5-5`: 29 calls,
  88 s, `PASS`. The call feed is the agent's own stream, timed as it
  arrived. The checkout stages were read off the recording's frames.
- **The terminal scenes** are the README's commands and their real output.
  The setup ran from an empty folder, with Mobium 0.2.0rc1 installed by
  `pip install --pre mobium` and no other `mobium` on PATH.
- **The four devices** are the runs in [`../evidence`](../evidence), the
  phones with their status bars masked.

## Rebuild it

Needs Google Chrome, ffmpeg, Node 22 or later, Python 3, and an Android
emulator with Morpho Market.

1. Record a take. `STREAM` keeps the agent's stream and its times:

   ```sh
   EVIDENCE=$PWD/video/capture/take STREAM=$PWD/video/capture/take ./run.sh emulator-5554
   ```

   Then keep each setup command's output in `capture/setup-*.txt`, the
   verdicts in `capture/verdict-*.txt` and the refusals in
   `capture/refusals.txt`. A new take needs new stage times in
   `timeline.py`, read off its frames.
2. Put the Mobium logo animation at `build/logo-morph.mp4`. It is not in
   this repository.
3. Install Kokoro once, in its own environment:

   ```sh
   uv venv -p 3.12 build/tts && VIRTUAL_ENV=build/tts uv pip install kokoro soundfile
   ```

4. Build:

   ```sh
   VIRTUAL_ENV=$PWD/build/tts build/tts/bin/python voice.py af_heart   # voiceover.md → build/voice/
   python3 -I timeline.py      # capture/ → build/data.json
   node render.mjs             # stage.html → build/scenes/*.mkv, build/thumb.png
   build/tts/bin/python music.py [--track <file> [--body <s>]]  # → build/music.wav
   python3 -I build.py         # → out/: the video, captions, chapters, thumbnail
   ```

5. Replace the video on the release:

   ```sh
   gh release upload demo1-video --clobber out/mobium-demo1-give-your-ai-agent-a-phone.mp4
   ```

6. For the player in the demo's README, make a copy under 10 MB, GitHub's
   upload limit on a free plan, and drag it into any comment box on
   github.com; its `user-attachments` link, on a line of its own, becomes
   the player:

   ```sh
   ffmpeg -i out/mobium-demo1-give-your-ai-agent-a-phone.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 210k -pass 1 -an -f mp4 /dev/null
   ffmpeg -i out/mobium-demo1-give-your-ai-agent-a-phone.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 210k -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo1-give-your-ai-agent-a-phone-720p.mp4
   ```

`node render.mjs --still <scene> <seconds>` draws one frame, for checking a
layout without a full render.

## Files

| File | What it does |
| --- | --- |
| `stage.html` | Every scene, drawn as a function of time. A rounded hole in the background marks where a recording goes |
| `render.mjs` | Draws each scene frame by frame in headless Chrome, with a transparent background |
| `build.py` | Puts each recording into its hole, the frames over it, and the scenes in order |
| `timeline.py` | Collects the take, the outputs and the device runs into one data file |
| `voiceover.md` | The narration, line by line, each placed at its second of its section |
| `voice.py` | Speaks each line with Kokoro, and stretches a section whose narration does not fit |
| `music.py` | Generates the music bed, or loops a given track to the video's length |
| `tts.py` | Speaks any text in a chosen voice, for trying voices |
| `fonts/` | Outfit and JetBrains Mono, both under the SIL Open Font License |

`capture/` holds the raw take, which names every device on the machine, so
it is never committed.
