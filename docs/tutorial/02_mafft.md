# Step 02 — align each locus with MAFFT

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/02_mafft.sh`](../../scripts/02_mafft.sh) · **Writes:** `results/02_mafft/` · **Spec step:** 3

**Tool.** MAFFT builds a multiple sequence alignment: it inserts gaps so that homologous positions of all sequences line up in the same column. Its fast strategies (FFT-NS-2, FFT-NS-i) find matching regions quickly with a fast Fourier transform and then build a progressive alignment, which FFT-NS-i refines over several rounds. Its accurate strategy (L-INS-i) refines the alignment iteratively using local pairwise alignments of every pair of sequences (Katoh & Standley 2013; see the [Bibliography](../../README.md#bibliography)).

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
