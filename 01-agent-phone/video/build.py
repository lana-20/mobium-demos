"""Puts the tutorial together from the rendered scenes and the recordings.

    python3 -I build.py [scene ...]

For each scene in build/scenes.json: the background color, each recording
trimmed, sped up, cropped into its hole and held on its first and last
frames, and the scene's rendered frames over them. Then the scenes in order,
with the narration from voice.py mixed in, into out/: the video, the
narration as SRT captions, its chapters, and the thumbnail; and the copies
the demo's README links to, as tutorial.srt and .png. The MP4 goes on the
demo1-video release.
"""
import json
import os
import shutil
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
    picture = os.path.join(B, "picture.mp4")
    ff("-f", "concat", "-safe", "0", "-i", os.path.join(B, "concat.txt"), "-c", "copy", picture)

    # The narration: each cue at its place in its scene, stretched with it.
    voice = json.load(open(os.path.join(B, "voice.json")))["scenes"]
    srt, chapters, cues, at, n = [], [], [], 0.0, 0
    for s in scenes:
        v = voice.get(s["id"], {"stretch": 1, "lead": 0, "cues": []})
        for c in v["cues"]:
            start = at + c["at"] * v["stretch"] + v["lead"]
            cues.append((start, c["file"]))
            n += 1
            srt.append(f"{n}\n{stamp(start)} --> {stamp(start + c['len'])}\n{c['text']}\n")
        if s["chapter"]:
            chapters.append((at, s["chapter"]))
        at += s["dur"]
    inputs, graph = [], []
    for k, (start, f) in enumerate(cues):
        inputs += ["-i", os.path.join(HERE, f)]
        ms = round(start * 1000)
        graph.append(f"[{k}:a]aresample=48000,adelay={ms}|{ms}[a{k}]")
    graph.append("".join(f"[a{k}]" for k in range(len(cues))) +
                 f"amix=inputs={len(cues)}:normalize=0,apad,atrim=0:{at},loudnorm=I=-16:TP=-1.5:LRA=11[v]")
    narration = os.path.join(B, "narration.wav")
    ff(*inputs, "-filter_complex", ";".join(graph), "-map", "[v]", "-ac", "2", "-ar", "48000", narration)
    ff("-i", picture, "-i", narration, "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k",
       "-shortest", "-movflags", "+faststart", os.path.join(OUT, f"{NAME}.mp4"))
    open(os.path.join(OUT, f"{NAME}.srt"), "w").write("\n".join(srt))
    # YouTube reads chapters from the description: the first at 0:00.
    lines = ["0:00 Intro"] + [f"{int(t // 60)}:{int(t % 60):02} {c}" for t, c in chapters]
    open(os.path.join(OUT, "chapters.txt"), "w").write("\n".join(lines) + "\n")
    ff("-i", os.path.join(B, "thumb.png"), "-vf", "scale=1280:720:flags=lanczos", os.path.join(OUT, f"{NAME}-thumbnail.png"))
    # The copies the demo's README shows, kept beside the sources. The video
    # itself is a release asset: GitHub will not show a file this size.
    for src, dst in [(f"{NAME}.srt", "tutorial.srt"), (f"{NAME}-thumbnail.png", "tutorial.png")]:
        shutil.copyfile(os.path.join(OUT, src), os.path.join(HERE, dst))
    print(f"{NAME}.mp4: {at:.1f} s, {n} narration cues, {len(chapters)} chapters")


main()
