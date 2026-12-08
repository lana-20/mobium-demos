# Demo 1 as a video tutorial

A 3½-minute walkthrough of this demo: set up, one sentence, the agent
shopping on an Android emulator, the check that grades it, the app fence,
and the same sentence on four devices. Silent, with captions on screen and
in an SRT file.

Every frame comes from something that ran:

- **The agent's run** is a take recorded with `run.sh` on Mobium `@main`
  (v0.1.1-0.20261208044808-399f49f2df59) and `claude-opus-5-5`: 29 calls,
  88 s, `PASS`. The call feed is the agent's own stream, timed as it
  arrived. The checkout stages were read off the recording's frames.
- **The terminal scenes** are the README's commands and their real output.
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
3. Build:

   ```sh
   python3 -I timeline.py      # capture/ → build/data.json
   node render.mjs             # stage.html → build/scenes/*.mkv, build/thumb.png
   python3 -I build.py         # → out/: the video, captions, chapters, thumbnail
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
| `fonts/` | Outfit and JetBrains Mono, both under the SIL Open Font License |

`capture/` holds the raw take, which names every device on the machine, so
it is never committed.
