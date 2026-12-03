# bioinfo-project-repo — Group 6 phylogenomics project (CISC 4020, Fordham, Fall 2026)

Ten orthologous coding loci from ten mammals, used to ask **where the treeshrew (*Tupaia belangeri*) sits relative to primates (*Pongo abelii*) and rodents (*Mus musculus*), and whether a concatenated ML tree and an ASTRAL species tree agree.** Routing lives in [INDEX.md](INDEX.md); the professor's full spec is [docs/assignment.md](docs/assignment.md).

## State
- **Group:** Patch Shields, Sam Watson, Theda Wilkens (group 6).
- **Due:** repository Mon 2026-12-07, 2:00 PM; 10-minute talk in class the same day (30% of the project grade).
- **Pipeline (fixed by the spec):** BLAST each locus → MAFFT alignment → IQ-TREE gene trees (ModelFinder + UFBoot) → partitioned concatenation in IQ-TREE → ASTRAL on the gene trees → plot both trees rooted on *Ornithorhynchus anatinus* → compare (Robinson–Foulds) and discuss.
- **Research question:** the treeshrew node. With one primate, one rodent and one treeshrew, there are three arrangements: (Tupaia, Pongo), (Tupaia, Mus), (Pongo, Mus). Each gene tree votes; ASTRAL tallies; concatenation pools.
- **Known data issues:** the treeshrew is shorter than mouse and orangutan in all ten loci; the platypus is partial in loci 53, 54 and 57; the elephant is about half-length in locus 57; dog in locus 60 has a length not divisible by 3; a few loci contain N.
- **Built so far:** folder layout only. No scripts, results or tutorial yet.
- **Planned, not built:** an automatic AI-activity logger (`.claude/hooks/`) that feeds `docs/ai-use.md`; one skill per kind of file (`.claude/skills/`), each holding that file's instructions and template (a script, a tutorial step, a results table); a commit-message standard.

## Rules
- **The tutorial is `README.md`.** It must let anyone reproduce the analysis: for every step, the tool, its relevant options, caveats, and the exact command (spec, "Repository Requirements").
- **`data/raw/` is read-only.** Never edit, rename or overwrite an input file.
- **Commands live in `scripts/`, numbered in run order.** A result that no script produces does not belong in `results/`.
- **`results/` is regenerable.** Anything in it must be reproducible by running the scripts from a clean clone.
- **Heavy runs go on erdos** (the class server), not a group member's laptop.
- **Report all AI use** (spec requires it): which tool, which task, and how its output was checked. Everyone must be able to explain every command and flag in their own section without AI.
- **One source per fact.** Point at the spec or a file; don't copy numbers by hand into a second place.
- **Paths are repo-relative,** so the repo works from any clone.
