# 05 — species tree under the multispecies coalescent with ASTRAL

**Spec:** step 6. **Script:** `scripts/05_astral.sh`. **Writes:** `results/05_astral/`.

**Reads:** `results/03_gene_trees/*.treefile`.

**Method (class 25).** `cat` the gene trees into `results/05_astral/gene_trees.nwk` (one tree per line), then `astral -i results/05_astral/gene_trees.nwk -o results/05_astral/astral.nwk 2> results/05_astral/astral.log`. The bioconda package `astral-tree` (ASTRAL-III) provides the `astral` command.

**Options to explain.** Default output support is the local posterior probability (LPP, 0–1); `-t 2` writes full annotations (quartet support for each of the three arrangements at every node, which speaks directly to the focal-taxa question); collapsing gene-tree branches with low UFBoot (e.g. < 10) before ASTRAL is a known way to reduce gene tree error (an alternative to name, not required).

**Outputs.** `gene_trees.nwk`, `astral.nwk`, `astral.log` (holds the normalized quartet score).

**Caveats.** With ten gene trees, ASTRAL has little to work with: LPP values will be modest, and one bad gene tree weighs a tenth of the evidence. ASTRAL branch lengths are in coalescent units, and terminal branches have none. ASTRAL takes the gene trees as correct; it does not see their support.

**Check after the run.** `astral.nwk` has every taxon; read the quartet score in the log.
