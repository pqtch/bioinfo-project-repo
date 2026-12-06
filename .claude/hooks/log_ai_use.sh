#!/usr/bin/env bash
# AI-use logger (SessionStart, UserPromptSubmit, PostToolUse): appends one line per event to
# docs/ai-use-log.md — a session starting (with its model), each prompt, each file change, command, skill
# or subagent — so the README's "Use of AI tools" section can be written from a record, not from memory.
# Prints nothing, so it adds nothing to the agent's context. Never blocks: it always exits 0.
input=$(cat)
LOG_PY=$(cat <<'PY'
import json, os, sys, datetime
d = json.load(sys.stdin)
root = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
ev = d.get("hook_event_name", "")
sid = (d.get("session_id") or "?")[:8]

def short(s, n=160):
    s = " ".join(str(s).split())
    return s if len(s) <= n else s[: n - 1] + "…"

def rel(p):
    try:
        return os.path.relpath(p, root)
    except ValueError:
        return p

line = None
if ev == "SessionStart":
    model = f", {d['model']}" if d.get("model") else ""
    line = f"session start ({d.get('source', 'startup')}{model})"
elif ev == "UserPromptSubmit":
    line = f'prompt · "{short(d.get("prompt", ""))}"'
elif ev == "PostToolUse":
    tool = d.get("tool_name", "")
    t = d.get("tool_input", {}) or {}
    if tool in ("Write", "Edit", "MultiEdit", "NotebookEdit"):
        line = f"{tool} · {rel(t.get('file_path') or t.get('notebook_path') or '?')}"
    elif tool == "Bash":
        line = f"Bash · {short(t.get('command', ''))}"
    elif tool == "Skill":
        line = f"Skill · {t.get('skill', '?')}"
    elif tool in ("Task", "Agent"):
        line = f"{tool} · {short(t.get('description') or t.get('prompt', ''), 100)}"
if line:
    with open(os.path.join(root, "docs", "ai-use-log.md"), "a") as f:
        f.write(f"- {datetime.datetime.now():%Y-%m-%d %H:%M} · {sid} · {line}\n")
PY
)
python3 -c "$LOG_PY" <<<"$input" || true
exit 0
