# Use of AI tools

*The full account; the [README](../README.md#use-of-ai-tools) has its summary.*

**Tool.** Claude Code (Anthropic's coding agent, model Claude Opus 5.5), run in this repository on our own computers.

**What it did.** It wrote and revised the scripts in `scripts/` and this README, ran the plain text and git commands that inspect files, and committed its changes. It did not run the pipeline: guards in `.claude/hooks/` block the bioinformatics tools (BLAST, MAFFT, IQ-TREE, ASTRAL, gotree) and the pipeline scripts for the agent. A group member ran every step on erdos and pasted the output back. It looked up each gene's function in NCBI Gene (step 08), read through NCBI's public E-utilities interface.

**The record.** [`docs/ai-use-log.md`](ai-use-log.md) is written automatically, not by the agent: every prompt, file change, command and blocked call, by date and session. Every agent commit names its session (`Agent-Session:` in `git log`). In the logged sessions:

| Session | When (2026-12-06) | Work |
|---|---|---|
| `a6121e05` | 17:15–18:01 | steps 01–02: scripts to the standard, Setup section, results written up |
| `70b7849a` | 18:09–18:49 | steps 03–04: scripts, README sections, the step 04 parser fix |
| `65748c82` | 18:59 onward | checks of the 03–04 re-runs; steps 05–08; About, Challenges and this section |

The guards blocked 13 agent commands in these sessions; each is in the log. The guards match a command's text, so most of them fired on commands that only *mentioned* a tool or a protected path. Of the nine in sessions `a6121e05` and `65748c82`, whose transcripts we reviewed afterwards, eight were of this kind: a README or script edit whose text named `mafft`, `astral` or `gotree`; a `sed` on a script whose text contained a `results/` path; a commit message; and once reading (not changing) the commit-check setting. The ninth stopped the agent running step 08's script on test data in a temporary folder. None was an attempt to run the pipeline on our data or to push. We did not review the four in session `70b7849a`.

**What the record does not cover.**
- The log's entries from 17:15 to 17:40 were lost when the file was accidentally reset, and were restored from the session's transcript; the note in the log says how they were rebuilt and checked.
- The commit that added the Claude Code setup (`fdb83d5`, 17:08) carries no session.
- The work before 2026-12-06 (the first BLAST and MAFFT scripts of 2026-12-03, the repository layout) carries no session.

**How we checked its output.**
- **Every number in the README comes from a results file** that a script wrote on erdos, and the README names the file. After each run we compared the README with those files; when a re-run changed a number (step 04's log-likelihood, from −239,906.29 to −239,906.28), the README was corrected.
- **The README's commands are the scripts' commands.** A commit check (`.githooks/pre-commit`) refuses a README whose `bash` blocks differ from the scripts.
- **The logic that is not a tool call was tested.** Step 07's comparison has a self-test on small trees with known answers, which caught a deliberately planted error. Step 08 stops when a locus or gene is missing, rather than leaving a blank cell.
- **The outputs were read, not just produced.** We looked at every figure; the first version was illegible, and we had it redrawn (Challenges). The rooted trees' support tables were compared with the unrooted trees, to confirm every support value stayed on its branch. Each re-run's trees were compared with the previous run's, topology by topology.
- **Claims were checked against sources.** Gene functions come from NCBI Gene, cited per gene. When the agent read the treeshrew's position off the reference tree picture, we had it remove the claim: a picture is not a source we can cite. A claim it could not support (that a re-run's changes were never at the focal node, for a run nobody had checked) was narrowed.
- **People push, after review.** The agent cannot push; our procedure is that a group member reads every new commit (`git log origin/main..HEAD`, `git show`) before pushing it. Our rule is that every group member must be able to explain each step in the pipeline.
