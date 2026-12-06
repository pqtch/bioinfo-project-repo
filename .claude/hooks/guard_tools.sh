#!/usr/bin/env bash
# PreToolUse guard (Bash): agents write the pipeline, people run it (rules.md 5). Refuses running a
# pipeline tool (blastn, makeblastdb, datasets, mafft, iqtree2, astral, gotree) or a pipeline script,
# so heavy runs happen on erdos by a group member. `bash -n scripts/NN_x.sh` (a syntax check, runs
# nothing) is allowed. Exit 2 blocks and shows the reason; each block is logged to docs/ai-use-log.md.
# Also refuses `git push` (agents commit, a group member checks and pushes: .claude/rules/commit.md) and
# any way around the commit checks (--no-verify, commit -n, changing core.hooksPath).
# Tested by .claude/hooks/test_guards.sh.
input=$(cat)
GUARD_PY=$(cat <<'PY'
import json, os, re, sys, datetime
d = json.load(sys.stdin)
if d.get("tool_name") != "Bash":
    sys.exit(0)
cmd = (d.get("tool_input", {}) or {}).get("command", "")
root = os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()

# where a command can start: line start, after ; & | ( $( , or after do/then/else/time/env/xargs/sudo
START = r"(?:^|[;&|(\n]|\$\(|\b(?:do|then|else|time|env|xargs|sudo)\s)\s*"
TOOLS = r"(?:\S*/)?(blastn|blastp|tblastn|makeblastdb|datasets|mafft(?:\.bat)?|iqtree2?|astral|gotree)\b"
SCRIPT = r"(?:(?:bash|sh|zsh|source|\.)\s+(?!-n\b)|\./)(?:\./)?(scripts/\S+)"

reason = None
GIT = START + r"git\b(?:\s+-C\s+\S+)?"
m = re.search(START + TOOLS, cmd)
if re.search(GIT + r"\s+push\b", cmd):
    reason = "agents commit but never push; a group member checks the commits (git log origin/main..HEAD) and pushes (.claude/rules/commit.md)."
elif re.search(r"--no-verify\b|core\.hooksPath", cmd) or re.search(GIT + r"\s+commit\b[^;&|\n]*\s-[a-zA-Z]*n[a-zA-Z]*\b", cmd):
    reason = "agents may not skip or change the commit checks; if a check refused your commit, fix what it named (.claude/rules/commit.md)."
elif m:
    reason = f"agents don't run pipeline tools here ({m.group(1)}); write it into a script and a group member runs it on erdos (rules.md 5)."
elif re.search(r"\bjava\b[^;&|\n]*astral", cmd):
    reason = "agents don't run ASTRAL here; write it into a script and a group member runs it on erdos (rules.md 5)."
else:
    m = re.search(START + SCRIPT, cmd)
    if m:
        reason = f"agents don't run pipeline scripts ({m.group(1)}); check syntax with 'bash -n {m.group(1)}' and leave the run to a group member on erdos (rules.md 5)."

if reason:
    with open(os.path.join(root, "docs", "ai-use-log.md"), "a") as f:
        f.write(f"- {datetime.datetime.now():%Y-%m-%d %H:%M} · {d.get('session_id','?')[:8]} · BLOCKED Bash · {reason}\n")
    print(f"BLOCKED by .claude/hooks/guard_tools.sh: {reason}", file=sys.stderr)
    sys.exit(2)
PY
)
python3 -c "$GUARD_PY" <<<"$input"
