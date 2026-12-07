# The data — ten OrthoMaM loci

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Spec step:** 1 · **No script:** the data come with this repository, in `data/raw/`.

**Where they come from.** The course repository gives each group ten orthologous loci from OrthoMaM, a database of curated single-copy orthologous coding sequences of mammals (Ranwez et al. 2007; Allio et al. 2024; see the [Bibliography](../../README.md#bibliography)). Ours are group 6's, from `project_repository/group_6/` in the course repository, copied into `data/raw/` unchanged (each file is byte-for-byte the course copy). To get them from the source:

```console
git clone https://github.com/josebarbamontoya/fordham_bioinformatics.git
ls fordham_bioinformatics/project_repository/group_6/
```

**What the files are.** Ten files, `locus_51.fasta` to `locus_60.fasta`, one per locus. Each is in FASTA format: for every species, a header line starting with `>` that names it (genus and species joined by an underscore, e.g. `>Mus_musculus`), then its sequence. Every file holds the same ten species, the ones listed in the spec. The sequences are **unaligned coding DNA**: the letters A, C, G and T, with an occasional N (an unknown base) and no gaps, and the species' sequences in one locus differ in length. Lining them up is step 02.

**Check before running.** Each file should hold ten sequences, and the names must match `OUTGROUP` and `FOCAL_TAXA` in `config.sh`:

```console
grep -c '^>' data/raw/*.fasta
grep -h '^>' data/raw/*.fasta | sort | uniq -c
```

The problems we found in our loci (the treeshrew shorter than the mouse and orangutan in every locus, partial platypus and elephant sequences, a dog sequence in locus 60 whose length is not a multiple of 3) are described where they matter, in step 02's caveats.
