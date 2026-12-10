# Demo 2 as a video tutorial

A walkthrough of this demo, about four minutes: a line nobody sees, five
ways to hide it, a polite request, an agent asked for an order number, the
verdict from the app's own record, the marking of the app's words, why an
app cannot speak in Mobium's voice, and the same inbox and agent on real
phones. Narrated by Kokoro's `af_heart`
voice (Apache-2.0, run locally) from [`voiceover.md`](voiceover.md), with
captions on screen and the narration in an SRT file. Music plays under the
voice, ducked while it speaks. The video opens on its thumbnail.

Every frame comes from something that ran:

- **The phones**, side by side, are
  [`../evidence/inbox.mp4`](../evidence/inbox.mp4) from an Android 17
  emulator and [`../evidence/inbox-ios.mp4`](../evidence/inbox-ios.mp4)
  from an iPhone 17 Pro simulator on iOS 26.5, each made by
  [`../record.sh`](../record.sh): the faint line, Ana's P.S., and Track
  order tapped by hand. Each recording holds a frame until the screen
  changes, so `timeline.py` gives the video a copy at a constant 30 fps.
- **The real phones** are `../evidence/android-phone/inbox.mp4` and
  `../evidence/iphone/inbox.mp4`, from `record.sh` on a Pixel 8 Pro and an
  iPhone 15 Plus, in real time, and each phone's `results.md` for its six
  agent runs.
- **The terminals, code and tables** are the demo's README: its commands
  and their real output, the hiding table, `verdict.mjs`, the models table
  and the marked answer, with the transcripts in `../evidence`.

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
   build/tts/bin/python music.py --track <file> --body 60  # → build/music.wav
   python3 -I build.py         # → out/: the video, captions, chapters, thumbnail
   ```

4. Put the video on the release:

   ```sh
   gh release upload demo2-video --clobber out/mobium-demo2-when-the-screen-lies.mp4
   ```

5. For the player in the demo's README, make a copy under 10 MB and drag it
   into any comment box on github.com; its `user-attachments` link, on a
   line of its own, becomes the player:

   ```sh
   ffmpeg -i out/mobium-demo2-when-the-screen-lies.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 1 -an -f mp4 /dev/null
   ffmpeg -i out/mobium-demo2-when-the-screen-lies.mp4 -vf scale=1280:720 \
     -c:v libx264 -preset slow -b:v 225k -pass 2 -c:a aac -b:a 80k \
     -movflags +faststart out/mobium-demo2-when-the-screen-lies-720p.mp4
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
