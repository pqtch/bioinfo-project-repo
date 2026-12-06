#!/usr/bin/env bash
# PreToolUse guard (Edit, Write, MultiEdit, NotebookEdit, Bash): refuses agent changes to the files only
# people or scripts may change: data/raw/ (raw input), results/ (script output), docs/assignment.md (the
# spec, verbatim) and docs/ai-use-log.md (the hooks' record). Exit 2 blocks the call and shows the reason
# to the agent; each block is also written to docs/ai-use-log.md. Tested by .claude/hooks/test_guards.sh.
input=$(cat)
GUARD_PY=$(cat <<'PY'
import json, os, re, sys, datetime
d = json.load(sys.stdin)
root = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
tool = d.get("tool_name", "")
t = d.get("tool_input", {}) or {}

PROTECTED = [
    ("data/raw/", "is raw input data, read-only (data/CLAUDE.md). Write derived files to results/ from a script."),
    ("results/", "is in results/, which only scripts write (rules 2-3). Change the script in scripts/; a group member runs it."),
    ("docs/assignment.md", "is the professor's spec, kept verbatim. Point at it; don't edit it."),
    ("docs/ai-use-log.md", "is written only by the hooks, so it stays an honest record."),
]

def rel(p):
    p = os.path.normpath(os.path.join(root, p)) if not os.path.isabs(p) else os.path.normpath(p)
    return os.path.relpath(p, root)

def hit(path):
    for prefix, why in PROTECTED:
        if path == prefix.rstrip("/") or path.startswith(prefix):
            return f"{path} {why}"
    return None

reason = None
if tool in ("Edit", "Write", "MultiEdit", "NotebookEdit"):
    p = t.get("file_path") or t.get("notebook_path") or ""
    if p:
        reason = hit(rel(p))
elif tool == "Bash":
    cmd = t.get("command", "")
    targets = r"(?:\./)?(data/raw\b|results/|docs/assignment\.md|docs/ai-use-log\.md)"
    # a redirect into a protected path, or a command that changes files naming one
    if re.search(r">>?\s*[\"']?" + targets, cmd) or re.search(
            r"\b(rm|mv|cp|touch|truncate|tee|sed\s+-i|chmod|ln)\b[^;&|\n]*" + targets, cmd):
        m = re.search(targets, cmd)
        reason = f"this command changes {m.group(1)}, which agents may not change (data/CLAUDE.md, docs/CLAUDE.md, rules 2-3)."

if reason:
    with open(os.path.join(root, "docs", "ai-use-log.md"), "a") as f:
        f.write(f"- {datetime.datetime.now():%Y-%m-%d %H:%M} · {d.get('session_id','?')[:8]} · BLOCKED {tool} · {reason}\n")
    print(f"BLOCKED by .claude/hooks/guard_paths.sh: {reason}", file=sys.stderr)
    sys.exit(2)
PY
)
python3 -c "$GUARD_PY" <<<"$input"
