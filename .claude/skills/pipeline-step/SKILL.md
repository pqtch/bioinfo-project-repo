---
name: pipeline-step
description: Write, rewrite or document one step of this repo's phylogenomics pipeline — its numbered script in scripts/ and its README tutorial section — to the group's script standard. Use when asked to write or fix any step (BLAST, MAFFT alignment, IQ-TREE gene trees, partitioned concatenation, ASTRAL, plotting, tree comparison, locus table), to renumber or generalize a script, or to write a README step section.
---

# pipeline-step — one step, written the same way every time

A step is five things that move together: **a script** `scripts/NN_<step>.sh`, **its output folder** `results/NN_<step>/`, **its full tutorial page** `docs/tutorial/NN_<step>.md`, **its short README entry**, and **its instruction file** in [steps/](steps/). You write and commit the script, the page and the entry; a group member checks your commits, pushes, and runs the script on erdos.

## The steps
| NN | Step | Spec step | Instructions |
|---|---|---|---|
| 01 | identify loci with BLAST | 2 | [steps/01_blast.md](steps/01_blast.md) |
| 02 | align with MAFFT | 3 | [steps/02_mafft.md](steps/02_mafft.md) |
| 03 | ML gene trees with IQ-TREE | 4 | [steps/03_gene_trees.md](steps/03_gene_trees.md) |
| 04 | partitioned concatenation with IQ-TREE | 5 | [steps/04_concat.md](steps/04_concat.md) |
| 05 | species tree with ASTRAL | 6 | [steps/05_astral.md](steps/05_astral.md) |
| 06 | plot the rooted trees | 7 | [steps/06_plot.md](steps/06_plot.md) |
| 07 | compare trees: RF distance and the focal-taxa vote | 8 | [steps/07_compare.md](steps/07_compare.md) |
| 08 | assemble the locus table | 2–5 | [steps/08_locus_table.md](steps/08_locus_table.md) |

Spec step 1 (download the data) has no script: `docs/tutorial/data.md` describes the files in `data/raw/` and how to get them, and the README summarizes it.

## How to write a step
1. Read the step's instruction file, then the spec step it names in `docs/assignment.md`, then `config.sh`.
2. Read [script-standard.md](script-standard.md) and start from [template.sh](template.sh). Write `scripts/NN_<step>.sh`.
3. Check it without running it: `bash -n scripts/NN_<step>.sh`. You may not run the pipeline tools or scripts here (`guard_tools.sh`); a group member runs them on erdos.
4. Write the step's full page and its README entry from [readme-section.md](readme-section.md). Copy the commands from the script exactly: `.githooks/pre-commit` checks both.
5. Commit the script, its page and its README entry together, `step NN: <what changed>` (`.claude/rules/commit.md`). Never push. Tell the group member what to check before pushing and after the run (the instruction file's "Check after the run").
