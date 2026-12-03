#!/usr/bin/env bash
# Generates the Claude Code, Codex and GitHub Copilot rule formats from standards/rules.
#
# Usage: build.sh [output-dir]   (default: dist/)
#
# Output:
#   claude/rules/sf-ddd/<rule>.md                     rules with a Claude Code `paths:` list
#   codex/rules/<rule>.md                                 rule text with an "Applies to" header
#   codex/AGENTS.block.md                                 managed block for the user's Codex AGENTS.md;
#                                                         {{RULES_DIR}} is replaced by install.sh
#   copilot/instructions/sf-ddd/<rule>.instructions.md  rules with a Copilot `applyTo` pattern
#
# Cursor needs no generated files: it loads standards/ directly as a plugin.
# Skills need no conversion: SKILL.md is read as-is by Cursor, Claude Code, Codex and Copilot.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib/frontmatter.sh
source "$ROOT/scripts/lib/frontmatter.sh"

RULES_DIR="$ROOT/standards/rules"
OUT="${1:-$ROOT/dist}"
SOURCE_NOTE="Generated from salesforce-ddd-skills standards/rules. Do not edit; run scripts/install.sh from that repo again."

compgen -G "$RULES_DIR/*.md" > /dev/null || { echo "No rules found in $RULES_DIR" >&2; exit 1; }

rm -rf "$OUT/claude" "$OUT/codex" "$OUT/copilot"
mkdir -p "$OUT/claude/rules/sf-ddd" "$OUT/codex/rules" "$OUT/copilot/instructions/sf-ddd"

# Demotes markdown headings by three levels outside fenced code blocks, so rule text nests under "### Always apply".
demote_headings() {
  awk '/^```/ { fence = !fence }
       !fence && /^#/ { $0 = "###" $0 }
       { print }'
}

format_globs() {
  local file="$1" glob sep=""
  while IFS= read -r glob; do
    printf '%s`%s`' "$sep" "$glob"
    sep=", "
  done < <(rule_globs "$file")
}

build_claude_rule() {
  local file="$1" name="$2" target="$OUT/claude/rules/sf-ddd/$2.md" glob
  {
    if ! rule_is_always "$file"; then
      printf -- '---\npaths:\n'
      while IFS= read -r glob; do
        printf '  - "%s"\n' "$glob"
      done < <(rule_globs "$file")
      printf -- '---\n\n'
    fi
    printf '<!-- %s -->\n\n' "$SOURCE_NOTE"
    strip_frontmatter "$file"
  } > "$target"
}

build_codex_rule() {
  local file="$1" name="$2" scope
  if rule_is_always "$file"; then scope="always"; else scope="$(format_globs "$file")"; fi
  {
    printf '<!-- %s -->\n\n' "$SOURCE_NOTE"
    printf 'Applies to: %s\n\n' "$scope"
    strip_frontmatter "$file"
  } > "$OUT/codex/rules/$name.md"
}

yaml_quote() {
  local value="${1//\\/\\\\}"
  printf '"%s"' "${value//\"/\\\"}"
}

build_copilot_rule() {
  local file="$1" name="$2" apply_to
  if rule_is_always "$file"; then
    apply_to="**"
  else
    apply_to="$(rule_globs "$file" | paste -sd ',' -)"
  fi
  {
    printf -- '---\ndescription: %s\napplyTo: %s\n---\n\n' \
      "$(yaml_quote "$(frontmatter_value "$file" description)")" "$(yaml_quote "$apply_to")"
    printf '<!-- %s -->\n\n' "$SOURCE_NOTE"
    strip_frontmatter "$file"
  } > "$OUT/copilot/instructions/sf-ddd/$name.instructions.md"
}

build_codex_block() {
  local file name
  cat <<'EOF'
## Salesforce DDD standards

Installed by `scripts/install.sh` from the `ConnorHuglin/salesforce-ddd-skills` repo. This block is replaced on every install; edit the standards in that repo instead.

These standards apply only when you work in a Salesforce repository (Apex, triggers, LWC, Aura, Salesforce metadata, `sfdx-project.json`) or run Salesforce CLI commands. Ignore them for other work.

### Always apply
EOF
  for file in "$RULES_DIR"/*.md; do
    rule_is_always "$file" || continue
    strip_frontmatter "$file" | demote_headings
  done

  cat <<'EOF'

### Read before working on matching files

Before you read or change a file that matches a rule's patterns, read that rule file and follow it. Read each rule file once per session.

EOF
  for file in "$RULES_DIR"/*.md; do
    rule_is_always "$file" && continue
    name="$(basename "$file" .md)"
    printf -- '- `%s` (%s): `{{RULES_DIR}}/%s.md`\n' "$name" "$(format_globs "$file")" "$name"
  done

  local skill skills="" sep=""
  for skill in "$ROOT"/standards/skills/*/SKILL.md; do
    skills="$skills$sep\`$(basename "$(dirname "$skill")")\`"
    sep=", "
  done
  printf '\n### Skills\n\nThe Salesforce DDD skills (%s) are installed as user skills. Use them when their description matches the task.\n' "$skills"
}

for rule in "$RULES_DIR"/*.md; do
  name="$(basename "$rule" .md)"
  build_claude_rule "$rule" "$name"
  build_codex_rule "$rule" "$name"
  build_copilot_rule "$rule" "$name"
done
build_codex_block > "$OUT/codex/AGENTS.block.md"

echo "Built Claude Code, Codex and Copilot rules into $OUT" >&2
