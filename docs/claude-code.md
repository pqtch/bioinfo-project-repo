# How Claude Code works in this repo

Sections: What Claude Code is · Progressive disclosure · CLAUDE.md and the routing table · Rules · The skill · Hooks and guards · Git checks · How we worked with it · Using it for your own project

This page explains the Claude Code setup behind the pipeline: what each piece is, when the agent sees it, and why it is there. The tutorial is the [README](../README.md); this page covers only the agent.

## What Claude Code is

Claude Code is Anthropic's coding agent. You start it in a terminal inside a repository (`claude`), ask for something in plain words ("write step 03"), and it reads files, edits them and runs shell commands to do it. On its own it knows nothing about your project. Everything below is how this repo tells it what to do and stops it from doing what it shouldn't. Everything lives in ordinary files in the repo, so any clone has the same setup.

We ran it with no personal settings, so this repo's files were all it had to go on.

## Progressive disclosure

An agent can't read everything at once, and the more irrelevant text it reads, the worse it works. So the setup is in layers. The agent sees a small amount all the time, and each layer points to the next, which it opens only when the task needs it:

| Layer | When the agent sees it | What it holds |
|---|---|---|
| [CLAUDE.md](../CLAUDE.md) | every session, from the start | what the repo is, the routing table, the project's state |
| [.claude/rules/](../.claude/rules/) | every session, from the start | the rules: how work is done, the commit standard, working habits |
| a folder's own `CLAUDE.md` ([data/](../data/CLAUDE.md), [docs/](CLAUDE.md)) | only when it works in that folder | what to know before touching that folder |
| the skill's name and one-line description | every session | when to use the `pipeline-step` skill |
| the skill's [SKILL.md](../.claude/skills/pipeline-step/SKILL.md) | only when it writes a step | how to write any step |
| one step's instruction file (`steps/NN_*.md`) | only for that step | what that step needs: tool, options, checks |

A session that is fixing a typo in the README reads a few lines of context. A session writing the ASTRAL step reads those same lines, plus the skill and the ASTRAL instructions, and nothing about BLAST.

## CLAUDE.md and the routing table

[CLAUDE.md](../CLAUDE.md) is the file Claude Code reads first. Ours has three parts:

- **What the repo is**, in one paragraph.
- **Where things are:** a routing table with one row per path. **A row points; it never answers.** It says only enough to decide whether to open the path ("`config.sh`: the one file a group edits"), and the agent opens the file to learn the rest. That keeps CLAUDE.md short, and it means a fact has one home (rule 1, "one source per fact"), so it can't drift out of date in two places.
- **State:** what is built, what was run, what is next. It is the agent's memory between sessions: a new session reads it instead of being told again.

## Rules

[.claude/rules/](../.claude/rules/) holds three files that Claude Code loads at the start of every session:

