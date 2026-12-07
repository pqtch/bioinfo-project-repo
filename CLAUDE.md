# bioinfo-project-repo — a reusable phylogenomics pipeline for OrthoMaM loci (CISC 4020, Fordham, Fall 2026)

Any group in the class can clone this repo, put its ten OrthoMaM loci in `data/raw/`, edit [config.sh](config.sh), and run `scripts/` in order to get gene trees, a concatenation tree, an ASTRAL species tree, plots and a comparison. **Group 6's project is the worked example:** where does the treeshrew (*Tupaia belangeri*) sit relative to primates (*Pongo abelii*) and rodents (*Mus musculus*), and do a concatenated ML tree and an ASTRAL species tree agree? The professor's spec is [docs/assignment.md](docs/assignment.md).

## Where things are
A row points at a path and says only enough to decide whether to open it; open the path to learn more. A folder with something to know before working in it has its own `CLAUDE.md`.

| Path | What it is |
|---|---|
| `README.md` | the tutorial in brief: the graded write-up, one short entry per step, results |
| `docs/tutorial/` | the tutorial in full: one page per step (tool, options, caveats, commands, result), plus setup and data |
| `docs/about.md`, `docs/challenges.md`, `docs/ai-use.md` | the full About, Challenges and Use of AI tools sections; the README summarizes them |
| `docs/claude-code.md` | how the agent setup works (CLAUDE.md, rules, skill, hooks, git checks) and how to reuse it |
| `config.sh` | the one file a group edits: data folder, outgroup, focal taxa, threads |
| `data/raw/` | the input loci, one unaligned FASTA per locus; read-only (`data/CLAUDE.md`) |
| `docs/assignment.md` | the professor's project spec, verbatim |
| `docs/orthomam_tree.jpg` | the OrthoMaM reference species tree (Figure 1 of the spec) |
| `docs/ai-use-log.md` | every agent prompt, change, command and blocked call; written by hooks |
| `scripts/` | one script per pipeline step, numbered in run order |
| `results/` | everything the scripts produce; regenerable |
| `.claude/rules/` | rules, commit standard, lean habits; auto-loaded by Claude Code |
| `.claude/skills/pipeline-step/` | how to write one step: script standard, templates, one instruction file per step |
| `.claude/hooks/` | guards (protected paths, pipeline tools) and the AI-use logger; `test_guards.sh` tests them |
| `.claude/settings.json` | registers the hooks |
| `.githooks/` | commit-message, tutorial-command (README and `docs/tutorial/`) and pre-push checks; on with `git config core.hooksPath .githooks` |

## Rules
In [.claude/rules/](.claude/rules/): `rules.md` (how work is done here), `commit.md` (the commit standard), `lean.md` (working habits). Claude Code loads them automatically.

> **Other agents (Codex, Gemini, Cursor, …):** this setup is built for Claude Code. To use it elsewhere, convert it to the generic `AGENTS.md` convention: copy this file to `AGENTS.md` and paste in the files from `.claude/rules/`. The guards and AI-use logger (`.claude/hooks/`, registered in `.claude/settings.json`) and the `pipeline-step` skill do not carry over: re-register the hooks in that tool's own hook system, or follow the rules by hand. The git checks in `.githooks/` work with any tool.

## State
- **Group 6:** Patch Shields, Sam Watson, Theda Wilkens.
- **Due:** repository Mon 2026-12-07, 2:00 PM; 10-minute talk in class the same day (30% of the project grade).
- **Pipeline (fixed by the spec):** BLAST → MAFFT → IQ-TREE gene trees → partitioned concatenation → ASTRAL → plots rooted on the outgroup → Robinson–Foulds comparison. One script per step; each step's instructions are in the `pipeline-step` skill.
- **Research question (group 6):** with one primate, one rodent and one treeshrew there are three arrangements: (Tupaia, Pongo), (Tupaia, Mus), (Pongo, Mus). Each gene tree votes; ASTRAL tallies; concatenation pools.
- **Known data issues (group 6):** the treeshrew is shorter than mouse and orangutan in all ten loci; the platypus is partial in loci 53, 54 and 57; the elephant is about half-length in locus 57; dog in locus 60 has a length not divisible by 3; a few loci contain N.
- **Built:** steps 01 (BLAST), 02 (alignment, L-INS-i for every locus) 03 (IQ-TREE gene trees) and 04 (partitioned concatenation) written to the standard, run on erdos on 2026-12-06, outputs in `results/01_blast/`, `results/02_mafft/`, `results/03_gene_trees/` and `results/04_concat/`, README sections and Results written. The conda environment on erdos has the tools for steps 01–02 plus `astral-tree`, `gotree`, `biopython` and `matplotlib`; IQ-TREE 3.1.4 runs as `iqtree`; scripts look for `iqtree3`, `iqtree2`, then `iqtree`. README has a Setup section. The agent setup: rules, the `pipeline-step` skill, guards, AI-use log, commit check.
- **Git:** agents commit, never push; a group member checks every commit, then pushes (`.claude/rules/commit.md`).
- **Step 05:** run on erdos 2026-12-06, Result written: same topology as the concatenation tree; the treeshrew–orangutan branch has LPP 0.42 with a quartet tie (q1 = q3 = 0.4). Re-run after its warnings pattern was widened; `warnings.tsv` now lists ASTRAL's low-gene-count note on all seven internal branches.
- **Step 06:** run on erdos 2026-12-06, Result written; both rooted trees have the same seven clades. Figures reworked after two runs (Bio.Phylo's own mid-branch labels turned off; both support figures drawn as cladograms; a third, `concat_tree_lengths`, to scale without support): re-run once, check the three figures, copy `results/06_plot/` back.
- **Step 07:** run on erdos 2026-12-06; Result and discussion written: RF 0; gene-tree vote 4 (Tupaia, Pongo) / 4 (Tupaia, Mus) / 2 (Pongo, Mus), none UFBoot ≥ 95; the (Tupaia, Pongo) loci hold 55% of the sites. Re-run with `--lengths` (sites per vote); the results match the README. Step 06's gotree version now comes from `conda list`; re-running 06 would refresh `versions.txt`.
- **Step 08:** run on erdos 2026-12-06, Result written; ten rows, no empty cells. Its table is pasted into the README from `locus_table.md`; re-paste after any re-run. `docs/gene_functions.tsv` is the one hand-written input: functions summarized from NCBI Gene (mouse GeneIDs from step 01's hits), fetched 2026-12-06.
- **README:** split 2026-12-06 into a short README (about 160 lines) and full pages in `docs/tutorial/`, `docs/challenges.md` and `docs/ai-use.md`, moved word for word.- **Next:** the group reviews the three sections; prepare the talk. (Steps 03 and 04 were re-run on 2026-12-06 with the fixed scripts; all their result files are in and match the README.)
