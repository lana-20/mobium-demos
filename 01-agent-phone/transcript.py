"""Turn Claude Code's stream-json into a readable transcript: each Mobium
tool the agent called, with its arguments and the first lines of the answer,
then the agent's own last words. Paths on this machine are left out, and
every device is written by its kind: the run's own as <KIND>, any other as
<other emulator>, <other simulator>, <other android-phone> or <other
iphone>, since a phone's id is its owner's.

    python3 transcript.py agent.jsonl <seconds> [devices.json DEVICE KIND] > transcript.md

devices.json is `mobium devices --json`, taken before the run.
"""
import json
import re
import sys

HIDE = [(re.compile(r"/(Users|home|private/tmp|tmp|var/folders)/[^\s\"']*"), "<path>")]


def device_labels(path, own, kind):
    """Each device id in `mobium devices --json` mapped to its label."""
    labels = {own: f"<{kind}>"} if own else {}
    try:
        devices = json.load(open(path))["devices"]
    except (OSError, ValueError, KeyError, TypeError):
        return labels
    for d in devices:
        i = d.get("id", "")
        if not i or i in labels:
            continue
        ios = d.get("platform") == "ios"
        if d.get("emulator"):
            what = "simulator" if ios else "emulator"
        else:
            what = "iphone" if ios else "android-phone"
        labels[i] = f"<other {what}>"
    return labels


LABELS = {}


def clean(text):
    for pat, rep in HIDE:
        text = pat.sub(rep, text)
    for i in sorted(LABELS, key=len, reverse=True):
        text = text.replace(i, LABELS[i])
    return text


def result_text(content):
    if isinstance(content, str):
        return content
    parts = []
    for c in content or []:
        if c.get("type") == "text":
            parts.append(c.get("text", ""))
        elif c.get("type") == "image":
            parts.append("[an image]")
    return "\n".join(parts)


def main():
    path, took = sys.argv[1], sys.argv[2]
    if len(sys.argv) > 5:
        LABELS.update(device_labels(sys.argv[3], sys.argv[4], sys.argv[5]))
    model, calls, results, final, turns, cost = "", [], {}, "", 0, None
    for line in open(path):
        try:
            m = json.loads(line)
        except ValueError:
            continue
        if m.get("type") == "system" and m.get("subtype") == "init":
            model = m.get("model", "")
        elif m.get("type") == "assistant":
            for c in m["message"].get("content", []):
                if c.get("type") == "tool_use":
                    calls.append((c["id"], c["name"].replace("mcp__mobium__", ""), c.get("input", {})))
        elif m.get("type") == "user":
            for c in m["message"].get("content", []):
                if isinstance(c, dict) and c.get("type") == "tool_result":
                    results[c["tool_use_id"]] = (bool(c.get("is_error")), result_text(c.get("content")))
        elif m.get("type") == "result":
            final, turns = m.get("result", ""), m.get("num_turns", 0)
            cost = m.get("total_cost_usd")

    spent = f", ${cost:.2f} of tokens" if cost is not None else ""
    print(f"# What the agent did\n\nModel: `{model}`. {len(calls)} Mobium calls, {turns} turns, {took} s{spent}.\n")
    print("| # | Call | Arguments | Answer, first lines |\n| --- | --- | --- | --- |")
    for i, (cid, name, args) in enumerate(calls, 1):
        err, text = results.get(cid, (False, ""))
        lines = [l for l in clean(text).splitlines() if l.strip()][:2]
        if name == "app_list_apps" and not err:
            # The emulator's installed apps are not the demo's to show.
            try:
                lines = [f"{len(json.loads(text)['apps'])} apps"]
            except (ValueError, KeyError):
                lines = ["the installed apps"]
        shown = " / ".join(lines).replace("|", "\\|")
        if len(shown) > 140:
            shown = shown[:137] + "..."
        mark = "**refused:** " if err else ""
        print(f"| {i} | `{name}` | `{clean(json.dumps(args, ensure_ascii=False))}` | {mark}{shown} |")
    print(f"\n## The agent's answer\n\n{clean(final).strip()}")


main()
