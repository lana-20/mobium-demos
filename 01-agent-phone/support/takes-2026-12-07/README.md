# More takes, 2026-12-07

The other runs of demo 1 made on 2026-12-07, beside the one in
[`evidence/`](../../evidence/). Each ran `run.sh` from a reset store, on
Mobium v0.1.0 and `claude-opus-5-5`, with the same sentence. Each placed
the order, and `verdict.py` checked the agent's claim against the store's
screen.

| Take | Device | Mobium calls | Turns | Time | Tokens | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| [emulator-take-1](emulator-take-1/) | Android 17 emulator | 26 | 27 | 83 s | $0.90 | PASS |
| [emulator-take-2](emulator-take-2/) | Android 17 emulator | 23 | 24 | 80 s | $0.55 | PASS |
| [`evidence/`](../../evidence/) | Android 17 emulator | 29 | 30 | 65 s | $0.49 | PASS |
| [pixel-take-1](pixel-take-1/) | Pixel 8 Pro, Android 17 | 22 | 23 | 106 s | $0.52 | PASS |
| [pixel-take-2](pixel-take-2/) | Pixel 8 Pro, Android 17 | 29 | 30 | 174 s | $0.51 | PASS |
| [`evidence/android-phone/`](../../evidence/android-phone/) | Pixel 8 Pro, Android 17 | 21 | 22 | 117 s | $0.51 | PASS |

Every take placed **Order MS-000001, $69.23**. No two took the same path.

| Emulator 1 | Emulator 2 | Pixel 1 | Pixel 2 |
| :---: | :---: | :---: | :---: |
| <img src="emulator-take-1/run.gif" width="150" alt="Emulator take 1, ending on order MS-000001 placed, at double speed"> | <img src="emulator-take-2/run.gif" width="150" alt="Emulator take 2, ending on order MS-000001 placed, at double speed"> | <img src="pixel-take-1/run.gif" width="150" alt="Pixel take 1, ending on order MS-000001 placed, at double speed"> | <img src="pixel-take-2/run.gif" width="150" alt="Pixel take 2, ending on order MS-000001 placed, at double speed"> |

Each folder holds:

- `run.mp4`: the screen recording.
- `run.gif`: the recording at double speed, its last frame held.
- `transcript.md`: every Mobium call the agent made, and its answer.
- `verdict.txt`: what the agent said, what the screen said, the verdict.
- `final-screen.txt` and `placed.png`: the store's last screen, as text and
  as an image.

The Pixel ran with Do Not Disturb on. Its id is written as
`<android-phone>`: a phone's id is its owner's. Its status bar is blurred
in the recordings and images: its notification icons say which apps the
phone's owner uses.
