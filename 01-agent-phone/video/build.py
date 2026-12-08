"""Puts the tutorial together from the rendered scenes and the recordings.

    python3 -I build.py [scene ...]

For each scene in build/scenes.json: the background color, each recording
trimmed, sped up, cropped into its hole and held on its first and last
frames, and the scene's rendered frames over them. Then the scenes in order,
into out/: the video, its captions as SRT, its chapters, and the thumbnail.
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, "build")
OUT = os.path.join(HERE, "out")
NAME = "mobium-demo1-give-your-ai-agent-a-phone"
FPS = 30


def ff(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *args], check=True)


def scene(s):
    dur = s["dur"]
    inputs = ["-i", os.path.join(B, "scenes", f"{s['id']}.mkv")]
    graph = [f"color=c=0x141826:s=1920x1080:r={FPS}:d={dur}[b0]"]
    for k, f in enumerate(s["footage"]):
        hole = s["holes"][f["hole"]]
        inputs += ["-i", os.path.join(HERE, os.path.expanduser(f["src"]))]
        graph.append(
            f"[{k + 1}:v]trim=start={f['from']}:end={f['to']},setpts=(PTS-STARTPTS)/{f['speed']},fps={FPS},"
            f"scale={hole['w']}:{hole['h']}:force_original_aspect_ratio=increase:flags=lanczos,"
            f"crop={hole['w']}:{hole['h']},"
            f"tpad=start_mode=clone:start_duration={f['start']}:stop_mode=clone:stop_duration={dur}[f{k}]")
        graph.append(f"[b{k}][f{k}]overlay={hole['x']}:{hole['y']}:eof_action=repeat[b{k + 1}]")
    n = len(s["footage"])
    graph.append(f"[b{n}][0:v]overlay=0:0,format=yuv420p[v]")
    out = os.path.join(B, "scenes", f"{s['id']}.mp4")
    ff(*inputs, "-filter_complex", ";".join(graph), "-map", "[v]", "-t", str(dur), "-r", str(FPS),
       "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p", out)
    return out


def stamp(t):
    ms = round(t * 1000)
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}"


def main():
    scenes = [s for s in json.load(open(os.path.join(B, "scenes.json"))) if s["id"] != "thumb"]
    only = sys.argv[1:]
    for s in scenes:
        if not only or s["id"] in only:
            scene(s)
            print(f"composed {s['id']}")
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(B, "concat.txt"), "w") as f:
        for s in scenes:
            f.write(f"file 'scenes/{s['id']}.mp4'\n")
    ff("-f", "concat", "-safe", "0", "-i", os.path.join(B, "concat.txt"), "-c", "copy", "-movflags", "+faststart",
       os.path.join(OUT, f"{NAME}.mp4"))

    srt, chapters, at, n = [], [], 0.0, 0
    for s in scenes:
        for a, b, text in s["captions"]:
            n += 1
            srt.append(f"{n}\n{stamp(at + a)} --> {stamp(at + b)}\n{text}\n")
        if s["chapter"]:
            chapters.append((at, s["chapter"]))
        at += s["dur"]
    open(os.path.join(OUT, f"{NAME}.srt"), "w").write("\n".join(srt))
    # YouTube reads chapters from the description: the first at 0:00.
    lines = ["0:00 Intro"] + [f"{int(t // 60)}:{int(t % 60):02} {c}" for t, c in chapters]
    open(os.path.join(OUT, "chapters.txt"), "w").write("\n".join(lines) + "\n")
    ff("-i", os.path.join(B, "thumb.png"), "-vf", "scale=1280:720:flags=lanczos", os.path.join(OUT, f"{NAME}-thumbnail.png"))
    print(f"{NAME}.mp4: {at:.1f} s, {n} captions, {len(chapters)} chapters")


main()
