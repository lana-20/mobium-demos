"""Gathers what the video shows into build/data.json.

    python3 -I timeline.py

Reads the take in capture/take (the agent's stream, each line's arrival
time, and when the recording started), the setup commands' real output in
capture/, and the four devices' runs in ../evidence. Times are seconds on
the take's recording.
"""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
CAP = os.path.join(HERE, "capture")
TAKE = os.path.join(CAP, "take")
EV = os.path.join(HERE, "..", "evidence")

# When each screen first shows on the take, read off its frames. A call's
# time cannot say it: a batch can tap Back and nothing changes, and the next
# call does it.
STAGES = [(0.0, "Catalog"), (22.58, "Logo Tee"), (46.46, "Mug"), (53.94, "Cart"), (64.48, "Delivery"),
          (71.19, "Address"), (90.54, "Payment"), (100.95, "Review"), (107.83, "Placed")]


def short(name, args):
    name = name.replace("mcp__mobium__", "")
    target = args.get("target", "")
    if name == "app_batch":
        return name, " · ".join(short(s["name"], s.get("arguments", {}))[1] for s in args["steps"])
    if name in ("app_fill", "app_type"):
        return name, f'{name[4:]} {target} "{args.get("text", "")}"'
    if name == "app_tap":
        return name, f"tap {target}"
    if name == "app_wait_for":
        return name, f"wait {target} {args.get('condition', '')}"
    if name == "app_keyboard":
        return name, "hide keyboard"
    return name, {"app_map": "map the screen", "app_text": "read the text", "app_devices": "list devices",
                  "app_list_apps": "list apps", "app_launch": f"launch {args.get('app', '')}"}.get(name, name[4:])


def take():
    lines = open(os.path.join(TAKE, "agent.jsonl")).read().splitlines()
    times = [float(x) for x in open(os.path.join(TAKE, "agent.times")).read().split()]
    t0 = float(open(os.path.join(TAKE, "record-start")).read())
    calls, says, done, result = [], [], {}, {}
    for line, t in zip(lines, times):
        try:
            e = json.loads(line)
        except ValueError:
            continue
        t -= t0
        if e.get("type") == "assistant":
            for c in e["message"]["content"]:
                if c["type"] == "tool_use":
                    name, label = short(c["name"], c["input"])
                    calls.append({"t": round(t, 2), "id": c["id"], "name": name, "label": label})
                elif c["type"] == "text" and c["text"].strip():
                    says.append({"t": round(t, 2), "text": c["text"].strip()})
        elif e.get("type") == "user":
            for c in e["message"]["content"]:
                if isinstance(c, dict) and c.get("type") == "tool_result":
                    done[c["tool_use_id"]] = round(t, 2)
        elif e.get("type") == "result":
            result = {"t": round(t, 2), "turns": e.get("num_turns"), "cost": e.get("total_cost_usd"),
                      "seconds": round(e.get("duration_ms", 0) / 1000)}
    for c in calls:
        c["done"] = done.get(c.pop("id"))
    stages = [{"t": t, "name": name} for t, name in STAGES]
    final = says[-1]["text"] if says else ""
    return {"calls": calls, "says": says[:-1], "answer": final, "stages": stages, "result": result}


def lines(name):
    return open(os.path.join(CAP, name)).read().rstrip("\n").split("\n")


def device_runs():
    runs = []
    for d, label, kind in [(".", "Android emulator", "Android 17"), ("simulator", "iOS simulator", "iOS 27.0"),
                           ("android-phone", "Pixel 8 Pro", "real phone"), ("iphone", "iPhone 15 Plus", "real phone")]:
        head = open(os.path.join(EV, d, "transcript.md")).read().split("\n")[2]
        m = re.search(r"(\d+) Mobium calls, \d+ turns, (\d+) s", head)
        verdict = open(os.path.join(EV, d, "verdict.txt")).read()
        runs.append({"dir": d, "label": label, "os": kind, "calls": int(m.group(1)), "seconds": int(m.group(2)),
                     "pass": verdict.strip().splitlines()[-1].startswith("PASS")})
    return runs


def main():
    # The folder the store was downloaded into is this machine's.
    clean = lambda ls: [x.replace(CAP + os.sep, "…/") for x in ls]
    data = {
        "take": take(),
        "setup": {k: clean(lines(f"setup-{k}.txt")) for k in ("pip", "boot", "install", "mcp")},
        "verdict": {"pass": lines("verdict-pass.txt"), "fail": lines("verdict-fail.txt")},
        "refusals": lines("refusals.txt"),
        "devices": device_runs(),
    }
    data["setup"]["mcp"] = data["setup"]["mcp"][:2]
    # pip's download lines say only what this machine fetched: keep the commands and the result.
    pip = data["setup"]["pip"]
    data["setup"]["pip"] = [x for x in pip if x.startswith("$ ")] + [pip[-1]]
    data["refusals"] = [x for x in data["refusals"] if not x.startswith("waiting for")]
    data["setup"]["install"] = [x for x in data["setup"]["install"] if not x.startswith("waiting for")]
    os.makedirs(os.path.join(HERE, "build"), exist_ok=True)
    json.dump(data, open(os.path.join(HERE, "build", "data.json"), "w"), indent=1, ensure_ascii=False)
    # stage.html is opened from a file, where fetch is refused: it loads this.
    open(os.path.join(HERE, "build", "data.js"), "w").write("window.DATA = " + json.dumps(data, ensure_ascii=False) + ";\n")
    t = data["take"]
    print(f"{len(t['calls'])} calls, {len(t['says'])} remarks, stages {[s['name'] for s in t['stages']]}, "
          f"result {t['result']}")


main()
