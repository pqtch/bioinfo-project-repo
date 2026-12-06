# data/

**`data/raw/` is read-only:** the input loci exactly as downloaded. Never edit, rename or overwrite them; derived files go to `results/`, written by a script. `.claude/hooks/guard_paths.sh` refuses agent edits here.

One FASTA file per locus, unaligned coding DNA, with the same species in every file. Headers are species names with underscores (`>Mus_musculus`); `OUTGROUP` and `FOCAL_TAXA` in `config.sh` must match them exactly. To run the pipeline for another group, replace these files with that group's loci (commit area `data`).
