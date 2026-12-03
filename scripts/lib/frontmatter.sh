# Frontmatter helpers shared by the build, check, install and CI review scripts.
# Source this file; it defines functions only. Must stay compatible with macOS bash 3.2.

strip_frontmatter() {
  awk 'NR == 1 && /^---[[:space:]]*$/ { fm = 1; next }
       fm && /^---[[:space:]]*$/ { fm = 0; next }
       !fm' "$1"
}

frontmatter_value() {
  awk -v key="$2" 'NR == 1 && /^---[[:space:]]*$/ { fm = 1; next }
       fm && /^---[[:space:]]*$/ { exit }
       fm && index($0, key ":") == 1 {
         sub("^" key ":[[:space:]]*", "")
         gsub(/^["'\'']|["'\'']$/, "")
         print
         exit
       }' "$1"
}

# Prints one glob per line from a rule's comma-separated `globs` value.
rule_globs() {
  local raw glob parts
  raw="$(frontmatter_value "$1" globs)"
  [[ -n "$raw" ]] || return 0
  IFS=',' read -r -a parts <<< "$raw"
  for glob in "${parts[@]}"; do
    glob="${glob#"${glob%%[![:space:]]*}"}"
    glob="${glob%"${glob##*[![:space:]]}"}"
    [[ -n "$glob" ]] && printf '%s\n' "$glob"
  done
}

rule_is_always() {
  [[ "$(frontmatter_value "$1" alwaysApply)" == "true" ]]
}
