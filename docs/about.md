# About

*The full About section; the [README](../README.md#about) has its summary.*

**Research goal.** Where does the treeshrew (*Tupaia belangeri*) belong: closest to the primates (here the orangutan, *Pongo abelii*), closest to the rodents (the mouse, *Mus musculus*), or outside both? And do the two standard ways of building a species tree from many genes, a concatenated maximum likelihood (ML) tree and a coalescent species tree from ASTRAL, give the same answer? We use ten coding loci from the OrthoMaM database, each with the same ten mammals, and root every tree on the platypus (*Ornithorhynchus anatinus*). With one primate, one rodent and one treeshrew there are three possible arrangements, so every tree, and every gene tree, can be asked which one it supports (step 07).

**Why this approach.** The spec fixes the pipeline: identify the loci (BLAST), align them (MAFFT), infer an ML tree per locus (IQ-TREE with ModelFinder and ultrafast bootstrap), a partitioned concatenation tree (IQ-TREE) and an ASTRAL species tree, plot both rooted, and compare them. The two species-tree methods answer the question in different ways:
- **Concatenation** pools all 55,286 sites into one tree, so long loci weigh more, and it assumes every locus shares one history.
- **ASTRAL** gives each gene tree one vote and allows the genes to disagree, as incomplete lineage sorting makes them do.

Comparing the two, and looking at the gene trees' own votes, separates "the methods agree because the data are clear" from "the methods agree although the data are not".

Each step is one script that reads `config.sh` and loops over whatever loci are in `data/raw/`, so another group can run the same pipeline on its own loci. A group member ran every script on erdos; the README's numbers are read from the files the scripts wrote.

**Alternatives.**
- **Identification:** BLAST against the whole NCBI nucleotide database instead of one genome's coding sequences (step 01 explains the choice).
- **Alignment:** a codon-aware aligner (MACSE, or translating, aligning as protein and back-translating), which keeps reading frames intact (step 02).
- **Gene trees:** RAxML-NG instead of IQ-TREE; codon or amino-acid models instead of nucleotide models.
- **Concatenation:** merging similar partitions (`-m MFP+MERGE`), or giving each partition its own branch lengths (`-Q`; step 04).
- **Species tree:**
  - collapsing poorly supported gene-tree branches before ASTRAL (step 05);
  - a version of ASTRAL that weights gene trees by their support;
  - SVDquartets, which works from site patterns rather than gene trees;
  - a Bayesian coalescent method (*BEAST/StarBEAST) that estimates gene trees and species tree together, too slow to be practical here.
- **Plotting:** FigTree, which is clicked through by hand rather than scripted; ggtree in R.

**Alternatives we tested and rejected.**
- MAFFT's `--auto`. It aligned our loci with three different strategies depending on their size, so we force L-INS-i on every locus (step 02).
- IQ-TREE's `-T AUTO`. The seed reproduces a run only with a fixed number of threads (step 03).
- Drawing the concatenation tree to scale with its support values. The internal branches are too short to label, so both support figures are cladograms and the branch lengths have their own figure (step 06).
