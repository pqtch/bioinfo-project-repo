# Step 06 — root both trees on the outgroup and plot them with their support

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/06_plot.sh`](../../scripts/06_plot.sh), which calls [`scripts/06_plot_trees.py`](../../scripts/06_plot_trees.py) · **Writes:** `results/06_plot/` · **Spec step:** 7

**Tool.** gotree is a command-line toolkit for manipulating phylogenetic trees (Lemoine and Gascuel 2021); its `reroot outgroup` command places the root of a tree on the branch leading to the outgroup. Bio.Phylo, Biopython's tree module (Cock et al. 2009; Talevich et al. 2012), reads the rooted Newick tree and draws it with matplotlib (Hunter 2007; see the [Bibliography](../../README.md#bibliography)). A short Python script, `scripts/06_plot_trees.py`, does the drawing, so the figure's options are in a file rather than typed into an interactive session.

**Why this tool.** We used gotree for rooting and Biopython with matplotlib for plotting in class (class 25), and all three are in the conda environment. A script makes the figures reproducible, unlike FigTree, which is clicked through by hand; ggtree in R is the main alternative.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `gotree reroot outgroup -i` | the tree to root; the outgroup's name follows as an argument, and the rooted tree goes to the screen (redirected to a file) | each tree, rooted on `OUTGROUP` from `config.sh` (the platypus) |
| `--support` (our script) | what the branch labels are: UFBoot, written as whole numbers (0–100), or the LPP, with two decimals (0–1) | `ufboot` for the concatenation tree, `lpp` for the ASTRAL tree |
| `--focal` (our script) | taxa whose names are drawn in colour | `FOCAL_TAXA` from `config.sh` (treeshrew, orangutan, mouse) |
| `--cladogram` (our script) | draws every branch one unit long instead of to scale | on for both support figures: the ASTRAL tree has no terminal branch lengths, and the concatenation tree's internal branches (0.003–0.012 substitutions per site, except the one leading to the placentals) are too short to hold a label at scale. Both figures then have the same layout, so they can be compared side by side |
| `--no-support` (our script) | draws no support values | on for a third figure, `concat_tree_lengths`, which shows the concatenation tree's branch lengths to scale |
| `Phylo.draw(..., show_confidence=False, label_func=, label_colors=)` | Bio.Phylo's drawing function. By default (`show_confidence=True`) it writes each support value in the middle of its branch, on the line; `label_func` and `label_colors` give each tip's name and its colour | off, so the script writes each support value itself, just right of its node on a white box; names with spaces, red for the focal taxa |
| figure size | 9 inches wide, 0.5 inch per taxon plus room for the title, font size 12 | readable on a slide with ten taxa; saved as PNG (300 dpi) and PDF |

**Caveats.**
- Both trees were inferred unrooted (IQ-TREE and ASTRAL both work on unrooted trees). Rooting changes how a tree is read (which group branched off first), not its topology or support. It is right only if the outgroup really is outside all other taxa; the platypus, a monotreme, is, but its sequences are partial in loci 53, 54 and 57 and very long-branched, which makes its placement within a gene tree less certain.
- After rooting, the root's two branches are one branch of the unrooted tree split in two, so only one of them can carry that branch's support; a support value next to the root means less than one inside the tree.
- In the two support figures branch lengths mean nothing: they are cladograms. The concatenation tree's lengths, in substitutions per site, are in `concat_tree_lengths`; ASTRAL's internal lengths, in coalescent units, are in `astral.nwk` (step 05). Compare the trees' shapes and support, not their lengths.
- UFBoot (0–100, well supported at ≥ 95) and LPP (0–1, often read as well supported at ≥ 0.95) are different measures; the title of each figure says which one it shows.
- The Python script stops unless the root's two children are the outgroup and the rest of the tree, so a tree that gotree failed to root is not drawn. It writes each clade's support (the clade named by its taxa) to `<tree>_supports.tsv`.

**Command.**
```bash
gotree reroot outgroup -i results/04_concat/concat.treefile "$OUTGROUP" > "$OUT/concat_rooted.nwk"
gotree reroot outgroup -i results/05_astral/astral.nwk "$OUTGROUP" > "$OUT/astral_rooted.nwk"
python3 scripts/06_plot_trees.py --tree "$OUT/concat_rooted.nwk" --out "$OUT/concat_tree" --title "Partitioned concatenation ML tree (IQ-TREE)" --support ufboot --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --cladogram
python3 scripts/06_plot_trees.py --tree "$OUT/astral_rooted.nwk" --out "$OUT/astral_tree" --title "ASTRAL species tree" --support lpp --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --cladogram
python3 scripts/06_plot_trees.py --tree "$OUT/concat_rooted.nwk" --out "$OUT/concat_tree_lengths" --title "Partitioned concatenation ML tree (IQ-TREE)" --support ufboot --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --no-support
```

**Result.** Both trees rooted on the platypus and drew (`results/06_plot/concat_tree.png` and `astral_tree.png` with support, `concat_tree_lengths.png` to scale, each with a PDF), and each clade's support is in `concat_tree_supports.tsv` and `astral_tree_supports.tsv`. The two tables list the same seven clades, so the rooted trees have the same topology; step 07 confirms this with the RF distance. Read from the root:

- The opossum branches off after the platypus, then the armadillo, then the elephant; the remaining six species form Boreoeutheria (UFBoot 100, LPP 1.00). The armadillo branching off alone, instead of joining the elephant as Atlantogenata, is weakly supported in both trees (UFBoot 72, LPP 0.45).
- Within Boreoeutheria, bat, dog and dolphin form one clade (100, 1.00), in which dog + dolphin is weak (52, 0.68).
- Mouse, orangutan and treeshrew form a clade (100, 1.00), in which treeshrew + orangutan is the weakest branch of either tree (58, 0.42).

So the trees agree on every branch, and both are uncertain at the same three places, the focal one among them. The concatenation tree's branch lengths (`concat_tree_lengths.png`) also show the long branches of the opossum and the mouse, and the short internal branches around the focal clade, the pattern under which a single locus has little signal to resolve the order of splits.

The first figures were hard to read. Bio.Phylo wrote each support value in the middle of its branch, crossed by the tree's lines. The script's own labels beside each node then doubled them, until `show_confidence=False` turned Bio.Phylo's copy off. Even then, the concatenation tree's internal branches were too short at scale for the labels to stay apart, so both support figures are drawn as cladograms and the branch lengths have their own figure.

**Further references for this step.**
- Talevich E, Invergo BM, Cock PJA, Chapman BA. 2012. Bio.Phylo: a unified toolkit for processing, analyzing and visualizing phylogenetic trees in Biopython. *BMC Bioinformatics* 13: 209. https://doi.org/10.1186/1471-2105-13-209
