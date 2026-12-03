# bioinfo-project-repo/ — routing for the group 6 project

Where everything lives. A row points at a path and says only enough to decide whether to open it. Rules are in [AGENTS.md](AGENTS.md).

## Routing
| Path | What it is |
|---|---|
| `README.md` | the tutorial: the graded write-up, step by step |
| `AGENTS.md` | what the project is, its state, and the rules for any agent or person working here |
| `CLAUDE.md` | loads `AGENTS.md` for Claude Code |
| `data/raw/` | the ten input loci, `locus_51.fasta` … `locus_60.fasta`: unaligned coding DNA, ten species each; read-only |
| `docs/assignment.md` | the professor's project spec: required analyses, repository requirements, species, references |
| `docs/orthomam_tree.jpg` | the OrthoMaM reference species tree (Figure 1 of the spec) |
| `scripts/` | one script per pipeline step, numbered in run order (empty) |
| `results/` | everything the scripts produce; regenerable (empty) |
| `.claude/skills/` | one skill per kind of file: its instructions and template (empty) |
| `.claude/hooks/` | the automatic AI-activity logger (empty) |
