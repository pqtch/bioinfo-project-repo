# Step 03 — one ML gene tree per locus with IQ-TREE

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/03_gene_trees.sh`](../../scripts/03_gene_trees.sh) · **Writes:** `results/03_gene_trees/` · **Spec step:** 4

**Tool.** IQ-TREE infers maximum likelihood (ML) phylogenies: it searches for the tree and branch lengths that make the alignment most probable under a model of DNA substitution (Minh et al. 2020; Wong et al. 2025). Its ModelFinder first fits many substitution models to the alignment and picks the best one (Kalyaanamoorthy et al. 2017), and its ultrafast bootstrap (UFBoot) puts a support value on every branch far faster than the standard bootstrap (Hoang et al. 2018; see the [Bibliography](../../README.md#bibliography)).

**Why this tool.** The spec names IQ-TREE with ModelFinder and ultrafast bootstrap, and we used it in class (class 25). It chooses the model and builds the tree in one command, and the same program does the partitioned concatenation in step 04, so the gene trees and the concatenation tree come from the same likelihood code. RAxML-NG is the main alternative (see About).

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `-s` | the input alignment | each `results/02_mafft/<locus>_aligned.fasta` |
| `-m MFP` | ModelFinder Plus: fits substitution models (with base frequencies, invariant sites, gamma or FreeRate rate variation) and uses the best by BIC for the tree search | on; `-m TEST` would test fewer models, a named model (`-m GTR+G`) would skip the test |
| `-B 1000` | ultrafast bootstrap with this many replicates | 1000, the minimum IQ-TREE allows |
| `-bnni` | optimizes each bootstrap tree by nearest-neighbour interchange (NNI), which reduces UFBoot's overestimation of support when the model is violated | on |
| `-T` | CPU threads | `THREADS` from `config.sh` |
| `--seed` | random seed for the tree search and bootstrap | `SEED` from `config.sh`, so a re-run gives the same trees |
| `--prefix` | the name every output file starts with | `results/03_gene_trees/<locus>` |
| `-redo` | overwrite the outputs of an earlier run (IQ-TREE otherwise refuses) | on, so the script can be re-run |

We ran IQ-TREE 3.1.4; every option above works the same in IQ-TREE 2. The script finds IQ-TREE as `iqtree3`, `iqtree2` or `iqtree` (conda installs it under one of these names, depending on the version) and records the version in `results/03_gene_trees/versions.txt`.

**Caveats.**
- UFBoot values are not standard bootstrap values: a branch is usually called well supported at UFBoot ≥ 95, not ≥ 70.
- Each gene tree has only ten taxa and comes from one locus, so short or partial sequences (the treeshrew in every locus; the platypus in loci 53, 54 and 57; the elephant in locus 57) can give weakly supported or wrong branches. This gene tree estimation error carries into ASTRAL (step 05), which takes the gene trees as given; step 07 discusses it.
- IQ-TREE treats gaps and `N` as missing data, and warns about identical sequences and about sequences with many gaps. The script writes each distinct warning of each locus, with how often it appears, to `results/03_gene_trees/warnings.tsv`.
- IQ-TREE tests whether each sequence's base composition fits the alignment's average (a chi-square test). The models assume one composition for the whole tree, and 0 to 5 sequences per locus fail this test; the script copies each log's per-sequence table (percent gaps, test result, p-value) into `results/03_gene_trees/sequence_checks.tsv`; the treeshrew fails in loci 54, 55, 56 and 60. Composition bias can pull together unrelated sequences that happen to have similar composition.
- With short alignments IQ-TREE warns that the thread count is too high; this changes the speed, not the tree.
- The gene trees are unrooted; they are rooted on the outgroup only for plotting (step 06).
- The seed makes a run reproducible only with the same IQ-TREE version and the same number of threads, and with several threads not exactly. Our three re-runs, with the same seed and 4 threads, gave the same topology, model and log-likelihood (to two decimals) for every locus. Each time a few UFBoot values changed by 1 (loci 53, 58 and 60 in the first re-run; 53, 54 and 58 in the second; 54 and 58 in the third); in the second and third, none of them was at the node that joins the focal taxa. After the third re-run, steps 05 to 07 were re-run on its trees and gave the same results.
- The script takes each locus's best model from the `.iqtree` report and the log-likelihood of its ML tree from the `.log` into `results/03_gene_trees/best_models.tsv` and `log_likelihoods.tsv` (for the locus table), adds the log-likelihoods into `sum_logL.txt` (for step 04), and stops if any locus lacks either value or its per-sequence table.

**Command.**
```bash
"$IQTREE" -s "$file" -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix "$OUT/${locus}" -redo > /dev/null
```

**Result.** IQ-TREE 3.1.4 built a tree for all ten loci. ModelFinder chose nine different models for the ten loci (`results/03_gene_trees/best_models.tsv`). Only loci 51 and 52 share one, HKY+F+G4, and every model includes rate variation across sites (`+G4` gamma or `+R2` FreeRate), so the loci evolve differently enough to be fitted separately in step 04. Locus 59's model, GTR+I+G4, has no `+F` in its name, but its report shows base frequencies counted from the alignment, as with `+F`. The log-likelihoods run from −4,718.3 (locus 51, the shortest alignment) to −43,806.5 (locus 60, the longest) (`log_likelihoods.tsv`), and they sum to −239,249.49 (`sum_logL.txt`), which step 04 compares with the concatenation tree. The warnings (`warnings.tsv`) and per-sequence checks (`sequence_checks.tsv`):
- Locus 51's 106 warnings are all the same hint, that 4 threads are more than such a short alignment needs. This affects speed, not the tree. We keep `-T` fixed rather than use `-T AUTO` because the seed only reproduces a run with the same number of threads.
- Loci 53, 54 and 57 warn that a sequence is more than 50% gaps: the platypus in all three (70%, 81% and 91%) and also the elephant in locus 57 (53%), the partial sequences known from the data.
- In locus 54 the NNI tree search needed an unusually large number of steps to converge (five warnings), a sign that its likelihood surface is flat and its tree less certain.
