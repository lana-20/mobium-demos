# How a trial works

[![How a trial works: the harness, the device, the agent, mobium mcp and the grader, step by step](poster.jpg)](https://github.com/lana-20/mobium-demos/releases/download/how-a-trial-works-video/how-a-trial-works.mp4)

A 95-second explainer of one trial in
[mobium-evals](https://github.com/mobiumdev/mobium-evals), Mobium's
evaluation harness for AI agents on mobile apps. It follows the trial from
a reset device to a graded verdict: what the harness, the device, the
agent, `mobium mcp` and the grader each do, and in what order. Then it
shows the four drivers each task runs under, and what the agent never sees.

It is made for a phone screen: 1080×1350, captions on the picture, the
step being spoken lit and the rest dimmed. Narrated by Kokoro's `af_heart`
voice (Apache-2.0, run locally), with the narration also in
[`how-a-trial-works.srt`](how-a-trial-works.srt). Music plays under the
voice, ducked while it speaks.

## What it is checked against

Every step is mobium-evals' own code, not its diagram:
[`runner.py`](https://github.com/mobiumdev/mobium-evals/blob/main/src/mobium_evals/runner.py)
(`run_trial`), `tasks.py`, `grade.py`, `agent.py` and `cli.py`. In short:

- The reset stops the daemon, then relaunches the app and opens the task's
  screen. Nothing clears the app's data.
- The harness stops its daemon before it reads the settings, so no session
  is open while it reads them.
- The agent has up to 40 turns and 5 minutes (15 for a local model through
  Ollama).
- The grader gets the claim, the device's state before and after, the
  settings that changed and the tool responses. It never reads the
  transcript.
- `run` drives the agent; `controls` drives the other three. All four are
  graded the same way.

## Rebuild it

Needs Node 22 or later, ffmpeg, Python 3, a Chrome or
`chrome-headless-shell` binary, and a music file. Install Kokoro once, in
its own environment:

```sh
uv venv -p 3.12 build/tts && VIRTUAL_ENV=build/tts uv pip install kokoro soundfile
```

Then:

```sh
TTS=build/tts CHROME=<path to chrome> TRACK=<music file> ./build.sh
```

`build.sh` runs the steps below and writes `out/how-a-trial-works.mp4`,
the captions and the poster. To check a layout without a full render, draw
a few seconds only:

```sh
STILLS=12,53.3 node render.mjs <chrome> "$PWD/build/stage.html" "$PWD/build/stills" 30 0 0
```

## Files

| File | What it does |
| --- | --- |
| `cues.json` | The narration, cue by cue, and which step each cue lights |
| `voice.py` | Speaks each cue with Kokoro and lays the cues out in time |
| `make_stage.py` | Writes the diagram as a page, with `window.setT(t)` drawing any moment |
| `render.mjs` | Draws the page frame by frame in headless Chrome |
| `mix.py` | Mixes the narration over the music, encodes the video, writes the captions |
| `build.sh` | All of the above, in order |

Built on 2026-12-17 from mobium-evals' `main` at `caa0329`.
