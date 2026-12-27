"""Turn Claude Code's stream-json into a readable transcript: each command
the agent ran, the first lines of what it printed, then the agent's own
last words. Paths on this machine are left out, the two devices are
written <android> and <ios>, any other device the agent saw, such as in
`mobium devices`, <another device>, and an iPhone's name <name>.

    python3 transcript.py agent.jsonl <seconds> <android-serial> <ios-udid> [other-id ...] > transcript.md
"""
import json
import re
import sys

PATHS = re.compile(r"/(Users|home|private/tmp|tmp|var/folders)/[^\s\"']*")
# `mobium devices` names an iPhone as its owner named it.
NAMES = re.compile(r"(\(ios device, )[^,)]*,")


def main():
    path, took, android, ios = sys.argv[1:5]
    others = [o for o in sys.argv[5:] if o not in (android, ios)]

    def clean(text):
        text = PATHS.sub("<path>", text)
        text = NAMES.sub(r"\1<name>,", text)
        for o in others:
            text = text.replace(o, "<another device>")
        return text.replace(android, "<android>").replace(ios, "<ios>")

    def result_text(content):
        if isinstance(content, str):
            return content
        return "\n".join(c.get("text", "") for c in content or [] if c.get("type") == "text")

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
                    what = c.get("input", {}).get("command") or c.get("input", {}).get("skill") or json.dumps(c.get("input", {}))
                    calls.append((c["id"], c["name"], what))
        elif m.get("type") == "user":
            for c in m["message"].get("content", []):
                if isinstance(c, dict) and c.get("type") == "tool_result":
                    results[c["tool_use_id"]] = (bool(c.get("is_error")), result_text(c.get("content")))
        elif m.get("type") == "result":
            final, turns = m.get("result", ""), m.get("num_turns", 0)
            cost = m.get("total_cost_usd")

    commands = sum(1 for _, name, _ in calls if name == "Bash")
    spent = f", ${cost:.2f} of tokens" if cost is not None else ""
    print(f"# What the agent did\n\nModel: `{model}`. {commands} commands, {turns} turns, {took} s{spent}.\n")
    print("| # | Tool | Command | Output, first lines |\n| --- | --- | --- | --- |")
    for i, (cid, name, what) in enumerate(calls, 1):
        err, text = results.get(cid, (False, ""))
        lines = [l for l in clean(text).splitlines() if l.strip()][:2]
        if name == "Skill":
            lines = ["the skill, loaded"]
        shown = " / ".join(lines).replace("|", "\\|")
        if len(shown) > 140:
            shown = shown[:137] + "..."
        mark = "**refused:** " if err else ""
        cmd = clean(what).replace("|", "\\|").replace("\n", " ")
        print(f"| {i} | {name} | `{cmd}` | {mark}{shown} |")
    print(f"\n## The agent's answer\n\n{clean(final).strip()}")


main()
