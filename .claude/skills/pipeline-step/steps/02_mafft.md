# 02 — align each locus with MAFFT

**Spec:** step 3. **Script:** `scripts/02_mafft.sh`. **Writes:** `results/02_mafft/`.
**Replaces:** `scripts/run_mafft.sh` (Theda's first version: same method; hardcoded paths and locus numbers).

**Reads:** `data/raw/*.fasta`.

**Method.** `mafft --auto <locus>.fasta > results/02_mafft/<locus>_aligned.fasta`, one alignment per locus (class 25 tutorial).

**Options to explain.** `--auto` (MAFFT picks the strategy by data size; for ten sequences it picks an accurate iterative one such as L-INS-i); `--maxiterate`, `--localpair`/`--globalpair` as the alternatives; `--thread`.

**Outputs.** `<locus>_aligned.fasta`; `alignment_lengths.tsv` (`locus`, `sites`), measured by the script from the aligned file (length of the first sequence), not typed in.

**Caveats.** This aligns coding DNA as plain nucleotides, so gaps can break the reading frame. A codon-aware aligner (MACSE, or translate–align–back-translate) is the alternative to name in About. Short or partial sequences in a locus (check `data/` for them) become long gap runs.

**Check after the run.** Ten sequences in each alignment (`grep -c '^>'`), all the same length; open one in a viewer (AliView, Jalview) and look at the ends.
