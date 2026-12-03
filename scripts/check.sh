#!/usr/bin/env bash
# Validates standards/ and the generated outputs. Run locally before a PR; CI runs it on every PR.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib/frontmatter.sh
source "$ROOT/scripts/lib/frontmatter.sh"

errors=0
fail() { echo "error: $*" >&2; errors=$((errors + 1)); }

for rule in "$ROOT"/standards/rules/*.md; do
  name="$(basename "$rule" .md)"
  [[ "$(head -n 1 "$rule")" == "---" ]] || fail "rule $name: missing frontmatter"
  [[ -n "$(frontmatter_value "$rule" description)" ]] || fail "rule $name: missing description"
  always="$(frontmatter_value "$rule" alwaysApply)"
  [[ "$always" == "true" || "$always" == "false" ]] || fail "rule $name: alwaysApply must be true or false"
  if [[ "$always" == "false" && -z "$(rule_globs "$rule")" ]]; then
    fail "rule $name: a rule that is not always applied needs globs"
  fi
  if grep -qE '^globs: [^"]' "$rule"; then
    fail "rule $name: quote the globs value (an unquoted * is not valid YAML)"
  fi
done

for skill in "$ROOT"/standards/skills/*/; do
  dir="$(basename "$skill")"
  file="${skill}SKILL.md"
  if [[ ! -f "$file" ]]; then fail "skill $dir: missing SKILL.md"; continue; fi
  [[ "$(frontmatter_value "$file" name)" == "$dir" ]] || fail "skill $dir: name must match its folder"
  [[ -n "$(frontmatter_value "$file" description)" ]] || fail "skill $dir: missing description"
done

if grep -rnE '\.cursor/(skills|playbooks|templates|docs)|\.mdc\b' "$ROOT/standards" --include='*.md'; then
  fail "standards/ must reference skills and rules by name, not by .cursor/ or .mdc paths"
fi

grep -q 'Production is forbidden' "$ROOT/standards/rules/no-production-mutations.md" \
  && rule_is_always "$ROOT/standards/rules/no-production-mutations.md" \
  || fail "no-production-mutations must exist and be always applied"
grep -q '^## Deployment Policy' "$ROOT/standards/rules/sf-project-context.md" \
  || fail "sf-project-context must keep its Deployment Policy section"
[[ -f "$ROOT/standards/rules/ddd-architecture.md" ]] || fail "ddd-architecture rule must exist"

for json in "$ROOT/.cursor-plugin/marketplace.json" "$ROOT/standards/.cursor-plugin/plugin.json"; do
  python3 -m json.tool "$json" > /dev/null || fail "invalid JSON: $json"
done

out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
bash "$ROOT/scripts/build.sh" "$out" 2> /dev/null

for rule in "$ROOT"/standards/rules/*.md; do
  name="$(basename "$rule" .md)"
  claude="$out/claude/rules/sf-ddd/$name.md"
  copilot="$out/copilot/instructions/sf-ddd/$name.instructions.md"
  [[ -f "$claude" && -f "$out/codex/rules/$name.md" && -f "$copilot" ]] || { fail "build: missing output for $name"; continue; }
  if rule_is_always "$rule"; then
    grep -q '^paths:' "$claude" && fail "build: always-applied rule $name must not get a paths: list"
    grep -qxF 'applyTo: "**"' "$copilot" || fail "build: always-applied rule $name must apply to ** in Copilot"
  else
    grep -q '^paths:' "$claude" || fail "build: rule $name has no paths: list for Claude Code"
    grep -qF "{{RULES_DIR}}/$name.md" "$out/codex/AGENTS.block.md" || fail "build: rule $name missing from the Codex block"
    grep -qxF "applyTo: \"$(rule_globs "$rule" | paste -sd ',' -)\"" "$copilot" || fail "build: rule $name has the wrong Copilot applyTo"
  fi
done
grep -q 'Production is forbidden' "$out/codex/AGENTS.block.md" || fail "build: Codex block must contain the production rule"

GITHUB_OUTPUT= bash "$ROOT/.github/actions/review-standards/build-instructions.sh" "$out/review.md" 2> /dev/null
review="$(cat "$out/review.md")"
for rule in "$ROOT"/standards/rules/*.md; do
  grep -qF "## Rule: $(basename "$rule" .md)" <<< "$review" || fail "review bundle: missing rule $(basename "$rule" .md)"
done

if [[ "$errors" -gt 0 ]]; then
  echo "$errors check(s) failed" >&2
  exit 1
fi
echo "All checks passed"
