# 08 — assemble the locus table

**Spec:** steps 2–5 each add a column to one locus table. **Script:** `scripts/08_locus_table.sh`. **Writes:** `results/08_locus_table/`.

**Reads:** `results/01_blast/gene_identifications.tsv`, `results/02_mafft/alignment_lengths.tsv`, `results/03_gene_trees/best_models.tsv` and `log_likelihoods.tsv`.

**Method.** Join the tables on `locus` (`join` on sorted files, or a few lines of Python) into `locus_table.tsv` and a Markdown copy `locus_table.md` for the README. Gene *function* is not produced by any step: it lives in one hand-written file, `docs/gene_functions.tsv` (`gene`, `function`, `source`), which this step joins in. That keeps every number generated and the only hand-written fact in one place.

**Columns.** locus · gene · function · alignment sites · best model (BIC) · log-likelihood.

**Caveats.** If a column is missing for a locus, the join drops the row silently: count rows in and out, and stop with an error when they differ.

**Check after the run.** One row per locus, no empty cells; the README's locus table is this file, pasted or linked.