- [rules.md](../.claude/rules/rules.md): how work is done here. Agents write and people run; `results/` comes only from scripts; scripts stay generic (read `config.sh`, never hard-code a group's loci); all AI use is reported.
- [commit.md](../.claude/rules/commit.md): the commit standard, `<area>: <what changed>`, and "agents commit, people push".
- [lean.md](../.claude/rules/lean.md): working habits, such as fixing a fault where it is shared and leaving one runnable check for non-trivial logic.

A rule earns its place only if the agent would get it wrong without it. Where a rule matters too much to rely on the agent remembering it, a hook or git check enforces it (below).

## The skill

A skill is a folder of instructions for one kind of task. Ours is [pipeline-step](../.claude/skills/pipeline-step/SKILL.md): how to write one pipeline step. A step is five things that move together: the script `scripts/NN_<step>.sh`, its output folder in `results/`, its full tutorial page in `docs/tutorial/`, its short README entry, and its instruction file. The skill holds a script standard ([script-standard.md](../.claude/skills/pipeline-step/script-standard.md)), a script template ([template.sh](../.claude/skills/pipeline-step/template.sh)), a template for the README entry ([readme-section.md](../.claude/skills/pipeline-step/readme-section.md)), and one instruction file per step in [steps/](../.claude/skills/pipeline-step/steps/).

Because every step is written from the same standard, every script has the same shape: it reads `config.sh`, loops over whatever loci are in `data/raw/`, writes to its own `results/NN_<step>/` folder, records tool versions, and puts the tool's warnings in a table.

## Hooks and guards

Hooks are scripts that Claude Code runs on events, such as before or after a tool call. They are registered in [.claude/settings.json](../.claude/settings.json) and live in [.claude/hooks/](../.claude/hooks/). A rule asks the agent to behave; a hook makes sure it does. A guard that exits with code 2 blocks the call and shows the agent the reason, so it can change course.

- [guard_paths.sh](../.claude/hooks/guard_paths.sh) (before every edit, write or shell command) blocks changes to `data/raw/` (the input), `results/` (only scripts write it), `docs/assignment.md` (the spec, kept word for word) and `docs/ai-use-log.md` (the record).
- [guard_tools.sh](../.claude/hooks/guard_tools.sh) (before every shell command) blocks running the pipeline tools (BLAST, MAFFT, IQ-TREE, ASTRAL, gotree) and the pipeline scripts, so a group member runs the pipeline on erdos. It also blocks `git push` and every way around the git checks (`--no-verify`, `commit -n`, changing `core.hooksPath`). `bash -n`, a syntax check that runs nothing, is allowed.
- [log_ai_use.sh](../.claude/hooks/log_ai_use.sh) (at session start, on each prompt, and after each tool call) appends one line per event to [ai-use-log.md](ai-use-log.md): every prompt, file change, command and blocked call. The README's "Use of AI tools" section is written from that record, not from memory. It never blocks anything.
- [test_guards.sh](../.claude/hooks/test_guards.sh) feeds the guards fake tool calls and checks that each one blocks or passes what it should. Run `bash .claude/hooks/test_guards.sh` after changing a guard.

One known limit: the guards read the text of a command, so they also fire when a command only *mentions* a tool or a protected path (in a heredoc, a `sed` pattern or a commit message). They block too much rather than too little, and are a bit overkill for a task of this kind.

## Git checks

[.githooks/](../.githooks/) holds three git hooks. They work with any tool, not just Claude Code. Turn them on once per clone with `git config core.hooksPath .githooks`.

- **commit-msg** checks only agent commits (Claude Code sets `CLAUDECODE=1` in its shell). It refuses a message that breaks the commit standard and adds the trailers `Agent: Claude Code` and `Agent-Session: <id>`, so `git log` shows which commits an agent wrote and links each one to the log.
- **pre-commit** refuses a commit when the tutorial shows a `bash` command that no script contains, so the tutorial can't drift away from the code.
- **pre-push** re-checks every agent commit being pushed, the tutorial commands, that every script parses, and the guard test.

## How we worked with it

1. A group member asked the agent for one step ("write step 05, the ASTRAL species tree").
2. The agent read the `pipeline-step` skill and that step's instructions, wrote the script, its tutorial page and its README entry, checked the script with `bash -n`, and committed. The guards stopped it from running anything.
3. The group member read the commit (`git log origin/main..HEAD --stat`, `git show`) and pushed it.
4. On erdos they pulled and ran the script, then pasted the output back, or copied `results/` back, for the agent to write up the result.
5. When a result looked wrong, the agent fixed the script and the cycle repeated. [Challenges](challenges.md) lists what that turned up.

The rule behind all of it: **agents write, people run and push, and every group member can explain the step without the AI.**

## Using it for your own project

1. Copy `CLAUDE.md`, `.claude/` and `.githooks/` into your repository, and run `git config core.hooksPath .githooks`.
2. Rewrite the first paragraph and the State section of `CLAUDE.md` for your project. Keep the routing table, and change its rows if your folders differ.
3. Leave the pipeline steps alone if your project uses the same pipeline. Otherwise change `.claude/skills/pipeline-step/steps/`, and the tool list in `.claude/hooks/guard_tools.sh` (then run `test_guards.sh`).
4. Empty `docs/ai-use-log.md`: the hooks fill it with your own sessions.

For another agent (Codex, Gemini, Cursor), see the note in [CLAUDE.md](../CLAUDE.md): the rules carry over as an `AGENTS.md`, and the git checks work as they are, but the Claude Code hooks and the skill do not.
*Ultimately, just ask Claude, Gemini, ChatGPT, etc. to take a look at this setup and adapt it for your purposes.*
