# Commit Standard

**For agent commits** (people may follow it too, but nothing checks theirs). One line: `<area>: <what changed>`, lowercase, under 72 characters. The area says which part of the project moved, so `git log` reads as the project's history.

### Template:
```
<area>: <what changed>
```

### Areas
| Area | Use for | Example |
|---|---|---|
| `step NN` | one pipeline step: its script, its results, its README section | `step 03: gene trees with IQ-TREE ModelFinder and UFBoot` |
| `readme` | tutorial text not tied to one step (About, Challenges, Bibliography, AI use) | `readme: add challenges section` |
| `config` | `config.sh` | `config: set threads to 8 for erdos` |
| `agent` | `.claude/`, `.githooks/`, `CLAUDE.md` files | `agent: add tool guard` |
| `docs` | `docs/` | `docs: add reference tree figure` |
| `data` | `data/raw/` (a group swapping in its own loci) | `data: group 3 loci` |

Merge and revert commits keep git's own message. The hook adds two trailers to every agent commit, `Agent: Claude Code` and `Agent-Session: <id>`; the id matches the session column in `docs/ai-use-log.md`, so the README's AI-use section can name which commits an agent wrote.

**Checked** by `.githooks/commit-msg` (in an agent's shell only, where Claude Code sets `CLAUDECODE=1`: refuses a message that breaks this standard and adds the trailers), `.githooks/pre-commit` (refuses a README whose `bash` blocks don't match the scripts) and `.githooks/pre-push` (below). Turn them on once per clone: `git config core.hooksPath .githooks`. Commits made on github.com skip them.

**Agents commit; people push.** An agent commits at each natural boundary (a step's script and README section together), following this standard, and never pushes: `.claude/hooks/guard_tools.sh` refuses `git push` and any way around the checks (`--no-verify`, `commit -n`, changing `core.hooksPath`). Before pushing, a group member checks every new commit: reads `git log origin/main..HEAD --stat` and `git show <commit>`, then pushes. `.githooks/pre-push` re-checks each agent commit's message, the README commands, that every script parses, and the guard test, and refuses the push on a failure.
