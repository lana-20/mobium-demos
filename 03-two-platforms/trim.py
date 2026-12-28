"""Cut a phone's raw take to the store: the longest run of frames bright
enough to be the store's white screens, never the phone's own home screen.

    python3 -I trim.py <raw.mp4> <clip.mp4>

Prints the span kept. Every frame of the clip MUST still be looked at before
it is published: brightness finds the edges, a person confirms them.
"""
import re
import subprocess
import sys

BRIGHT = 150  # the store's screens average 197-243; home screens 77-127
# A fade between the home screen and the store crosses the bar in about 0.2 s,
# with the home screen still showing through: the clip keeps clear of both
# ends by this much.
MARGIN = 0.5

raw, clip = sys.argv[1], sys.argv[2]
log = subprocess.run(["ffmpeg", "-v", "info", "-i", raw, "-vf", "signalstats,metadata=print:key=lavfi.signalstats.YAVG",
                      "-f", "null", "-"], capture_output=True, text=True).stderr
t = [float(x) for x in re.findall(r"pts_time:([0-9.]+)", log)]
y = [float(x) for x in re.findall(r"YAVG=([0-9.]+)", log)]
end = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", raw],
                           capture_output=True, text=True).stdout)
best, start = (0, 0, 0), None
for i, (ti, yi) in enumerate(zip(t, y)):
    if yi >= BRIGHT and start is None:
        start = ti
    if start is not None and (yi < BRIGHT or i == len(t) - 1):
        stop = end if yi >= BRIGHT else ti
        if stop - start > best[0]:
            best = (stop - start, start, stop)
        start = None
if best[0] < 2:
    sys.exit(f"{raw}: no stretch of the store found")
_, a, b = best
a, b = a + MARGIN, b - MARGIN
subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{a:.3f}", "-to", f"{b:.3f}", "-i", raw,
                "-fps_mode", "passthrough", "-enc_time_base:v", "demux", "-c:v", "libx264", "-bf", "0", "-crf", "24", "-preset", "slow", "-pix_fmt", "yuv420p", "-movflags", "+faststart", clip],
               check=True)
print(f"{clip}: {a:.2f}-{b:.2f} s of {end:.2f}")
