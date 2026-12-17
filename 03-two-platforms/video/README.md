# Demo 3 as a video tutorial

A walkthrough of this demo, about four minutes: one store written twice,
one test file, both platforms running at once, one locator vocabulary, the
same steps from Go, an agent with the `mobium` CLI checked from Go, an
ambiguous locator refused, and the real phones. Narrated
by Kokoro's `af_heart` voice (Apache-2.0, run locally) from
[`voiceover.md`](voiceover.md), with captions on screen and the narration
in an SRT file. Music plays under the voice, ducked while it speaks.

Every frame comes from something that ran:

- **The emulator and the simulator** are the recordings in [`../evidence`](../evidence),
  from the run whose report is `evidence/report.txt`, played in real time
  from where each store first shows.
- **The terminals and code** are the demo's own files and the README's
  commands and their real output: `cart.test.json`, `mobium.config.json`,
  `go/cart_test.go`, `go/agent_test.go`, and the Go tests' saved output in
  `evidence/go-test.txt`, `evidence/go-test-wrong-total.txt` and
  `evidence/agent/`.
- **The agent's phones and commands** are `evidence/agent/`: both
  recordings, at five times speed, and the transcript's commands.
- **The real phones** are `evidence/phones/` and `evidence/agent-phones/`:
  the test file's run at twice its speed, then the agent's at five times,
  each from where the store first shows, with the report, the Go test's
  output and the agent's check.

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
   gh release upload demo3-video --clobber out/mobium-demo3-one-test-two-platforms.mp4
   ```

5. For the player in the demo's README, make a copy under 10 MB and drag it
   into any comment box on github.com; its `user-attachments` link, on a
   line of its own, becomes the player:

   ```sh
   ffmpeg -i out/mobium-demo3-one-test-two-platforms.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 1 -an -f mp4 /dev/null
   ffmpeg -i out/mobium-demo3-one-test-two-platforms.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo3-one-test-two-platforms-720p.mp4
   ```

`node render.mjs --still <scene> <seconds>` draws one frame, for checking a
layout without a full render.

## Files

| File | What it does |
| --- | --- |
| `stage.html` | Every scene, drawn as a function of time. A rounded hole in the background marks where a recording goes |
| `render.mjs` | Draws each scene frame by frame in headless Chrome, with a transparent background |
| `build.py` | Puts each recording into its hole, the frames over it, and the scenes in order |
| `timeline.py` | Collects the demo's files and outputs into one data file |
| `voiceover.md` | The narration, line by line, each placed at its second of its section |
| `voice.py` | Speaks each line with Kokoro, and stretches a section whose narration does not fit |
| `music.py` | Generates the music bed, or loops a given track to the video's length |
| `tts.py` | Speaks any text in a chosen voice, for trying voices |
| `fonts/` | Outfit and JetBrains Mono, both under the SIL Open Font License |

## The vertical cut

[`social/`](social/) makes a 37-second vertical video for phones and feeds:
1080x1920, music only, every headline on screen. It uses the real phones'
runs alone: the test file at twice its speed, then the agent at five times,
then the Go check of the agent's claim, passing and with $70.00.

https://github.com/user-attachments/assets/ff37a5a5-94b7-452a-9612-a4392535b38d

```sh
CHROME=<chrome-headless-shell> python3 -I social/build.py --track <music.m4a>
```

`social/cards.html` draws each layer: the headlines, the phone frames, the
badges, the terminals and the end card. `social/build.py` screenshots them
and lays the recordings under them with ffmpeg, into
`social/out/mobium-demo3-vertical.mp4`. Use a headless shell for `CHROME`,
not the Chrome you browse with.
