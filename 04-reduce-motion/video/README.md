# Demo 4 as a video tutorial

A walkthrough of this demo, about four minutes: a tap that waits for a
slide, one switch that turns motion off on Android and iOS, an agent that
finds which animation honors it, Mobium's Java client checking the agent's
claim, why the app has to honor the setting, what never holds still,
refused, and the same switch, agent and check on real phones. Narrated by Kokoro's `af_heart` voice (Apache-2.0, run locally)
from [`voiceover.md`](voiceover.md), with captions on screen and the
narration in an SRT file. Music plays under the voice, ducked while it
speaks.

Every frame comes from something that ran:

- **The Motion Demo recordings** are `evidence/motion-off.mp4` and
  `evidence/motion-on.mp4`, from `record.sh` on the Android 17 emulator,
  in real time.
- **The terminals and the table** are the README's commands and their real
  output, and the medians in `evidence/android.md` and `evidence/ios.md`.
- **The agent's phones and commands** are `evidence/agent-android/` and
  `evidence/agent-ios/`: both recordings at twice the speed, and the
  Android transcript's commands and answer.
- **The Java code and its verdicts** are `MotionCheck.java` and the saved
  `check.txt` and `check-swapped.txt`.
- **The real phones** are `evidence/android-phone.md` and
  `evidence/iphone.md` for the medians, and `evidence/agent-android-phone/`
  and `evidence/agent-iphone/` for the agent's recordings, at 1.6 times
  speed, and the checks and `setting.txt`.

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
   gh release upload demo4-video --clobber out/mobium-demo4-reduce-motion.mp4
   ```

5. For the player in the demo's README, make a copy under 10 MB and drag it
   into any comment box on github.com; its `user-attachments` link, on a
   line of its own, becomes the player:

   ```sh
   ffmpeg -i out/mobium-demo4-reduce-motion.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 1 -an -f mp4 /dev/null
   ffmpeg -i out/mobium-demo4-reduce-motion.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo4-reduce-motion-720p.mp4
   ```

`node render.mjs --still <scene> <seconds>` draws one frame, for checking a
layout without a full render.

## The vertical cut

[`social/`](social/) makes a 44-second vertical video for phones and feeds:
1080x1920, music only, every headline on screen. It uses the real phones'
runs alone: one tap with Reduce Motion off and on, side by side in real
time, on each phone; the medians; the control that ignores the setting; the
agent at five times its speed; and the Java check of its claim, passing and
with the claim swapped.

```sh
CHROME=<chrome-headless-shell> python3 -I social/build.py --track <music.m4a>
```

`social/cards.html` draws each layer: the headlines, the frames, the
counters, the terminals and the end card. `social/build.py` screenshots them
and lays the recordings and the layers over one another with ffmpeg, into
`social/out/mobium-demo4-vertical.mp4`. `social/clips/` holds the Motion
Demo's controls, cut at full size from the recordings of the agent's runs.
Use a headless shell for `CHROME`, not the Chrome you browse with.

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
