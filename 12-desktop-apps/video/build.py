"""Puts the tutorial together from the rendered scenes and the recordings.

    python3 -I build.py [scene ...]

For each scene in build/scenes.json: the background color, each recording
trimmed, sped up, cropped into its hole and held on its first and last
frames, and the scene's rendered frames over them. Then the scenes in order,
with the narration from voice.py and the pad from music.py mixed in, into out/: the video, the
narration as SRT captions, its chapters, and the thumbnail; and the copies
the demo's README links to, as tutorial.srt and .png. The MP4 goes on the
demo12-video release.
"""
import json
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
B = os.path.join(HERE, "build")
OUT = os.path.join(HERE, "out")
NAME = "mobium-demo12-desktop"
FPS = 30


def ff(*args):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *args], check=True)


def fit(f, hole):
    """Scale a recording to cover its hole. With zoom below 1, it covers a
    smaller box, centered, and the margin takes the recording's background
    (pad), so nothing reaching past the box is cut off by a round hole."""
    z = f.get("zoom", 1)
    w, h = round(hole["w"] * z) // 2 * 2, round(hole["h"] * z) // 2 * 2
    # A crop (width:height:x:y of the recording) shows one part of it, larger.
    out = f"crop={f['crop']}," if f.get("crop") else ""
    out += f"scale={w}:{h}:force_original_aspect_ratio=increase:flags=lanczos,crop={w}:{h},"
    if z < 1:
        out += f"pad={hole['w']}:{hole['h']}:(ow-iw)/2:(oh-ih)/2:color={f.get('pad', 'white')},"
    return out


def scene(s):
    dur = s["dur"]
    inputs = ["-i", os.path.join(B, "scenes", f"{s['id']}.mkv")]
    graph = [f"color=c=0x141826:s=1920x1080:r={FPS}:d={dur}[b0]"]
    for k, f in enumerate(s["footage"]):
        hole = s["holes"][f["hole"]]
        inputs += ["-i", os.path.join(HERE, os.path.expanduser(f["src"]))]
        graph.append(
            f"[{k + 1}:v]trim=start={f['from']}:end={f['to']},setpts=(PTS-STARTPTS)/{f['speed']},fps={FPS},"
            + fit(f, hole) +
            f"tpad=start_mode=clone:start_duration={f['start']}:stop_mode=clone:stop_duration={dur}[f{k}]")
        # A second recording in the same hole takes over when it starts.
        later = any(g["hole"] == f["hole"] for g in s["footage"][:k])
        when = f":enable='gte(t,{f['start']})'" if later else ""
        graph.append(f"[b{k}][f{k}]overlay={hole['x']}:{hole['y']}:eof_action=repeat{when}[b{k + 1}]")
    n = len(s["footage"])
    graph.append(f"[b{n}][0:v]overlay=0:0,format=yuv420p[v]")
    out = os.path.join(B, "scenes", f"{s['id']}.mp4")
    ff(*inputs, "-filter_complex", ";".join(graph), "-map", "[v]", "-t", str(dur), "-r", str(FPS),
       "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p", out)
    return out


def stamp(t):
    ms = round(t * 1000)
    return f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}"


def seconds(path):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
                                path], capture_output=True, text=True, check=True).stdout)


def silences(spans, lead=0.2, tail=0.0, ramp=1.2, bridge=3.0):
    """A volume expression that is 0 over each span, widened by lead and
    tail, fading out over ramp before it and back in over ramp after, and 1
    elsewhere. Spans closer than bridge
    merge, so the music does not surface for a moment between them."""
    merged = []
    for a, b in sorted((a - lead, b + tail) for a, b in spans):
        if merged and a - merged[-1][1] < bridge:
            merged[-1][1] = max(merged[-1][1], b)
        else:
            merged.append([a, b])
    for a, b in merged:
        print(f"music silent {a:.1f}-{b:.1f} s")
    return "*".join(f"clip(max(({a:.3f}-t)/{ramp},(t-{b:.3f})/{ramp}),0,1)" for a, b in merged) or "1"


