#!/usr/bin/env bash
# Installs the Salesforce DDD rules and skills at user level for Claude Code, Codex, Cursor and
# GitHub Copilot. Nothing is written into product repositories.
#
# Usage: install.sh [--tools claude,codex,cursor,copilot] [--force]
#   --tools  Tools to install for. Default: every tool whose config directory or CLI is found.
#   --force  Replace skill or plugin folders of the same name that this script did not install.
#
# Re-run after `git pull` to update. Remove everything with uninstall.sh.
#
# Locations (environment overrides in brackets):
#   Claude Code  [CLAUDE_CONFIG_DIR] ~/.claude/rules/sf-ddd/, ~/.claude/skills/<skill>/
#   Codex        [CODEX_HOME] ~/.codex/sf-ddd/rules/, managed block in ~/.codex/AGENTS.md
#   Cursor       [CURSOR_PLUGINS_DIR] ~/.cursor/plugins/local/salesforce-ddd/
#   Copilot      [COPILOT_INSTRUCTIONS_DIR] ~/.copilot/instructions/sf-ddd/
#   Codex and Copilot share the skills folder [AGENTS_SKILLS_DIR] ~/.agents/skills/<skill>/

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib/targets.sh
source "$ROOT/scripts/lib/targets.sh"

TOOLS=""
FORCE=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --tools) TOOLS="${2:-}"; shift 2 ;;
    --force) FORCE=true; shift ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

[[ -n "$TOOLS" ]] || TOOLS="$(detect_tools)"
[[ -n "$TOOLS" ]] || { echo "No supported tool found. Pass --tools claude,codex,cursor,copilot." >&2; exit 1; }

VERSION="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
DIST="$ROOT/dist"
bash "$ROOT/scripts/build.sh" "$DIST"

# Copies a folder to dest and marks it as installed by this script. Refuses to replace an unmarked folder.
install_dir() {
  local src="$1" dest="$2"
  if [[ -e "$dest" && ! -f "$dest/$MARKER" && "$FORCE" != true ]]; then
    echo "  skipped $dest: exists and was not installed by salesforce-ddd-skills (use --force to replace)" >&2
    return 0
  fi
  rm -rf "$dest"
  mkdir -p "$(dirname "$dest")"
  cp -R "$src" "$dest"
  printf 'salesforce-ddd-skills %s\n' "$VERSION" > "$dest/$MARKER"
  echo "  installed $dest"
}

install_skills() {
  local skills_root="$1" skill
  for skill in "$ROOT"/standards/skills/*/; do
    install_dir "${skill%/}" "$skills_root/$(basename "$skill")"
  done
}

replace_dir() {
  local src="$1" dest="$2"
  rm -rf "$dest"
  mkdir -p "$(dirname "$dest")"
  cp -R "$src" "$dest"
  echo "  installed $dest"
}

install_claude() {
  echo "Claude Code ($CLAUDE_HOME)"
  replace_dir "$DIST/claude/rules/sf-ddd" "$CLAUDE_HOME/rules/sf-ddd"
  install_skills "$CLAUDE_HOME/skills"
}

install_codex() {
  echo "Codex ($CODEX_DIR)"
  replace_dir "$DIST/codex/rules" "$CODEX_DIR/sf-ddd/rules"

  local agents="$CODEX_DIR/AGENTS.md" block tmp
  block="$(sed "s|{{RULES_DIR}}|$CODEX_DIR/sf-ddd/rules|g" "$DIST/codex/AGENTS.block.md")"
  tmp="$(mktemp)"
  if [[ -f "$agents" ]]; then remove_managed_block "$agents" > "$tmp"; fi
  {
    if [[ -s "$tmp" ]]; then cat "$tmp"; printf '\n'; fi
    printf '%s\n%s\n%s\n' "$BLOCK_START" "$block" "$BLOCK_END"
  } > "$tmp.new"
  mkdir -p "$CODEX_DIR"
  mv "$tmp.new" "$agents"
  rm -f "$tmp"
  echo "  updated managed block in $agents"
  if [[ -f "$CODEX_DIR/AGENTS.override.md" ]]; then
    echo "  warning: $CODEX_DIR/AGENTS.override.md exists, so Codex ignores AGENTS.md. Move the block into the override file or remove it." >&2
  fi

  install_agents_skills
}

AGENTS_SKILLS_DONE=false
install_agents_skills() {
  [[ "$AGENTS_SKILLS_DONE" == true ]] && return 0
  install_skills "$AGENTS_SKILLS"
  AGENTS_SKILLS_DONE=true
}

install_copilot() {
  echo "GitHub Copilot ($COPILOT_INSTRUCTIONS)"
  replace_dir "$DIST/copilot/instructions/sf-ddd" "$COPILOT_INSTRUCTIONS/sf-ddd"
  install_agents_skills
}

install_cursor() {
  echo "Cursor ($CURSOR_PLUGINS)"
  install_dir "$ROOT/standards" "$CURSOR_PLUGINS/$CURSOR_PLUGIN_NAME"
  echo "  reload Cursor (Developer: Reload Window) to load the plugin."
  echo "  If your team installs salesforce-ddd from the team marketplace, uninstall one of the two copies."
}

IFS=',' read -r -a selected <<< "$TOOLS"
for tool in "${selected[@]}"; do
  case "$tool" in
    claude) install_claude ;;
    codex) install_codex ;;
    cursor) install_cursor ;;
    copilot) install_copilot ;;
    *) echo "Unknown tool: $tool (expected claude, codex, cursor or copilot)" >&2; exit 2 ;;
  esac
done

echo "Done (salesforce-ddd-skills $VERSION). Re-run after git pull to update."
