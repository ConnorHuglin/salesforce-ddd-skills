#!/usr/bin/env bash
# Builds PR review instructions from the sf-code-review skill and the shared rules in standards/.
#
# Usage: build-instructions.sh [output-file]
#   Writes the instructions to output-file (default: stdout).
#   When GITHUB_OUTPUT is set, also writes the `instructions` and `digest` step outputs.
#   The instructions are never echoed to the log.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=../../../scripts/lib/frontmatter.sh
source "$ROOT/scripts/lib/frontmatter.sh"
SKILL="$ROOT/standards/skills/sf-code-review/SKILL.md"
RULES_DIR="$ROOT/standards/rules"
OUT="${1:-}"

emit_rule() {
  local file="$1" name scope
  name="$(basename "$file" .md)"
  if rule_is_always "$file"; then
    scope="all files"
  else
    scope="$(frontmatter_value "$file" globs)"
    [[ -n "$scope" ]] || scope="all files"
  fi
  printf '\n## Rule: %s\nApplies to: %s\n\n' "$name" "$scope"
  strip_frontmatter "$file"
}

build() {
  cat <<'EOF'
# Salesforce DDD standards

The checklist and rules below are the team's standards for Salesforce repositories.
They take priority over general best practice, whether you are reviewing the pull request,
answering a question about it, or suggesting a code change.

- Apply them only to code added or changed by this pull request.
- When reviewing, report issues in the changed code. For each finding, state its tier
  (Must fix, Consider, or Optional, as defined in the checklist), the checklist item or
  rule it breaks, and the file path and line.
- When answering a question, use these standards as the source of truth.
- When suggesting code, the suggestion must comply with these standards.
- Each rule section lists the files it applies to. Do not apply a rule to other files.
- Skip guidance about deployment, CLI usage, or editor behaviour.
EOF

  printf '\n# Checklist: sf-code-review\n\n'
  strip_frontmatter "$SKILL"

  printf '\n# Rules\n'
  local rule
  for rule in "$RULES_DIR"/*.md; do
    rule_is_always "$rule" && emit_rule "$rule"
  done
  for rule in "$RULES_DIR"/*.md; do
    rule_is_always "$rule" || emit_rule "$rule"
  done
}

[[ -f "$SKILL" ]] || { echo "Skill not found: $SKILL" >&2; exit 1; }
compgen -G "$RULES_DIR/*.md" > /dev/null || { echo "No rules found in $RULES_DIR" >&2; exit 1; }

TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
build > "$TMP"

DIGEST="$(sha256sum "$TMP" 2>/dev/null || shasum -a 256 "$TMP")"
DIGEST="${DIGEST%% *}"
echo "Built review instructions: $(wc -c < "$TMP" | tr -d ' ') bytes, sha256 ${DIGEST:0:12}" >&2

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  DELIM="INSTRUCTIONS_$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')"
  {
    echo "digest=$DIGEST"
    echo "instructions<<$DELIM"
    cat "$TMP"
    echo "$DELIM"
  } >> "$GITHUB_OUTPUT"
fi

if [[ -n "$OUT" ]]; then
  cp "$TMP" "$OUT"
elif [[ -z "${GITHUB_OUTPUT:-}" ]]; then
  cat "$TMP"
fi