def main():
    scenes = [s for s in json.load(open(os.path.join(B, "scenes.json"))) if s["id"] != "thumb"]
    only = [a for a in sys.argv[1:] if not a.startswith("-")]
    if "--mix" not in sys.argv:  # else the sound only: the scenes are already composed
        todo = [s for s in scenes if not only or s["id"] in only]
        with ThreadPoolExecutor(4) as pool:
            for s, _ in zip(todo, pool.map(scene, todo)):
                print(f"composed {s['id']}")
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(B, "concat.txt"), "w") as f:
        for s in scenes:
            f.write(f"file 'scenes/{s['id']}.mp4'\n")
    picture = os.path.join(B, "picture.mp4")
    ff("-f", "concat", "-safe", "0", "-i", os.path.join(B, "concat.txt"), "-c", "copy", picture)

    # The narration: each cue at its place in its scene, stretched with it.
    voice = json.load(open(os.path.join(B, "voice.json")))["scenes"]
    srt, chapters, cues, quiet, at, n = [], [], [], [], 0.0, 0
    for s in scenes:
        v = voice.get(s["id"], {"stretch": 1, "lead": 0, "cues": []})
        for c in v["cues"]:
            start = at + c["at"] * v["stretch"] + v["lead"]
            cues.append((start, c["file"], 0))
            n += 1
            srt.append(f"{n}\n{stamp(start)} --> {stamp(start + c['len'])}\n{c['text']}\n")
        # A capture the scene plays where its footage made it, raised or
        # lowered by its gain, mixed with the voice so the music ducks under
        # it too.
        for snd in s.get("sounds", []):
            cues.append((at + snd["at"], snd["src"], snd.get("gain", 0)))
            # A capture marked alone plays with the music faded out.
            if snd.get("alone"):
                quiet.append((at + snd["at"], at + snd["at"] + seconds(os.path.join(HERE, snd["src"]))))
        if s["chapter"]:
            chapters.append((at, s["chapter"]))
        at += s["dur"]
    inputs, graph = [], []
    for k, (start, f, gain) in enumerate(cues):
        inputs += ["-i", os.path.join(HERE, f)]
        ms = round(start * 1000)
        graph.append(f"[{k}:a]aresample=48000,volume={gain}dB,adelay={ms}|{ms}[a{k}]")
    voice_mix = ("".join(f"[a{k}]" for k in range(len(cues))) +
                 f"amix=inputs={len(cues)}:normalize=0,apad,atrim=0:{at},aformat=channel_layouts=stereo")
    music = os.path.join(B, "music.wav")
    if os.path.exists(music):
        # music.py's pad, quiet under the voice and quieter while it speaks.
        inputs += ["-i", music]
        graph.append(voice_mix + ",asplit[voice][key]")
        graph.append(f"[{len(cues)}:a]aresample=48000,volume=-15dB,afade=t=in:d=1.5,"
                     f"afade=t=out:st={at - 4}:d=4,volume='{silences(quiet)}':eval=frame[bed]")
        graph.append("[bed][key]sidechaincompress=threshold=0.015:ratio=8:attack=80:release=900:makeup=1[ducked]")
        graph.append("[voice][ducked]amix=inputs=2:normalize=0,loudnorm=I=-16:TP=-1.5:LRA=11[v]")
    else:
        graph.append(voice_mix + ",loudnorm=I=-16:TP=-1.5:LRA=11[v]")
    narration = os.path.join(B, "narration.wav")
    ff(*inputs, "-filter_complex", ";".join(graph), "-map", "[v]", "-ac", "2", "-ar", "48000", narration)
    ff("-i", picture, "-i", narration, "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k",
       "-shortest", "-movflags", "+faststart", os.path.join(OUT, f"{NAME}.mp4"))
    open(os.path.join(OUT, f"{NAME}.srt"), "w").write("\n".join(srt))
    # YouTube reads chapters from the description: the first at 0:00.
    lines = ["0:00 Intro"] + [f"{int(t // 60)}:{int(t % 60):02} {c}" for t, c in chapters]
    open(os.path.join(OUT, "chapters.txt"), "w").write("\n".join(lines) + "\n")
    # The thumbnail is the video's frame 0, the poster scene.
    ff("-i", os.path.join(OUT, f"{NAME}.mp4"), "-frames:v", "1", "-vf", "scale=1280:720:flags=lanczos",
       os.path.join(OUT, f"{NAME}-thumbnail.png"))
    # The copies the demo's README shows, kept beside the sources. The video
    # itself is a release asset: GitHub will not show a file this size.
    for src, dst in [(f"{NAME}.srt", "tutorial.srt"), (f"{NAME}-thumbnail.png", "tutorial.png")]:
        shutil.copyfile(os.path.join(OUT, src), os.path.join(HERE, dst))
    print(f"{NAME}.mp4: {at:.1f} s, {n} narration cues, {len(cues) - n} captures, {len(chapters)} chapters")


main()
