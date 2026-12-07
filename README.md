# bioinfo-project-repo

A reproducible phylogenomics pipeline for ten OrthoMaM loci from ten mammals (CISC 4020, Fordham, Fall 2026, group 6). Each step is one script in [`scripts/`](scripts/), run in numbered order; each writes to its own folder in `results/`. Settings a group changes (data folder, outgroup, focal taxa, BLAST reference, threads) are in [`config.sh`](config.sh).

## About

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

## Step-by-step

### Setup — get the repository and a conda environment

All steps run on erdos. Clone the repository there:

```console
git clone <this repository>
cd bioinfo-project-repo
```

**Create the environment (once).** conda installs each tool together with the libraries it needs, in an environment separate from the rest of the system, so every group member runs the same software. This creates one environment, `bioinformatics`, with the tools for steps 01–02. Later steps add their own tools, listed in each script's header.

```console
conda create -n bioinformatics -c conda-forge -c bioconda blast ncbi-datasets-cli unzip mafft
```

| Option | What it does |
|---|---|
| `-n bioinformatics` | the environment's name; every script's header says to activate this one |
| `-c conda-forge -c bioconda` | the channels (package sources) to search; the first one listed has priority. Bioconda's own instructions put conda-forge first, because bioconda's tools are built against conda-forge's libraries |
| `blast` | BLAST+: `blastn` and `makeblastdb` (step 01) |
| `ncbi-datasets-cli` | `datasets`, which downloads the BLAST reference (step 01) |
| `unzip` | unpacks the reference download (step 01) |
| `mafft` | the aligner (step 02) |

**Activate it (every new erdos session),** before running any script:

```console
conda activate bioinformatics
```

Check that the tools are found: `blastn -version`, `datasets --version`, `mafft --version`. Each script also writes the versions it ran with to `results/NN_<step>/versions.txt`.

**Caveat.** If `conda activate` reports that the shell is not initialized, run `conda init bash` once, then log out of erdos and back in.

### Step 01 — identify the loci with BLAST

**Script:** [`scripts/01_blast.sh`](scripts/01_blast.sh) · **Writes:** `results/01_blast/` · **Spec step:** 2

