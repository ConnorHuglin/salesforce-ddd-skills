# User-level install locations and helpers shared by install.sh and uninstall.sh. Source only.

CLAUDE_HOME="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"
AGENTS_SKILLS="${AGENTS_SKILLS_DIR:-$HOME/.agents/skills}"
COPILOT_INSTRUCTIONS="${COPILOT_INSTRUCTIONS_DIR:-$HOME/.copilot/instructions}"
CURSOR_PLUGINS="${CURSOR_PLUGINS_DIR:-$HOME/.cursor/plugins/local}"
CURSOR_PLUGIN_NAME="salesforce-ddd"

# Marks folders this repo installed, so install never overwrites and uninstall never removes anything else.
MARKER=".installed-by-salesforce-ddd-skills"

BLOCK_START="<!-- salesforce-ddd:start -->"
BLOCK_END="<!-- salesforce-ddd:end -->"

# Prints a comma-separated list of tools that appear to be installed.
detect_tools() {
  local found=()
  { [[ -d "$CLAUDE_HOME" ]] || command -v claude > /dev/null 2>&1; } && found+=(claude)
  { [[ -d "$CODEX_DIR" ]] || command -v codex > /dev/null 2>&1; } && found+=(codex)
  [[ -d "$HOME/.cursor" ]] && found+=(cursor)
  { [[ -d "$HOME/.copilot" || -d "$HOME/.vscode" ]] || command -v copilot > /dev/null 2>&1; } && found+=(copilot)
  local IFS=','
  printf '%s' "${found[*]:-}"
}

# Prints the file without the managed block and without the blank lines left behind at its end.
remove_managed_block() {
  awk -v start="$BLOCK_START" -v end="$BLOCK_END" '
    $0 == start { skip = 1; next }
    skip && $0 == end { skip = 0; next }
    !skip { lines[++n] = $0 }
    END {
      while (n > 0 && lines[n] ~ /^[[:space:]]*$/) n--
      for (i = 1; i <= n; i++) print lines[i]
    }' "$1"
}
