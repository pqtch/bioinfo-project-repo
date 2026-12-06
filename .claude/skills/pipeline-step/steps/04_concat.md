# 04 — one partitioned concatenation tree with IQ-TREE

**Spec:** step 5. **Script:** `scripts/04_concat.sh`. **Writes:** `results/04_concat/`.

**Reads:** `results/02_mafft/*_aligned.fasta`; `results/03_gene_trees/sum_logL.txt`; `THREADS`, `SEED`.

**Method (class 25).** Copy the alignments, and only them, into `results/04_concat/alignments/`, then `iqtree2 -p results/04_concat/alignments/ -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix results/04_concat/concat`. `-p <folder>` makes each file a partition.

**Options to explain.** `-p` (partitions share one topology, with proportional branch lengths) vs `-q` (identical branch lengths) vs `-Q` (separate branch lengths per partition); `-m MFP` picks a model per partition; `-m MFP+MERGE` would also merge similar partitions, but the spec asks for the best model per locus, so don't merge.

**Outputs.** `concat.treefile`, `concat.iqtree`, `concat.best_scheme.nex` (the model per partition). Extracted by the script: `logL_comparison.tsv` with the concatenation logL (`BEST SCORE FOUND :` in `concat.log`), the sum of the gene-tree logLs, and their difference.

**Caveats.** The sum of the gene logLs should be slightly **higher** (less negative) than the concatenation logL, because concatenation forces every locus onto one tree (spec step 5). If it is lower, something is wrong (different alignments, or a failed search). Concatenation assumes one history for all loci, which incomplete lineage sorting violates; that is why ASTRAL is step 05.

**Check after the run.** The difference has the expected sign; models in `best_scheme.nex` match step 03's.
