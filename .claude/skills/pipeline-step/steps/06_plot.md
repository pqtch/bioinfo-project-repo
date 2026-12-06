# 06 — plot both trees, rooted on the outgroup, with support

**Spec:** step 7. **Script:** `scripts/06_plot.sh` (calls a small Python script, `scripts/06_plot_trees.py`, if plotting needs one). **Writes:** `results/06_plot/`.

**Reads:** `results/04_concat/concat.treefile`, `results/05_astral/astral.nwk`; `OUTGROUP`.

**Method.** Root each tree on `OUTGROUP` (`gotree reroot outgroup -i <tree> "$OUTGROUP"`, as in class 25; the rooted trees go to `results/06_plot/*_rooted.nwk`), then draw each with its support values: Biopython's `Bio.Phylo` with matplotlib (class 25 installs both), saved as PNG and PDF. Label support clearly: UFBoot (0–100) on the concatenation tree, LPP (0–1) on the ASTRAL tree.

**Options to explain.** Why rooting matters for reading the tree but not for the ML or ASTRAL search (both infer unrooted trees); figure size and label size so all ten names are readable on a slide.

**Outputs.** `concat_rooted.nwk`, `astral_rooted.nwk`, `concat_tree.png/.pdf`, `astral_tree.png/.pdf`.

**Caveats.** Rooting on a single, distant outgroup (platypus) works only if the outgroup is placed correctly; partial outgroup sequences make that harder. Branch lengths mean different things in the two trees (substitutions per site vs coalescent units), so don't compare them by eye.

**Check after the run.** Open both figures: the outgroup is at the base, every support value is visible, and the focal taxa are easy to find.
