# Rules
1. **One source per fact.** Code is the source of truth. Anywhere else, point at the original or generate from it; never hand-copy it, because a copy falls behind.
2. **Commands live in `scripts/`, numbered in run order.** A result that no script produces does not belong in `results/`.
3. **`results/` is regenerable.** Anything in it must be reproducible by running the scripts from a clean clone.
4. **Paths are repo-relative,** so the repo works from any clone.
5. **Agents write; people run.** An agent writes scripts and docs here; a group member runs the pipeline on erdos (the class server), not on a laptop. `.claude/hooks/guard_tools.sh` blocks the pipeline tools for agents. Likewise agents commit and people push (`.claude/rules/commit.md`).
6. **Generic first.** Scripts read [config.sh](../../config.sh) and loop over whatever loci are in `data/raw/`; never hardcode a locus number, a species or a group. Group 6's specifics belong only in `README.md` and the State in `CLAUDE.md`.
7. **The tutorial is `README.md` in brief and `docs/tutorial/` in full.** Each step's full page (`docs/tutorial/NN_<step>.md`) gives the tool, its relevant options, caveats and the exact command (spec, "Repository Requirements"); its README entry gives one line of each, the main command, the result in a sentence, and a link to the page. Write a step's script, its page and its README entry together, with the `pipeline-step` skill.
8. **Report all AI use.** `docs/ai-use-log.md` records it automatically; the README's "Use of AI tools" section summarizes it and says how each output was checked. Every group member must be able to explain every command and flag in their own section without AI.
