#!/usr/bin/env bash
# Removes everything install.sh added at user level. Folders without the install marker are left alone.
#
# Usage: uninstall.sh [--tools claude,codex,cursor,copilot]   (default: all four)

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=lib/targets.sh
source "$ROOT/scripts/lib/targets.sh"

TOOLS="claude,codex,cursor,copilot"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --tools) TOOLS="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

remove_path() {
  if [[ -e "$1" ]]; then
    rm -rf "$1"
    echo "  removed $1"
  fi
}

remove_marked_dirs() {
  local root="$1" dir
  [[ -d "$root" ]] || return 0
  for dir in "$root"/*/; do
    [[ -f "$dir$MARKER" ]] && remove_path "${dir%/}"
  done
  return 0
}

uninstall_claude() {
  echo "Claude Code ($CLAUDE_HOME)"
  remove_path "$CLAUDE_HOME/rules/sf-ddd"
  remove_marked_dirs "$CLAUDE_HOME/skills"
}

uninstall_codex() {
  echo "Codex ($CODEX_DIR)"
  remove_path "$CODEX_DIR/sf-ddd"
  local agents="$CODEX_DIR/AGENTS.md" tmp
  if [[ -f "$agents" ]] && grep -qF "$BLOCK_START" "$agents"; then
    tmp="$(mktemp)"
    remove_managed_block "$agents" > "$tmp"
    if [[ -s "$tmp" ]]; then
      mv "$tmp" "$agents"
      echo "  removed managed block from $agents"
    else
      rm -f "$tmp" "$agents"
      echo "  removed $agents (it only contained the managed block)"
    fi
  fi
  remove_shared_skills_unless_used_by "$COPILOT_INSTRUCTIONS/sf-ddd" Copilot
}

uninstall_copilot() {
  echo "GitHub Copilot ($COPILOT_INSTRUCTIONS)"
  remove_path "$COPILOT_INSTRUCTIONS/sf-ddd"
  remove_shared_skills_unless_used_by "$CODEX_DIR/sf-ddd" Codex
}

# Codex and Copilot share ~/.agents/skills; keep the skills while the other tool's install is still present.
remove_shared_skills_unless_used_by() {
  if [[ -e "$1" ]]; then
    echo "  kept skills in $AGENTS_SKILLS: still used by $2"
  else
    remove_marked_dirs "$AGENTS_SKILLS"
  fi
}

uninstall_cursor() {
  echo "Cursor ($CURSOR_PLUGINS)"
  local dir="$CURSOR_PLUGINS/$CURSOR_PLUGIN_NAME"
  [[ -f "$dir/$MARKER" ]] && remove_path "$dir"
  return 0
}

IFS=',' read -r -a selected <<< "$TOOLS"
for tool in "${selected[@]}"; do
  case "$tool" in
    claude) uninstall_claude ;;
    codex) uninstall_codex ;;
    cursor) uninstall_cursor ;;
    copilot) uninstall_copilot ;;
    *) echo "Unknown tool: $tool (expected claude, codex, cursor or copilot)" >&2; exit 2 ;;
  esac
done
