"""Claude Code's stream as a page to read: each Mobium tool the agent called,
its arguments and the start of the answer, then the agent's last words. Paths
on this computer are left out."""
import json
import re

PATHS = re.compile(r"(/(Users|home|private|tmp|var/folders)/|[A-Za-z]:\\+Users\\+)[^\s\"']*")


def clean(text):
    return PATHS.sub("<path>", text)


def answer(content):
    if isinstance(content, str):
        return content
    return "\n".join(c.get("text", "") if c.get("type") == "text" else "[an image]" for c in content or [])


def write(stream, took):
    """The page, and the agent's last words."""
    model, calls, results, end = "", [], {}, {}
    for line in stream.splitlines():
        try:
            m = json.loads(line)
        except ValueError:
            continue
        kind = m.get("type")
        if kind == "system" and m.get("subtype") == "init":
            model = m.get("model", "")
        elif kind == "result":
            end = m
        elif kind in ("assistant", "user"):
            content = m["message"].get("content")
            for c in content if isinstance(content, list) else []:
                if c.get("type") == "tool_use":
                    calls.append((c["id"], c["name"].replace("mcp__mobium__", ""), c.get("input", {})))
                elif c.get("type") == "tool_result":
                    results[c["tool_use_id"]] = bool(c.get("is_error")), answer(c.get("content"))
    said = clean(end.get("result") or "").strip()
    page = [f"# What the agent did\n\nModel: `{model}`. {len(calls)} Mobium calls, {took} s, "
            f"${end.get('total_cost_usd') or 0:.2f} of tokens.\n",
            "| # | Call | Arguments | Answer, its start |", "| --- | --- | --- | --- |"]
    for n, (i, name, args) in enumerate(calls, 1):
        refused, text = results.get(i, (False, ""))
        text = "the installed apps, not shown" if name == "app_list_apps" else " ".join(clean(text).split())
        text = text[:137] + "..." if len(text) > 140 else text
        args = clean(json.dumps(args, ensure_ascii=False))
        row = [f"`{name}`", f"`{args}`", ("**refused:** " if refused else "") + text]
        page.append(f"| {n} | " + " | ".join(c.replace("|", "\\|") for c in row) + " |")
    page.append(f"\n## The agent's answer\n\n{said}\n")
    return "\n".join(page), said
