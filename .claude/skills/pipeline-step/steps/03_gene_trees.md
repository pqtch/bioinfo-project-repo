# 03 — one ML gene tree per locus with IQ-TREE

**Spec:** step 4. **Script:** `scripts/03_gene_trees.sh`. **Writes:** `results/03_gene_trees/`.

**Reads:** `results/02_mafft/*_aligned.fasta`; `THREADS`, `SEED`.

**Method (class 25).** For each alignment: `iqtree2 -s <aln> -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix results/03_gene_trees/<locus>`.

**Options to explain.** `-m MFP` (ModelFinder Plus: tests substitution models and picks the best by BIC); `-B 1000` (ultrafast bootstrap, 1000 replicates, the minimum IQ-TREE allows); `-bnni` (refines each bootstrap tree by NNI, reducing UFBoot's overestimation under model violation); `-T` (threads); `--seed` (same result on every run); `--prefix` (output names).

**Outputs.** Per locus: `<locus>.treefile` (the ML tree with UFBoot support), `<locus>.iqtree` (report), `<locus>.log`. Extracted by the script: `best_models.tsv` (`locus`, `model`) from `Best-fit model according to BIC:` in each `.iqtree`; `log_likelihoods.tsv` (`locus`, `logL`) from `BEST SCORE FOUND :` in each `.log`; the sum of the gene logLs into `sum_logL.txt` (step 04 compares against it).

**Caveats.** UFBoot support ≥ 95 is the usual threshold for a well-supported branch (not 70 as for standard bootstrap). Ten taxa per locus is a small tree: short or partial sequences give weakly supported or wrong gene trees (gene tree estimation error, which step 07 discusses). IQ-TREE treats `N` and gaps as missing data and warns about identical sequences.

**Check after the run.** One `.treefile` per locus; ten models and ten logLs in the tables; read the warnings in one `.log`.
