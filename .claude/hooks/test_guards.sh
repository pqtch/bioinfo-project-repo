#!/usr/bin/env bash
# Runnable check for the two guards: feeds each one fake tool calls and checks it blocks (exit 2) what it
# must and passes (exit 0) what it must. Run: bash .claude/hooks/test_guards.sh   (prints FAIL lines, then a total)
# Runs in a scratch copy of the log, so the real docs/ai-use-log.md is untouched.
cd "$(dirname "$0")/../.." || exit 1
tmp=$(mktemp -d); mkdir -p "$tmp/docs"; export CLAUDE_PROJECT_DIR="$tmp"
fail=0; n=0
expect() { # expect <exit code> <hook> <tool> <field> <value>
  local want=$1 hook=$2 tool=$3 field=$4 value=$5 got
  json=$(python3 -c 'import json,sys; print(json.dumps({"session_id":"test","tool_name":sys.argv[1],"tool_input":{sys.argv[2]:sys.argv[3]}}))' "$tool" "$field" "$value")
  printf '%s' "$json" | bash ".claude/hooks/$hook" 2>/dev/null; got=$?
  n=$((n+1)); [ "$got" = "$want" ] || { echo "FAIL $hook $tool '$value': exit $got, wanted $want"; fail=$((fail+1)); }
}
P=guard_paths.sh; T=guard_tools.sh
expect 2 $P Edit  file_path "$tmp/data/raw/locus_51.fasta"
expect 2 $P Write file_path data/raw/new.fasta
expect 2 $P Write file_path results/03_gene_trees/x.treefile
expect 2 $P Edit  file_path docs/assignment.md
expect 2 $P Edit  file_path docs/ai-use-log.md
expect 0 $P Write file_path scripts/03_gene_trees.sh
expect 0 $P Edit  file_path README.md
expect 0 $P Write file_path data/CLAUDE.md
expect 2 $P Bash  command "echo x >> data/raw/locus_51.fasta"
expect 2 $P Bash  command "sed -i 's/N/-/' data/raw/locus_51.fasta"
expect 2 $P Bash  command "rm -rf results/02_mafft"
expect 0 $P Bash  command "grep -c '>' data/raw/locus_51.fasta"
expect 0 $P Bash  command "ls results/"
expect 2 $T Bash  command "mafft --auto data/raw/locus_51.fasta"
expect 2 $T Bash  command "for f in data/raw/*.fasta; do iqtree2 -s \$f; done"
expect 2 $T Bash  command "cd scripts && ~/mafft-linux64/mafft.bat --auto x"
expect 2 $T Bash  command "java -jar astral.5.7.8.jar -i t.nwk"
expect 2 $T Bash  command "bash scripts/03_gene_trees.sh"
expect 2 $T Bash  command "./scripts/01_blast.sh"
expect 0 $T Bash  command "bash -n scripts/03_gene_trees.sh"
expect 0 $T Bash  command "grep -n mafft scripts/02_mafft.sh"
expect 0 $T Bash  command "git status"
expect 0 $T Bash  command "git commit -m 'step 03: gene trees with iq-tree'"
expect 2 $T Bash  command "git push origin main"
expect 2 $T Bash  command "git add -A && git commit -m 'x' && git push"
expect 2 $T Bash  command "git -C . push"
expect 2 $T Bash  command "git commit --no-verify -m 'x'"
expect 2 $T Bash  command "git commit -nm 'x'"
expect 2 $T Bash  command "git config core.hooksPath /dev/null"
expect 0 $T Bash  command "git log origin/main..HEAD --oneline"
rm -rf "$tmp"
echo "$((n-fail))/$n passed"; [ "$fail" = 0 ]
