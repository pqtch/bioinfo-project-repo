# Setup — get the repository and a conda environment

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


All steps run on erdos. Clone the repository there:

```console
git clone https://github.com/pqtch/bioinfo-project-repo.git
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
