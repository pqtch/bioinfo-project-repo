# Script standard

Built from Jose Barba's class tutorials (`fordham_bioinformatics`, classes 17, 18 and 25), keeping their style and fixing what broke when we ran them. Start from [template.sh](template.sh).

## Kept from the class tutorials
- `#!/bin/bash`, then a `#####` banner with the step title and who wrote it.
- A `#####` section banner for each tool or stage.
- **A `### lowercase comment` above every command**, saying what it does; a flag that isn't obvious gets its own comment line.
- A loop over the loci, not ten copied commands.
- An inspect step after each output (`ls | wc -l`, `grep -c '^>'`, `head`), so the person running it sees it worked.
- Every number the README reports is pulled out by the script into a file (`grep … | tee results/NN_<step>/<name>.txt`), never copied by hand.

## Fixed (each one broke a class tutorial for us)
- **Runs top to bottom** with `bash scripts/NN_<step>.sh`; no "run one section at a time".
- **No `ssh` line, no `username` placeholders, no private paths** (`/u/erdos/[uname]/...`). The person running it is already on erdos.
- **Repo-relative paths:** the script `cd`s to the repo root first; nothing hardcodes `$HOME/bioinfo-project-repo`.
- **Generic:** reads `config.sh`; loops over `"$DATA_DIR"/*.fasta` or the previous step's outputs; no locus numbers, species or group names written in.
- **`set -euo pipefail`**, so a failed command stops the run instead of feeding an empty file to the next step.
- **Software in the header:** the tool, the version it was tested with, and the `conda install` line.
- **Writes only to `results/NN_<step>/`**; reads only `data/raw/`, `config.sh` and earlier steps' `results/`.
- **Warnings and errors go into a table,** not just onto the screen: each distinct `WARNING`/error line of the tool's log with its count, in `results/NN_<step>/warnings.tsv` (`locus`, `count`, `warning`, or `count`, `warning` for a single run), plus any per-sequence checks the tool prints. The README's Result cites these files, so nobody has to read the logs by hand. Stop the script (`exit 1`) when an expected value is missing, rather than writing an empty field.
- **Safe to re-run:** `mkdir -p`, overwrite its own outputs, and skip slow one-time setup (a BLAST database) when it already exists.
- **No trailing `\\`** at the end of a block (it leaves the shell waiting at a `>` prompt).

## Names
- Script: `scripts/NN_<step>.sh`, two-digit run order, lowercase, underscores (`03_gene_trees.sh`).
- Outputs: `results/NN_<step>/<locus>_<what>.<ext>`, where `<locus>` is the input file's name without `.fasta`.
- Tables: TSV with a header row.
