"""Blur a phone's status bar in a recording that turns, in place.

    python3 -I mask-rotation.py <android-phone | iphone> <recording.mp4>

The status bar's icons say which apps the phone's owner uses. Upright, the
bar is the frame's top edge. Turned, the recorder letterboxes the landscape
picture in the middle of the frame, and the bar is that picture's top edge.
A turn shows as one frame that differs from the one before by far more than
any change in the app does. The system's turn animation runs on both sides
of it, so every frame from the last still one before it until the picture
is still again is blurred whole, and two more before. Still means a change
under SETTLED, twice in a row: a recorder writes duplicate frames, which
change by nothing in mid-turn. A still frame is upright or landscape. The
last frame, still, is held a second.
"""
import os
import re
import subprocess
import sys

PART = {"android-phone": 0.045, "iphone": 0.055}
# A turn changes the frame's luma by 150 or more on average; the app's own
# changes stay under 20, and a settled picture changes by under SETTLED.
TURN, BEFORE, SETTLED = 50, 2, 0.5


def frames(path, crop):
    """(time, change from the frame before, brightness of the crop) per frame."""
    log = subprocess.run(["ffmpeg", "-v", "info", "-i", path, "-vf",
                          f"{crop}signalstats,metadata=print", "-fps_mode", "passthrough", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    t = [float(x) for x in re.findall(r"pts_time:([0-9.]+)", log)]
    d = [float(x) for x in re.findall(r"lavfi\.signalstats\.YDIF=([0-9.]+)", log)]
    y = [float(x) for x in re.findall(r"lavfi\.signalstats\.YAVG=([0-9.]+)", log)]
    return list(zip(t, d, y))


def main():
    kind, path = sys.argv[1], sys.argv[2]
    w, h = (int(x) for x in subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height",
         "-of", "csv=p=0", path], capture_output=True, text=True).stdout.strip().split(","))
    end = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                "-of", "csv=p=0", path], capture_output=True, text=True).stdout)
    bar = int(h * PART[kind]) // 2 * 2
    # The landscape picture: the frame's width across, letterboxed, and its
    # bar as tall, against its short side, as the upright one is against the
    # long side.
    lh = w * w // h
    ltop = (h - lh) // 2
    lbar = int(bar * w / h) // 2 * 2 + 12
    # The change comes from the whole frame; upright or not, from the top band.
    whole = frames(path, "")
    top = frames(path, f"crop={w}:{bar}:0:0,")
    # Frames by number, not time: a recording that writes a frame only when
    # the screen changes has frames with the same timestamp.
    turns = [i for i, (_, d, _) in enumerate(whole) if d >= TURN]
    if not turns:
        sys.exit(f"{path}: no turn found")
    d = [x for _, x, _ in whole]
    still = lambda k: d[k] < SETTLED and (k + 1 == len(d) or d[k + 1] < SETTLED)
    moving = set()
    for j in turns:
        a = j
        while a > 0 and d[a - 1] >= SETTLED:
            a -= 1
        k = j + 1
        while k < len(d) and not still(k):
            k += 1
        if k >= len(d):
            sys.exit(f"{path}: the picture never settles after the turn at frame {j}")
        moving.update(range(max(0, a - BEFORE), k))
    spans = {"moving": [], "upright": [], "landscape": []}
    for i, ((t, d, _), (_, _, ty)) in enumerate(zip(whole, top)):
        c = "moving" if i in moving else "upright" if ty > 60 else "landscape"
        nxt = whole[i + 1][0] if i + 1 < len(whole) else end
        spans[c].append((i, nxt - t))
    def enable(c):
        runs, start, last = [], None, None
        for i, _ in spans[c]:
            if start is not None and i == last + 1:
                last = i
                continue
            if start is not None:
                runs.append((start, last))
            start = last = i
        if start is not None:
            runs.append((start, last))
        return "+".join(f"between(n,{a},{b})" for a, b in runs) or "0"
    pix = "scale=4:1:flags=area,scale={w}:{h}:flags=neighbor"
    # A duplicate timestamp would drop the frame at encoding, the settled last
    # frame among them: each one gets its own. The last is held a second.
    unique = "settb=1/90000,setpts='if(gt(N,0)*lte(PTS,PREV_OUTPTS),PREV_OUTPTS+1,PTS)'"
    graph = (f"[0:v]{unique},split=4[base][u][l][m];"
             f"[u]crop={w}:{bar}:0:0,{pix.format(w=w, h=bar)}[ub];"
             f"[l]crop={w}:{lbar}:0:{ltop},{pix.format(w=w, h=lbar)}[lb];"
             f"[m]scale=12:24:flags=area,scale={w}:{h}:flags=bicubic[mb];"
             # The top band is blurred on every frame: turned, it is black.
             f"[base][ub]overlay=0:0[x1];"
             f"[x1][lb]overlay=0:{ltop}:enable='{enable('landscape')}'[x2];"
             f"[x2][mb]overlay=0:0:enable='{enable('moving')}',tpad=stop_mode=clone:stop_duration=1")
    tmp = os.path.join(os.path.dirname(path) or ".", ".masked." + os.path.basename(path))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-filter_complex", graph,
                    # Each frame keeps its own time: a constant rate would drop some.
                    "-fps_mode", "passthrough", "-enc_time_base:v", "1:90000", "-an",
                    "-c:v", "libx264", "-bf", "0", "-crf", "24", "-preset", "slow", "-pix_fmt", "yuv420p",
                    "-movflags", "+faststart", tmp], check=True)
    os.replace(tmp, path)
    print(f"{path}: " + ", ".join(f"{c} {len(s)} frames, {sum(x for _, x in s):.2f} s" for c, s in spans.items()))


main()
