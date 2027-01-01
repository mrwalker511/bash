#!/usr/bin/env bash
# check-docs.sh: checks that the Markdown pages agree with the repo.
#   - every relative link points to a file that exists, and every #anchor to a heading
#   - every ```bash example parses (bash -n), without being run
#   - the test counts in the README and the lessons match the test files
#
# Usage: test/check-docs.sh
# Exit status: 0 if all is well, 1 if anything is wrong.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
problems=0
problem() {
  echo "$*" >&2
  problems=$((problems + 1))
}

# anchors FILE: the #anchors GitHub makes from the headings: lowercase, punctuation
# removed, spaces turned into dashes. Lines inside code blocks aren't headings.
anchors() {
  awk '/^ *```/ { code = !code; next } !code && /^#+ / { sub(/^#+ /, ""); print tolower($0) }' "$1" \
    | sed -E 's/\[([^]]*)\]\([^)]*\)/\1/g; s/[^a-z0-9 _-]//g; s/ /-/g'
}

pages=(README.md lessons/*.md docs/*.md)

for page in "${pages[@]}"; do
  while IFS= read -r link; do
    case "$link" in http://* | https://* | mailto:*) continue ;; esac
    path="${link%%#*}"
    target="$page"
    [[ -z "$path" ]] || target="$(dirname "$page")/$path"
    if [[ ! -e "$target" ]]; then
      problem "$page: broken link: $link"
    elif [[ "$link" == *"#"* ]] && ! grep -qxF -- "${link#*#}" <<<"$(anchors "$target")"; then
      problem "$page: no such heading: $link"
    fi
  done < <(grep -oE '\]\([^) ]+\)' "$page" | sed -E 's/^\]\(//; s/\)$//' || true)

  # Collect each bash block, without its indentation, and parse it.
  block=""
  start=0
  n=0
  while IFS= read -r line; do
    n=$((n + 1))
    if ((start == 0)); then
      if [[ "$line" =~ ^(\ *)\`\`\`bash$ ]]; then
        indent="${BASH_REMATCH[1]}"
        start=$n
        block=""
      fi
    elif [[ "$line" == "$indent"'```' ]]; then
      bash -n <<<"$block" 2>/dev/null || problem "$page line $start: this bash example doesn't parse"
      start=0
    else
      block+="${line#"$indent"}"$'\n'
    fi
  done <"$page"
done

total=0
for dir in exercises/[0-9]*/; do
  name="$(basename "$dir")"
  count="$(grep -c '^test_[a-z0-9_]*()' "$dir/test.sh")"
  total=$((total + count))
  grep -qF "\`$name\` ($count)" README.md || problem "README.md: $name has $count tests"
  lesson="$(grep -lF "./run-tests.sh $name" lessons/*.md | head -n 1)"
  grep -qF "$count passed, 0 failed" "$lesson" || problem "$lesson: $name has $count tests"
done
grep -qF "\`$total passed, 0 failed\`" README.md || problem "README.md: there are $total tests in all"

if ((problems > 0)); then
  echo "$problems problem(s) in the docs" >&2
  exit 1
fi
echo "docs ok: ${#pages[@]} pages, $total tests counted"
