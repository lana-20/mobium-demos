# Demo 11 as a video tutorial

A walkthrough of this demo, about four minutes: a tap that reached the
wrong row without an error; what a locator is and the usual advice; the
same list on a web page, where Selenium takes the first match, WebDriver
BiDi returns them all, and Playwright and Vibium refuse; the phones, where
the raw tree is flat, and Appium and Mobilewright take the first match;
how Mobium refuses a locator that matches ten and names the row with
`within`; a covered target refused, and the iOS hit test; two traps; and
the same check from Python on an emulator, a simulator, a Pixel and an
iPhone.
Narrated by Kokoro's `af_heart` voice (Apache-2.0, run locally) from
[`voiceover.md`](voiceover.md), with captions on screen and the narration
in an SRT file. Music plays under the voice, ducked while it speaks.

Every frame comes from something that ran:

- **The recordings** are `evidence/android/table.mp4` and
  `evidence/simulator/table.mp4`, from `record.sh` on the Android 15
  emulator and the iOS 26.5 simulator. The seconds at which the app's line
  changes were read off their frames (`timeline.py`, `outcome_times`).
- **The terminals and the tables** are the README's commands, their real
  output and its tables, and `evidence/vibium.txt`. The other tools'
  answers are the README's tables, from `evidence/others/`.
- **The covered target** is `evidence/android/covered.mp4` from
  `covered.sh`; the second its line changes was read off its frames.
- **The cold open's phone** is the first frame of
  `evidence/android/table.mp4`, and its answer Appium's, from
  `evidence/others/appium-android.txt`.
- **The tree** is `evidence/android-tree.xml`, Items 7 to 9, with each
  node's class and the attributes that name it.
- **The Python output** is `evidence/android.txt` and `evidence/ios.txt`.
- **The real phones** are `evidence/android-phone/table.mp4` and
  `evidence/iphone/table.mp4` from `record.sh`, at double speed, with the
  page's phone table and `evidence/android-phone.txt` and
  `evidence/iphone.txt`.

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
   gh release upload demo11-video --clobber out/mobium-demo11-locators.mp4
   ```

5. For the player in the demo's README, make a copy under 10 MB and drag it
   into any comment box on github.com; its `user-attachments` link, on a
   line of its own, becomes the player:

   ```sh
   ffmpeg -i out/mobium-demo11-locators.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 1 -an -f mp4 /dev/null
   ffmpeg -i out/mobium-demo11-locators.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo11-locators-720p.mp4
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
