# 02 — align each locus with MAFFT

**Spec:** step 3. **Script:** `scripts/02_mafft.sh`. **Writes:** `results/02_mafft/`.
**Replaces:** `scripts/run_mafft.sh` (Theda's first version: same method; hardcoded paths and locus numbers).

**Reads:** `data/raw/*.fasta`.

**Method.** L-INS-i (`--localpair --maxiterate 1000`) on every locus, one alignment per locus. The class 25 tutorial used `--auto`, but `--auto` picks by data size: on ten-species loci of about 1,000 to 10,000 sites it chose L-INS-i for the short ones and FFT-NS-i or FFT-NS-2 for the long ones, so loci were aligned by different methods. Forcing L-INS-i keeps one method for all.

**Options to explain.** `--localpair --maxiterate 1000` (L-INS-i: local pairwise alignment plus iterative refinement); `--auto` and why it is not used; `--globalpair` (G-INS-i) as the alternative for sequences alike along their whole length; `--thread`.

**Outputs.** `<locus>_aligned.fasta`; `<locus>_mafft.log` (MAFFT's progress report); `strategies.tsv` (`locus`, `strategy`: the strategy MAFFT reports, to confirm L-INS-i ran); `alignment_lengths.tsv` (`locus`, `sites`), measured by the script from the aligned file (length of the first sequence), not typed in.

**Caveats.** This aligns coding DNA as plain nucleotides, so gaps can break the reading frame. A codon-aware aligner (MACSE, or translate–align–back-translate) is the alternative to name in About. Short or partial sequences in a locus (check `data/` for them) become long gap runs.

**Check after the run.** Ten sequences in each alignment (`grep -c '^>'`), all the same length; open one in a viewer (AliView, Jalview) and look at the ends.