**Tool.** BLAST (Basic Local Alignment Search Tool) finds stretches of a query sequence that match sequences in a database, and scores each match by its identity, length and e-value (the number of matches that good expected by chance). `blastn` compares DNA with DNA. `makeblastdb` turns a FASTA file into a database that BLAST can search, and the NCBI Datasets command-line tool downloads the reference sequences (Camacho et al. 2009; O'Leary et al. 2024; see Bibliography).

**Why this tool.** The spec names BLAST. We search a local database of one well-annotated genome's coding sequences (mouse, GRCm39, `BLAST_REF_ACCESSION` in `config.sh`) instead of the whole NCBI nucleotide database. Every reference sequence's header names its gene (`[gene=Paqr5]`), so the gene can be read straight from the hit, and the search runs on erdos without sending queries to NCBI.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `datasets download genome accession … --include cds` | downloads one genome assembly; `--include cds` fetches only its coding sequences | the accession in `config.sh` |
| `makeblastdb -dbtype nucl` | builds a nucleotide (not protein) database | `nucl`: our loci are DNA |
| `makeblastdb -parse_seqids` | keeps each sequence's ID so hits report it | on |
| `blastn -task` | search mode: `megablast` (default; fast, for near-identical sequences), `dc-megablast`, or `blastn` (short words, sensitive) | `blastn`, because most species differ from mouse by 10–30% |
| `-evalue` | drops hits more likely than this to occur by chance | `1e-10` |
| `-max_target_seqs` | the most database sequences kept per query | `5`; we use only the best |
| `-outfmt "6 …"` | tabular output, one row per hit, with the columns named | `qseqid sseqid pident length evalue bitscore stitle` |
| `-num_threads` | CPU threads | `THREADS` from `config.sh` |

**Caveats.**
- A single reference names each locus by its **mouse ortholog**. Close paralogs (for example `Cacna1e` and `Cacna1f`) can score almost as well, so the script reports every species' best hit and how many species agree on the gene, not only the name. In our data the opossum's best hit in locus 56 is *Cacna1c*, a related calcium-channel gene, while the other nine species hit *Cacna1f*.
- `-max_target_seqs` is not a "best N" filter: BLAST applies it during the search, so it can drop a better hit (Shah et al. 2019). We keep five and read the first row (the best e-value), which is enough to name the gene.
- BLAST names the gene, not its function. Each gene's function in the locus table comes from NCBI Gene, cited in `docs/gene_functions.tsv` (step 08).
- A hit can cover only part of a sequence: BLAST reports separate matching stretches (HSPs), and the first row is the best one. So `pident` and `length` describe that stretch, not the whole sequence (in locus 54 the orangutan's best hit covers 761 of its 3,645 bases).
- The mouse sequence in a locus need not match its own reference exactly. OrthoMaM's mouse *Map3k19* (locus 54) matches the GRCm39 coding sequence at 93.9%, so it is probably a different gene model or isoform; we have not checked which. This does not change the gene's name.
- The database (several hundred MB) is built once, in `BLAST_DB_DIR` outside the repository. The script skips the download and the build when they already exist.

**Command.**
```bash
datasets download genome accession "$BLAST_REF_ACCESSION" --include cds --filename "$REF_DIR/cds.zip"
unzip -o "$REF_DIR/cds.zip" -d "$REF_DIR"
makeblastdb -in "$CDS" -dbtype nucl -parse_seqids -out "$DB"
blastn -task blastn -query "$file" -db "$DB" -evalue 1e-10 -max_target_seqs 5 -num_threads "$THREADS" -outfmt "6 qseqid sseqid pident length evalue bitscore stitle" > "$OUT/${locus}_blast.tsv"
```
The script then writes two tables. `results/01_blast/species_best_hits.tsv` has one row per locus and species: the gene of that species' best hit, with its `pident`, `length`, `evalue` and `bitscore` (gene `none` if the species has no hit). `results/01_blast/gene_identifications.tsv` gives each locus the gene most of its species hit best: `locus`, `gene`, `species_agreeing` (e.g. `10/10`) and `other_genes` (each species that disagrees, as `species:gene`, or `-`).

**Result.** Every locus was identified with e-values of 0 or below 1e-100, and in nine of the ten loci all ten species hit the same mouse gene. In locus 56 nine species hit *Cacna1f* and the opossum hit *Cacna1c* (see Caveats), so the locus is *Cacna1f*. The gene of each locus is in `results/01_blast/gene_identifications.tsv`, and each species' best hit is in `results/01_blast/species_best_hits.tsv`. The genes agree with an earlier run of the same search made with the first version of this script. Each gene's function, for the locus table, comes from NCBI Gene (step 08).

### Step 02 — align each locus with MAFFT

**Script:** [`scripts/02_mafft.sh`](scripts/02_mafft.sh) · **Writes:** `results/02_mafft/` · **Spec step:** 3

**Tool.** MAFFT builds a multiple sequence alignment: it inserts gaps so that homologous positions of all sequences line up in the same column. Its fast strategies (FFT-NS-2, FFT-NS-i) find matching regions quickly with a fast Fourier transform and then build a progressive alignment, which FFT-NS-i refines over several rounds. Its accurate strategy (L-INS-i) refines the alignment iteratively using local pairwise alignments of every pair of sequences (Katoh & Standley 2013; see Bibliography).

**Why this tool.** The spec names MAFFT, and we used it in class (class 25). It is accurate for a few sequences thousands of sites long. We force its most accurate strategy, L-INS-i, on every locus so all ten are aligned the same way; with ten sequences per locus the extra run time is affordable. A codon-aware aligner is the alternative (see About).

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `--localpair --maxiterate 1000` | L-INS-i: local pairwise alignments of every pair of sequences, then up to 1000 rounds of iterative refinement; the most accurate strategy, and slow | on, for every locus; the script records the strategy MAFFT reports in `results/02_mafft/strategies.tsv` |
| `--auto` | MAFFT picks a strategy from the data size: L-INS-i for small data, FFT-NS-i or FFT-NS-2 for larger | not used: on our data it chose L-INS-i for the three shortest loci, FFT-NS-i for six and FFT-NS-2 for the longest, so the loci would be aligned by different methods |
| `--globalpair --maxiterate 1000` | G-INS-i, for sequences that align along their whole length | not used |
| `--thread` | CPU threads | `THREADS` from `config.sh` |

**Caveats.**
- MAFFT aligns coding DNA as plain nucleotides, so a gap whose length is not a multiple of 3 can break the reading frame. A codon-aware aligner (MACSE, or translate, align as protein and back-translate) avoids this.
- Short or partial sequences become long runs of gaps at the ends. In our loci the treeshrew is shorter than mouse and orangutan in all ten loci, the platypus is partial in loci 53, 54 and 57, and the elephant is about half-length in locus 57. Gaps count as missing data in IQ-TREE (step 03), but long gap runs leave a sequence with little information for its position in the tree.
- Dog in locus 60 has a length that is not divisible by 3, so its reading frame is broken somewhere in the input already.
- A few loci contain `N` (unknown base); MAFFT aligns it as an ordinary character.
- The script stops if the sequences in an alignment differ in length. It writes each alignment's length (the number of sites, for the locus table) to `results/02_mafft/alignment_lengths.tsv`.

**Command.**
```bash
mafft --localpair --maxiterate 1000 --thread "$THREADS" "$file" > "$OUT/${locus}_aligned.fasta" 2> "$OUT/${locus}_mafft.log"
```

**Result.** MAFFT reported L-INS-i for all ten loci (`results/02_mafft/strategies.tsv`), and every alignment holds all ten species. The alignments range from about 1,000 to 10,600 sites; each locus's length is in `results/02_mafft/alignment_lengths.tsv`. Compared with an earlier run using `--auto`, seven loci came out the same length and three (loci 55, 56 and 58, all aligned with FFT-NS-i under `--auto`) came out shorter, by 64, 1 and 1 sites.

### Step 03 — one ML gene tree per locus with IQ-TREE

**Script:** [`scripts/03_gene_trees.sh`](scripts/03_gene_trees.sh) · **Writes:** `results/03_gene_trees/` · **Spec step:** 4

**Tool.** IQ-TREE infers maximum likelihood (ML) phylogenies: it searches for the tree and branch lengths that make the alignment most probable under a model of DNA substitution (Minh et al. 2020; Wong et al. 2025). Its ModelFinder first fits many substitution models to the alignment and picks the best one (Kalyaanamoorthy et al. 2017), and its ultrafast bootstrap (UFBoot) puts a support value on every branch far faster than the standard bootstrap (Hoang et al. 2018; see Bibliography).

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

### Step 04 — one partitioned concatenation tree with IQ-TREE

**Script:** [`scripts/04_concat.sh`](scripts/04_concat.sh) · **Writes:** `results/04_concat/` · **Spec step:** 5

**Tool.** IQ-TREE again (Minh et al. 2020; Wong et al. 2025), now on all ten alignments at once. In a partitioned analysis each locus keeps its own substitution model, but all loci share one tree topology (Chernomor et al. 2016). ModelFinder picks the model of each partition and UFBoot puts support values on the branches, as in step 03.

**Why this tool.** The spec asks for a partitioned concatenation with IQ-TREE's `-p` and a folder of alignments. The same program built the gene trees in step 03, so the two kinds of log-likelihood can be compared. Concatenation pools the signal of all loci into one tree; ASTRAL (step 05) is the alternative that lets the loci have different histories.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `-p` | partitions share one topology; each has its own model and its own evolutionary rate, so its branch lengths are the shared ones scaled up or down | the folder `results/04_concat/alignments/`, one partition per file |
| `-q` | partitions share one topology and identical branch lengths | not used: our loci evolve at different rates |
| `-Q` | each partition has its own branch lengths | not used: many more parameters, and the spec names `-p` |
| `-m MFP` | ModelFinder picks the best model for each partition by BIC | on, so each locus gets its best model as the spec asks |
| `-m MFP+MERGE` | also merges partitions whose models are similar | not used: the spec asks for the best model per locus |
| `-B 1000`, `-bnni` | ultrafast bootstrap with 1000 replicates, each bootstrap tree refined by NNI | as in step 03 |
| `-T`, `--seed` | CPU threads and random seed | `THREADS` and `SEED` from `config.sh` |
| `--prefix`, `-redo` | output names, and overwriting an earlier run | `results/04_concat/concat`, on |

**Caveats.**
- `-p` reads every file in the folder as a partition, so the script empties the folder and copies in only the alignments from step 02. The taxon names must be the same in every alignment.
- The sum of the gene-tree log-likelihoods (step 03) should be slightly higher (less negative) than the concatenation log-likelihood: the concatenation forces all loci onto one tree, while each gene tree is free to fit its own locus. If the sum is lower, the inputs differ from step 03's or a search failed, and the script warns.
- Concatenation assumes all loci share one history. Incomplete lineage sorting breaks that assumption, and concatenation can then give a wrong tree with high support. That is why we also build an ASTRAL tree (step 05).
- UFBoot on thousands of concatenated sites tends to give high support. That measures how consistent the sites are, not whether the loci agree; step 07 asks how many gene trees support each arrangement.
- The script writes the concatenation logL, the gene-tree sum and their difference to `results/04_concat/logL_comparison.tsv`, and IQ-TREE's warnings to `warnings.tsv`. It also writes each partition's model next to step 03's model for the same locus to `models_compared.tsv`. ModelFinder fits each partition on the shared tree rather than on its own gene tree, so a model can differ from step 03's. The script stops if it cannot read a partition's model from `concat.best_scheme.nex`. To force step 03's models instead, give IQ-TREE a NEXUS partition file that names each locus's model; we let ModelFinder choose, as the spec's example does.

**Command.**
```bash
rm -rf "$OUT/alignments"
mkdir -p "$OUT/alignments"
cp results/02_mafft/*_aligned.fasta "$OUT/alignments/"
"$IQTREE" -p "$OUT/alignments" -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix "$OUT/concat" -redo > /dev/null
```

**Result.** The concatenation tree has a log-likelihood of −239,906.28. The ten gene trees sum to −239,249.49, which is higher by 656.79 log-likelihood units (`results/04_concat/logL_comparison.tsv`). A re-run with the same seed and threads gave the same topology and support values, and a log-likelihood 0.01 higher. This is the expected sign and size: the two are close, and the sum is higher because each gene tree may fit its own locus. ModelFinder chose the same model as step 03 for six loci and a different one for four (`models_compared.tsv`):
- locus 55: GTR+F+I+G4 in step 03, GTR+F+I+R2 here
- locus 58: GTR+F+I+R2 in step 03, GTR+F+R3 here
- locus 59: GTR+I+G4 in step 03, SYM+I+G4 here
- locus 60: TIM3+F+I+R2 in step 03, TIM2+F+R3 here

All four are close variants. Loci 55 and 58 keep the GTR rate matrix and change only how rates vary across sites. Locus 59 keeps everything but the base frequencies (SYM is GTR with equal frequencies). Locus 60 swaps TIM3 for TIM2, which has as many parameters but ties a different pair of rates together, and changes its rate variation. The only warnings (`warnings.tsv`) are the three loci whose sequences are more than 50% gaps, as in step 03.

In the concatenation tree (`concat.treefile`) the treeshrew groups with the orangutan, with UFBoot 58, below the 95 threshold. The clade of treeshrew, orangutan and mouse has UFBoot 100. So the concatenation puts the three focal taxa together with confidence, but does not resolve which two are closest. Steps 05 and 07 ask whether the gene trees and ASTRAL agree.

### Step 05 — a species tree under the multispecies coalescent with ASTRAL

**Script:** [`scripts/05_astral.sh`](scripts/05_astral.sh) · **Writes:** `results/05_astral/` · **Spec step:** 6

**Tool.** ASTRAL-III estimates a species tree from a set of unrooted gene trees (Zhang et al. 2018). It breaks every gene tree into quartets (the unrooted tree of each set of four taxa) and finds the species tree that agrees with the most gene-tree quartets. Under the multispecies coalescent the most common arrangement of each quartet is the species tree's, so ASTRAL stays consistent when incomplete lineage sorting makes gene trees disagree. Each branch gets a local posterior probability (LPP), computed from how often the gene trees show its arrangement rather than the two alternatives (Sayyari and Mirarab 2016; see Bibliography).

**Why this tool.** The spec names ASTRAL, and we used it in class (class 25). It needs only the gene trees from step 03, and its quartet counts speak to the research question: at the branch that joins two of the focal taxa it reports what share of the gene-tree quartets supports each of the three arrangements. Concatenation (step 04) pools the sites into one tree; ASTRAL lets each locus have its own history.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `-i` | the gene trees, one Newick tree per line | `results/05_astral/gene_trees.nwk`, the `.treefile`s of step 03 joined with `cat` |
| `-o` | the output species tree | `astral.nwk` |
| `-t` | what to write on each branch. By default the LPP (0–1); `-t 2` writes full annotations: `q1`, `q2`, `q3` (the share of quartets supporting the tree's arrangement and the two alternatives), `pp1`, `pp2`, `pp3` (their posterior probabilities) and `EN` (the effective number of gene trees) | default for `astral.nwk`, which step 06 plots; `-t 2` for `astral_annotated.nwk`, which shows the quartet support of the focal-taxa branch |
| `-q` | scores a given tree against the gene trees instead of searching: its quartet score, with ASTRAL branch lengths and LPP on its branches | the concatenation tree of step 04, so both trees are measured against the same gene trees |
| collapsing weak branches | gene-tree branches with low support (e.g. UFBoot < 10) can be collapsed into polytomies before ASTRAL, which reduces the effect of gene-tree error (Zhang et al. 2018); ASTRAL has no flag for it, it is done to the input trees | not used: the spec asks for the ML gene trees as they are |

The script records the ASTRAL version from its log in `results/05_astral/versions.txt`.

**Caveats.**
- Ten gene trees are little evidence: each is a tenth of it, so LPP values will be modest and one wrong gene tree can move a weak branch.
- ASTRAL takes the gene trees as correct and ignores their UFBoot support. A poorly supported gene tree (short treeshrew sequences, partial platypus and elephant; step 03) counts as much as a well-supported one. This gene tree estimation error is discussed in step 07.
- Branch lengths are in coalescent units (short means much discordance among gene trees), not substitutions per site as in the concatenation tree. Terminal branches have no length, because one sequence per species says nothing about them.
- The species tree is unrooted; ASTRAL writes it starting from an arbitrary taxon. Step 06 roots it on the outgroup.
- The script stops unless the species tree has exactly the taxa of the gene trees, and unless each log gives a normalized quartet score (the share of all gene-tree quartets that the tree agrees with). It writes both trees' scores to `quartet_scores.tsv` and ASTRAL's warnings to `warnings.tsv`. ASTRAL's main warning does not contain the word "warning": it reads "You may want to ignore posterior probabilities … of the following branch", followed on the next log line by the branch's taxa; the script counts these lines too.

**Command.**
```bash
cat results/03_gene_trees/*.treefile > "$OUT/gene_trees.nwk"
astral -i "$OUT/gene_trees.nwk" -o "$OUT/astral.nwk" 2> "$OUT/astral.log"
astral -i "$OUT/gene_trees.nwk" -o "$OUT/astral_annotated.nwk" -t 2 2> "$OUT/astral_annotated.log"
astral -q results/04_concat/concat.treefile -i "$OUT/gene_trees.nwk" -o "$OUT/concat_scored.nwk" 2> "$OUT/concat_scored.log"
```

**Result.** ASTRAL 5.7.8 read all ten gene trees, with every taxon in every tree, and the species tree (`results/05_astral/astral.nwk`) has all ten taxa. It agrees with 1,857 of the 2,100 quartets in the gene trees, a normalized quartet score of 0.884 (`quartet_scores.tsv`, `astral.log`).

**The ASTRAL tree has the same topology as the concatenation tree.** Scored against the same gene trees, the concatenation tree gets the same quartet score, 0.884, and the same LPP and length on every branch (`concat_scored.nwk`); step 07 confirms this with the RF distance. Both trees put the treeshrew with the orangutan, and the orangutan–treeshrew–mouse clade with them.

**The focal branch is the weakest in the tree.** The treeshrew–orangutan branch has LPP 0.42 and a length of 0.047 coalescent units. Its annotations (`astral_annotated.nwk`) show why: 40% of the quartets around it support treeshrew + orangutan (`q1 = 0.4`), but another 40% support one of the two alternatives (`q3 = 0.4`), and 20% support the third (`q2 = 0.2`). The two leading arrangements are tied, with equal posteriors (`pp1 = pp3 = 0.419`), so the gene trees do not decide between them. ASTRAL had to place one, and it placed treeshrew + orangutan, the arrangement the concatenation also found with only UFBoot 58. Step 07's vote of the individual gene trees shows which pair the other 40% support. The branch above it, which joins the three focal taxa, has LPP 1.00, and every quartet around it supports it (`q1 = 1.0`).

The other branches: the platypus–opossum branch (the two non-placentals), the branch that separates Boreoeutheria (primate, rodent, treeshrew, bat, dog, dolphin) from the rest, and the one that joins bat, dog and dolphin each have LPP 1.00. Two branches are uncertain. The armadillo's position, branching off before the elephant instead of joining it as Atlantogenata, has LPP 0.45 (`q1 = 0.4`, `q3 = 0.35`). Dog + dolphin, excluding the bat, has LPP 0.68.

ASTRAL warns on all seven internal branches that their support rests on an effective number of only ten genes and may be ignored (`warnings.tsv`). That is the "ten gene trees are little evidence" caveat, in ASTRAL's words.

In `concat_scored.nwk` the terminal branches keep IQ-TREE's lengths (substitutions per site) while the internal ones are ASTRAL's coalescent units, so that file is for its scores, not for plotting; step 06 plots `concat.treefile` and `astral.nwk`.

### Step 06 — root both trees on the outgroup and plot them with their support

**Script:** [`scripts/06_plot.sh`](scripts/06_plot.sh), which calls [`scripts/06_plot_trees.py`](scripts/06_plot_trees.py) · **Writes:** `results/06_plot/` · **Spec step:** 7

**Tool.** gotree is a command-line toolkit for manipulating phylogenetic trees (Lemoine and Gascuel 2021); its `reroot outgroup` command places the root of a tree on the branch leading to the outgroup. Bio.Phylo, Biopython's tree module (Cock et al. 2009; Talevich et al. 2012), reads the rooted Newick tree and draws it with matplotlib (Hunter 2007; see Bibliography). A short Python script, `scripts/06_plot_trees.py`, does the drawing, so the figure's options are in a file rather than typed into an interactive session.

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

### Step 07 — compare the trees: Robinson–Foulds distance and the focal-taxa vote

**Script:** [`scripts/07_compare.sh`](scripts/07_compare.sh), which calls [`scripts/07_compare_trees.py`](scripts/07_compare_trees.py) · **Writes:** `results/07_compare/` · **Spec step:** 8

**Tool.** The Robinson–Foulds (RF) distance between two trees on the same taxa is the number of clades found in one tree and not in the other (Robinson and Foulds 1981; see Bibliography). Two trees with the same topology have RF 0. With *n* taxa a rooted, fully resolved tree has *n* − 3 clades besides the single taxa and the clade of all taxa but the outgroup, so the largest possible RF is 2(*n* − 3), 14 for our ten taxa; dividing by it gives the normalized RF, from 0 to 1. Our Python script (`scripts/07_compare_trees.py`, with Bio.Phylo) computes the RF distance, and gotree's `compare trees` computes it a second time. The same script then asks the research question of every tree: which two of the three focal taxa does it put together?

**Why this tool.** The spec suggests the RF distance, and we computed it with gotree in class (class 25). The RF distance alone does not answer our question: it counts disagreements anywhere in the tree, a deep one or a shallow one alike. The focal-taxa vote looks at one node only. With one primate, one rodent and one treeshrew there are three possible arrangements, (treeshrew, orangutan), (treeshrew, mouse) and (orangutan, mouse), and each gene tree votes for one. This is ASTRAL's quartet idea (step 05) applied to the one node we care about, with each vote's support kept.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `gotree compare trees -i`, `-c` | the reference tree and the tree compared with it | the rooted concatenation and ASTRAL trees from step 06 |
| `gotree compare trees --rf` | reports the RF distance | on; its output is kept in `rf_gotree.txt` as a second count |
| `--gene-trees`, `--concat`, `--astral` (our script) | the trees to compare | the ten gene trees of step 03, the rooted trees of step 06 |
| `--outgroup` (our script) | each tree is read as rooted on this taxon | `OUTGROUP` from `config.sh` (the platypus) |
| `--focal` (our script) | the three taxa of the vote | `FOCAL_TAXA` from `config.sh` (treeshrew, orangutan, mouse) |
| `--lengths` (our script) | a table of each locus's number of sites; adds them to the vote tables | step 02's `alignment_lengths.tsv`: concatenation weighs a locus by its sites, ASTRAL counts each gene tree once |
| `--self-test` (our script) | checks the logic on five-taxon trees with known answers and stops on a failure | run first by `07_compare.sh`, before the real trees |
| support threshold | a vote counts as well supported at UFBoot ≥ 95 (gene trees, concatenation) or LPP ≥ 0.95 (ASTRAL) | fixed in the script |

**How the script reads a tree.** IQ-TREE and ASTRAL write unrooted trees, starting from an arbitrary taxon. Each internal branch splits the taxa into two sides; the side without the outgroup is the clade that branch defines when the tree is rooted on the outgroup. So the script reads every tree, gene trees included, as rooted on the outgroup without rerooting it, and each clade keeps the support of its branch. Two of the three focal taxa are together when their smallest common clade does not hold the third. If the three meet at one node (a polytomy), the tree votes for no pair.

**Caveats.**
- RF = 0 means the same topology, not the same support. `clades_compared.tsv` lists every clade of either tree with its support in each, so a shared but weak clade shows.
- RF treats every disagreement alike: one taxon moved far away can change several clades, one swap of neighbours changes two.
- A vote is only as good as its gene tree. Gene trees with low support at the focal node may be wrong (gene tree estimation error); the tally counts how many votes are well supported. The discordance it shows has several possible causes the spec asks us to weigh: incomplete lineage sorting, gene tree estimation error (short treeshrew sequences; step 03), limited signal in each locus, and model choice.
- The script stops unless every tree has the same taxa, with the focal taxa among them, and unless the tally adds up to the number of gene trees.

**Command.**
```bash
python3 scripts/07_compare_trees.py --self-test
python3 scripts/07_compare_trees.py --gene-trees results/03_gene_trees --concat results/06_plot/concat_rooted.nwk --astral results/06_plot/astral_rooted.nwk --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --out "$OUT" --lengths results/02_mafft/alignment_lengths.tsv
gotree compare trees --rf -i results/06_plot/concat_rooted.nwk -c results/06_plot/astral_rooted.nwk > "$OUT/rf_gotree.txt"
```

**Outputs.** `rf.tsv` (RF, its maximum and the normalized RF), `rf_gotree.txt` (gotree's count), `clades_compared.tsv` (every clade of either tree, with its support in each), `gene_tree_rf.tsv` (each gene tree's RF to both trees), `focal_votes.tsv` (every tree's arrangement, support and, for a gene tree, its sites), `focal_tally.tsv` (the gene trees' votes per arrangement, how many are well supported, and the sites and share of all sites in those loci).

**Result.** The self-test passed, and the script compared ten gene trees, the concatenation tree and the ASTRAL tree, all with the same ten taxa.

**The concatenation and ASTRAL trees have the same topology: RF = 0 of a possible 14** (normalized RF 0; `rf.tsv`, and gotree's count in `rf_gotree.txt` is also 0). All seven clades are in both (`clades_compared.tsv`). Four are well supported in both (UFBoot 100, LPP 1.00): bat + dog + dolphin; mouse + orangutan + treeshrew; Boreoeutheria; and the placentals. Three are weak in both: dog + dolphin (52, 0.68), the armadillo branching off before the elephant (72, 0.45), and treeshrew + orangutan (58, 0.42).

**The gene trees do not agree on the treeshrew** (`focal_votes.tsv`, `focal_tally.tsv`):

| Arrangement | Gene trees (loci) | Well supported | Sites in those loci |
|---|---|---|---|
| treeshrew + orangutan | 4 (55, 56, 59, 60) | 0 | 30,223 (55%) |
| treeshrew + mouse | 4 (51, 52, 53, 54) | 0 | 9,994 (18%) |
| orangutan + mouse | 2 (57, 58) | 0 | 15,069 (27%) |

No vote reaches UFBoot 95; the strongest are 93 (loci 56 and 59, treeshrew + orangutan) and 86 (locus 53, treeshrew + mouse). These counts match ASTRAL's quartet annotations at the focal branch in step 05 (`q1 = 0.4`, `q3 = 0.4`, `q2 = 0.2`), so the 40% that did not support treeshrew + orangutan supported treeshrew + mouse. Three gene trees (loci 55, 56, 59) have exactly the species tree's topology. The rest differ by RF 4 to 6, and locus 53 by 12 of 14 (`gene_tree_rf.tsv`).

**So the two methods agree, but not because the data decide the focal node.** The two leading arrangements are tied in gene trees, four against four:
- **ASTRAL** counts each gene tree once, so its quartet scores for the two are equal. Its choice of treeshrew + orangutan is not decided by these data, and its LPP of 0.42 says as much.
- **Concatenation** weighs each locus by its sites. The four treeshrew + orangutan loci are long (5,013 to 10,639 sites) and hold 55% of all sites. The four treeshrew + mouse loci are the four shortest (990 to 3,987 sites) and hold 18%. The pooled sites lean to treeshrew + orangutan, but only to UFBoot 58.

The tree's other uncertain clades are also weak in both trees, so the agreement on them is not strong evidence either.

**Why the gene trees disagree.** The spec asks us to weigh four causes:
- **Incomplete lineage sorting (ILS).** ASTRAL estimates the focal branch at 0.047 coalescent units (`astral.nwk`), a very short time between the two splits. Under the multispecies coalescent, a gene tree matches the species tree for three taxa with probability 1 − ⅔e^(−t). That is 0.36 at t = 0.047, with 0.32 for each of the two alternatives: close to a three-way tie, as observed (4, 4 and 2 of 10). This is consistency, not proof: ASTRAL estimated t from these same gene trees.
- **Gene tree estimation error.** No gene tree supports its focal arrangement at UFBoot ≥ 95, so each vote could be wrong without any ILS. The treeshrew sequences are shorter than the mouse's and orangutan's in every locus. The treeshrew fails IQ-TREE's composition test in loci 54, 55, 56 and 60 (step 03), but those loci vote both ways (54 for treeshrew + mouse, the other three for treeshrew + orangutan), so composition bias shows no single direction. Locus 53, 12 of 14 clades away from the species tree, has a partial platypus (70% gaps), and its tree joins the elephant with the opossum: a deep error, not one at the focal node only.
- **Limited signal per locus.** The treeshrew + mouse loci are the four shortest, and their support is 33 to 86. A locus of 1,000 to 4,000 sites carries few changes on a branch this short.
- **Model choice.** Concatenation chose a different model than the gene tree did for four loci (55, 58, 59, 60; step 04). We did not test whether forcing one set of models would change the focal node; with UFBoot 58 it could.

**Answer to the research question.** Both methods place the treeshrew within Euarchontoglires with the orangutan and the mouse, with full support. Within that clade, our ten loci do not decide its position. Two arrangements are tied in gene trees. Concatenation favours treeshrew + orangutan because those loci are longer, and ASTRAL breaks the tie the same way without support. Deciding it would take many more loci, so that ILS and gene-tree error average out, and well-supported gene trees, which longer or more complete treeshrew sequences would help.

### Step 08 — assemble the locus table

**Script:** [`scripts/08_locus_table.sh`](scripts/08_locus_table.sh) · **Writes:** `results/08_locus_table/` · **Spec steps:** 2–4 (the locus table)

**Tool.** awk, a small text-processing language that ships with every Linux system, joins the per-locus tables the earlier steps wrote: the gene (step 01), the alignment sites (step 02), and the best model and log-likelihood (step 03). It adds each gene's function from `docs/gene_functions.tsv`.

**Why this tool.** The spec builds one locus table across steps 2 to 4. Each step already writes its column to a file, so the table is a join, not a new analysis, and awk does it without installing anything. Building the table from those files, rather than typing it, keeps every number in it the one the pipeline produced.

**Gene functions.** No step produces a gene's function: BLAST names the gene, not what it does. `docs/gene_functions.tsv` is the one hand-written input (`gene`, `function`, `source`). Each function is summarized from the NCBI Gene record (Brown et al. 2015; see Bibliography) of the mouse gene that step 01's BLAST hits name, by its GeneID. Another group writes its own rows for its own genes; the script stops if a gene has none.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `awk -F'\t'` | reads tab-separated columns | all inputs are TSV |
| `-v OFS='\t'` | writes tab-separated columns | the TSV output |
| `-v name=value` | passes a shell value into awk | the input file names, and step 03's sum of log-likelihoods |
| `FNR == 1 { next }` | skips each file's header row | every input has one |

**Caveats.**
- A join drops a row silently when its key is missing from one table. The script instead stops and names the locus or gene, and it checks that the table has as many rows as step 01 found loci.
- The functions are summaries of database records, mostly predicted from sequence similarity (NCBI Gene says "predicted to" for Paqr5, Angel1, Map3k19 and Setx), and they describe the mouse gene, which is the BLAST reference.
- Locus 56 is *Cacna1f* in nine species but the opossum hit *Cacna1c*, a paralog (step 01). The table's BLAST agreement column (9/10) keeps that visible.
- `locus_table.md` is generated. The table in the Result below is pasted from it, so it falls behind if a step is re-run; after a re-run, paste the file in again.

**Command.**
The join, into `locus_table.tsv` (the input file names are set at the top of the script):
```bash
awk -F'\t' -v OFS='\t' -v functions="$FUNCTIONS" -v sites="$SITES" -v models="$MODELS" -v logl="$LOGL" '
    FNR == 1 { next }
    FILENAME == functions { fn[$1] = $2; next }
    FILENAME == sites     { st[$1] = $2; next }
    FILENAME == models    { md[$1] = $2; next }
    FILENAME == logl      { ll[$1] = $2; next }
    {
        if (!($2 in fn)) { print "no function for gene " $2 " (" $1 ") in " functions > "/dev/stderr"; bad = 1 }
        if (!($1 in st) || !($1 in md) || !($1 in ll)) { print "missing sites, model or log-likelihood for " $1 > "/dev/stderr"; bad = 1 }
        rows[++n] = $1 OFS $2 OFS fn[$2] OFS $3 OFS st[$1] OFS md[$1] OFS ll[$1]
    }
    END {
        if (bad) exit 1
        print "locus", "gene", "function", "blast_species_agreeing", "sites", "best_model_bic", "logL"
        for (i = 1; i <= n; i++) print rows[i]
    }
' "$FUNCTIONS" "$SITES" "$MODELS" "$LOGL" "$GENES" > "$OUT/locus_table.tsv"
```
The Markdown copy, `locus_table.md`, with a last row for total sites and the sum of the gene-tree log-likelihoods:
```bash
sum_logL=$(cat results/03_gene_trees/sum_logL.txt)
awk -F'\t' -v sum_logL="$sum_logL" '
    NR == 1 {
        print "| Locus | Gene | Function | BLAST agreement | Sites | Best model (BIC) | Log-likelihood |"
        print "|---|---|---|---|---|---|---|"
        next
    }
    {
        printf "| %s | *%s* | %s | %s | %s | %s | %s |\n", $1, $2, $3, $4, $5, $6, $7
        total += $5
    }
    END { printf "| all loci | | | | %d | | %s (sum) |\n", total, sum_logL }
' "$OUT/locus_table.tsv" > "$OUT/locus_table.md"
```

**Result.** The locus table, pasted from [`results/08_locus_table/locus_table.md`](results/08_locus_table/locus_table.md) (also as `locus_table.tsv`):

| Locus | Gene | Function | BLAST agreement | Sites | Best model (BIC) | Log-likelihood |
|---|---|---|---|---|---|---|
| locus_51 | *Paqr5* | membrane progestin receptor gamma, a member of the progestin and adipoQ receptor family; predicted signaling receptor in the plasma membrane | 10/10 | 990 | HKY+F+G4 | -4718.298 |
| locus_52 | *Angel1* | angel homolog 1; predicted to bind mRNA 3' UTRs and the translation initiation factor eIF4E, with roles in mRNA processing and decay | 10/10 | 1998 | HKY+F+G4 | -8346.394 |
| locus_53 | *Snx19* | sorting nexin 19; binds phosphatidylinositol 3-phosphate on early endosome membranes; involved in dense core granule maturation and insulin secretion | 10/10 | 3019 | TPM3u+F+G4 | -15149.303 |
| locus_54 | *Map3k19* | mitogen-activated protein kinase kinase kinase 19; predicted protein kinase in signal transduction | 10/10 | 3987 | GTR+F+G4 | -19817.690 |
| locus_55 | *Col4a1* | alpha-1 chain of type IV collagen, an essential component of basement membranes | 10/10 | 5013 | GTR+F+I+G4 | -26180.263 |
| locus_56 | *Cacna1f* | alpha-1F subunit of an L-type voltage-gated calcium channel; needed for retinal development and vision (human mutations cause congenital stationary night blindness) | 9/10 | 5946 | TVM+F+G4 | -23694.724 |
| locus_57 | *Setx* | senataxin, a predicted DNA/RNA helicase involved in terminating RNA polymerase II transcription (human mutations cause ALS type 4 and an ataxia) | 10/10 | 8121 | TVM+F+I+G4 | -36763.347 |
| locus_58 | *Cacna1e* | alpha-1E subunit of the R-type voltage-gated calcium channel, which lets calcium into excitable cells such as neurons | 10/10 | 6948 | GTR+F+I+R2 | -25514.737 |
| locus_59 | *Fbn1* | fibrillin-1, an extracellular-matrix glycoprotein of calcium-binding microfibrils; its precursor also yields the hormone asprosin | 10/10 | 8625 | GTR+I+G4 | -35258.187 |
| locus_60 | *Csmd2* | CUB and Sushi multiple domains 2; involved in assembling and maintaining the postsynaptic density at glutamatergic synapses | 10/10 | 10639 | TIM3+F+I+R2 | -43806.546 |
| all loci | | | | 55286 | | -239249.4890 (sum) |

Ten rows, one per locus, with no empty cells. The ten loci are ten different genes, with functions ranging from structural proteins of the extracellular matrix (*Col4a1*, *Fbn1*) to calcium channels (*Cacna1e*, *Cacna1f*), signalling (*Paqr5*, *Map3k19*), the synapse (*Csmd2*) and RNA processing (*Angel1*, *Setx*). The alignments run from 990 to 10,639 sites, 55,286 in all, and the sum of the ten gene-tree log-likelihoods is −239,249.49, the value step 04 compares with the concatenation. Every gene was identified by all ten species but *Cacna1f* (locus 56, 9/10; step 01).

## Challenges

Each challenge and how we resolved it, in pipeline order; the commit history (`git log`) holds the changes.

- **First scripts written in the class tutorials' style.** The first BLAST and MAFFT scripts (2026-12-03) followed the class tutorials, which had to be run one section at a time, with paths tied to one account on erdos. We rewrote every step as one script that runs top to bottom from any clone, reads `config.sh`, stops on an error, and writes its warnings and the numbers the README reports to files. The superseded results folder was removed.
- **Naming the loci.** A locus's top BLAST hit alone can mislead when paralogs score almost as well, so step 01 records every species' best hit. That showed the opossum's best hit in locus 56 is *Cacna1c*, a paralog, while the other nine species hit *Cacna1f*; the locus table keeps the 9/10.
- **Alignment strategy.** MAFFT's `--auto` aligned our loci with three different strategies, depending on their size. We now force L-INS-i on all ten, which made three alignments shorter (step 02).
- **Results out of step with the scripts.** Twice a run on erdos used an older version of a script:
  - the first re-run of step 03 did not write its warnings and per-sequence tables;
  - step 04's first run left the concatenation model column of `models_compared.tsv` empty, because its parser did not match IQ-TREE 3's partition file.

  We fixed the parser, pulled before each run, and re-ran steps 03 and 04.
- **Reproducibility of IQ-TREE.** With a fixed seed and 4 threads, re-runs still changed a few UFBoot values by 1. Each re-run gave the same topologies, models and log-likelihoods, so we document the variation (step 03) instead of chasing it.
- **A missing file on erdos.** Step 08 stopped because `results/03_gene_trees/best_models.tsv` was missing in the erdos clone. We re-ran step 03, then steps 05 to 07 on the new gene trees so that every results folder comes from the same trees; the results did not change (step 03).
- **Warnings that do not say "warning".** ASTRAL's main warning, that a branch's support rests on only ten genes, reads "You may want to ignore posterior probabilities…". Our first search for "warn" missed it, so `warnings.tsv` came out empty; the script now searches for that phrase too (step 05).
- **Readable figures.** The first concatenation figure was illegible. Bio.Phylo writes each support value in the middle of its branch, our script wrote a second copy beside each node, and the internal branches are too short at scale for any label to fit. We turned Bio.Phylo's copy off, drew both support figures as cladograms, and added a separate figure with the branch lengths to scale (step 06). gotree's own version command printed nothing on erdos, so the version is read from conda.
- **Reading unrooted trees as rooted.** IQ-TREE and ASTRAL write unrooted trees from an arbitrary taxon. Instead of rerooting each gene tree, step 07 reads each branch's clade as the side without the outgroup. A built-in self-test checks this on small trees with known answers, and it fails when the outgroup step is removed.
- **Interpreting the comparison.** RF = 0 suggested the two methods agree. The vote showed the gene trees split 4–4–2 on the treeshrew, and the alignment lengths showed why concatenation and ASTRAL still choose the same pair (step 07). We did not compare our trees with the OrthoMaM reference tree (Figure 1 of the spec): it is available to us only as a picture, and we chose not to draw conclusions from reading one.

## Bibliography

- Brown GR, Hem V, Katz KS, Ovetsky M, Wallin C, Ermolaeva O, Tolstoy I, Tatusova T, Pruitt KD, Maglott DR, Murphy TD. 2015. Gene: a gene-centered information resource at NCBI. *Nucleic Acids Research* 43(D1): D36–D42. https://doi.org/10.1093/nar/gku1055
- Camacho C, Coulouris G, Avagyan V, Ma N, Papadopoulos J, Bealer K, Madden TL. 2009. BLAST+: architecture and applications. *BMC Bioinformatics* 10: 421. https://doi.org/10.1186/1471-2105-10-421
- Chernomor O, von Haeseler A, Minh BQ. 2016. Terrace aware data structure for phylogenomic inference from supermatrices. *Systematic Biology* 65(6): 997–1008. https://doi.org/10.1093/sysbio/syw037
- Cock PJA, Antao T, Chang JT, Chapman BA, Cox CJ, Dalke A, Friedberg I, Hamelryck T, Kauff F, Wilczynski B, de Hoon MJL. 2009. Biopython: freely available Python tools for computational molecular biology and bioinformatics. *Bioinformatics* 25(11): 1422–1423. https://doi.org/10.1093/bioinformatics/btp163
- Hoang DT, Chernomor O, von Haeseler A, Minh BQ, Vinh LS. 2018. UFBoot2: improving the ultrafast bootstrap approximation. *Molecular Biology and Evolution* 35(2): 518–522. https://doi.org/10.1093/molbev/msx281
- Hunter JD. 2007. Matplotlib: a 2D graphics environment. *Computing in Science & Engineering* 9(3): 90–95. https://doi.org/10.1109/MCSE.2007.55
- Kalyaanamoorthy S, Minh BQ, Wong TKF, von Haeseler A, Jermiin LS. 2017. ModelFinder: fast model selection for accurate phylogenetic estimates. *Nature Methods* 14(6): 587–589. https://doi.org/10.1038/nmeth.4285
- Katoh K, Standley DM. 2013. MAFFT multiple sequence alignment software version 7: improvements in performance and usability. *Molecular Biology and Evolution* 30(4): 772–780. https://doi.org/10.1093/molbev/mst010
- Lemoine F, Gascuel O. 2021. Gotree/Goalign: toolkit and Go API to facilitate the development of phylogenetic workflows. *NAR Genomics and Bioinformatics* 3(3): lqab075. https://doi.org/10.1093/nargab/lqab075
- Minh BQ, Schmidt HA, Chernomor O, Schrempf D, Woodhams MD, von Haeseler A, Lanfear R. 2020. IQ-TREE 2: new models and efficient methods for phylogenetic inference in the genomic era. *Molecular Biology and Evolution* 37(5): 1530–1534. https://doi.org/10.1093/molbev/msaa015
- O'Leary NA, Cox E, Holmes JB, et al. 2024. Exploring and retrieving sequence and metadata for species across the tree of life with NCBI Datasets. *Scientific Data* 11: 732. https://doi.org/10.1038/s41597-024-03571-y
- Robinson DF, Foulds LR. 1981. Comparison of phylogenetic trees. *Mathematical Biosciences* 53(1–2): 131–147. https://doi.org/10.1016/0025-5564(81)90043-2
- Sayyari E, Mirarab S. 2016. Fast coalescent-based computation of local branch support from quartet frequencies. *Molecular Biology and Evolution* 33(7): 1654–1668. https://doi.org/10.1093/molbev/msw079
- Shah N, Nute MG, Warnow T, Pop M. 2019. Misunderstood parameter of NCBI BLAST impacts the correctness of bioinformatics workflows. *Bioinformatics* 35(9): 1613–1614. https://doi.org/10.1093/bioinformatics/bty833
- Talevich E, Invergo BM, Cock PJA, Chapman BA. 2012. Bio.Phylo: a unified toolkit for processing, analyzing and visualizing phylogenetic trees in Biopython. *BMC Bioinformatics* 13: 209. https://doi.org/10.1186/1471-2105-13-209
- Wong TKF, Ly-Trong N, Ren H, Baños H, Roger AJ, Susko E, Bielow C, De Maio N, Goldman N, Hahn MW, Huttley G, Lanfear R, Minh BQ. 2025. IQ-TREE 3: phylogenomic inference software using complex evolutionary models. Preprint, *EcoEvoRxiv*. https://doi.org/10.32942/X2P62N
- Zhang C, Rabiee M, Sayyari E, Mirarab S. 2018. ASTRAL-III: polynomial time species tree reconstruction from partially resolved gene trees. *BMC Bioinformatics* 19(Suppl 6): 153. https://doi.org/10.1186/s12859-018-2129-y

## Use of AI tools

**Tool.** Claude Code (Anthropic's coding agent, model Claude Opus 5.5), run in this repository on our own computers.

**What it did.** It wrote and revised the scripts in `scripts/` and this README, ran the plain text and git commands that inspect files, and committed its changes. It did not run the pipeline: guards in `.claude/hooks/` block the bioinformatics tools (BLAST, MAFFT, IQ-TREE, ASTRAL, gotree) and the pipeline scripts for the agent. A group member ran every step on erdos and pasted the output back. It looked up each gene's function in NCBI Gene (step 08), read through NCBI's public E-utilities interface.

**The record.** [`docs/ai-use-log.md`](docs/ai-use-log.md) is written automatically, not by the agent: every prompt, file change, command and blocked call, by date and session. Every agent commit names its session (`Agent-Session:` in `git log`). In the logged sessions:

| Session | When (2026-12-06) | Group member | Work |
|---|---|---|---|
| `a6121e05` | 17:25–18:01 | Patch Shields | steps 01–02: scripts to the standard, Setup section, results written up |
| `70b7849a` | 18:09–18:49 | Sam Watson | steps 03–04: scripts, README sections, the step 04 parser fix |
| `65748c82` | 18:59 onward | Patch Shields | checks of the 03–04 re-runs; steps 05–08; About, Challenges and this section |

The guards blocked 11 agent commands in these sessions (each one is in the log): running MAFFT, ASTRAL or gotree; running a pipeline script; changing `results/`; and once skipping the commit checks.

**What the record does not cover.**
- The log's first entry is at 17:43; six agent commits of session `a6121e05` (17:25–17:29) precede it. Their changes are in `git log`.
- The commit that added the Claude Code setup (`fdb83d5`, 17:08) carries no session.
- The work before 2026-12-06 (the first BLAST and MAFFT scripts of 2026-12-03, the repository layout) carries no session.

*To be completed by the group: whether AI tools were used for those commits, or anywhere else in the project (for example a chat assistant), and for what.*

**How we checked its output.**
- **Every number in the README comes from a results file** that a script wrote on erdos, and the README names the file. After each run we compared the README with those files; when a re-run changed a number (step 04's log-likelihood, from −239,906.29 to −239,906.28), the README was corrected.
- **The README's commands are the scripts' commands.** A commit check (`.githooks/pre-commit`) refuses a README whose `bash` blocks differ from the scripts.
- **The logic that is not a tool call was tested.** Step 07's comparison has a self-test on small trees with known answers, which caught a deliberately planted error. Step 08 stops when a locus or gene is missing, rather than leaving a blank cell.
- **The outputs were read, not just produced.** We looked at every figure; the first version was illegible, and we had it redrawn (Challenges). The rooted trees' support tables were compared with the unrooted trees, to confirm every support value stayed on its branch. Each re-run's trees were compared with the previous run's, topology by topology.
- **Claims were checked against sources.** Gene functions come from NCBI Gene, cited per gene. When the agent read the treeshrew's position off the reference tree picture, we had it remove the claim: a picture is not a source we can cite. A claim it could not support (that a re-run's changes were never at the focal node, for a run nobody had checked) was narrowed.
- **People push, after review.** The agent cannot push; our procedure is that a group member reads every new commit (`git log origin/main..HEAD`, `git show`) before pushing it. Our rule is that every group member must be able to explain every command and option in the part they present, without the AI.
