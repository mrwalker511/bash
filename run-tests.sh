#!/usr/bin/env bash
# Runs the Bash training's tests.
#
# Usage:
#   ./run-tests.sh 04_gate          # your answer to one exercise
#   ./run-tests.sh 04_gate -k usage # only the tests whose names contain "usage"
#   ./run-tests.sh --solutions      # every exercise, against the reference answers
#   ./run-tests.sh                  # every exercise, against your answers
#
# Exit status: 0 if every test passed, 1 if any failed, 2 on a usage error or if no test ran.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ((BASH_VERSINFO[0] < 5)); then
  echo "This training needs Bash 5 or newer; this is Bash $BASH_VERSION." >&2
  echo "On a Mac: brew install bash, open a new terminal, and check 'bash --version'." >&2
  exit 2
fi

solutions=0
filter=""
names=()
while (($# > 0)); do
  case "$1" in
    --solutions) solutions=1 ;;
    -k)
      [[ $# -ge 2 ]] || { echo "usage: -k needs a word" >&2; exit 2; }
      filter="$2"
      shift
      ;;
    -h | --help)
      sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) names+=("${1%/}") ;;
  esac
  shift
done

if ((${#names[@]} == 0)); then
  for dir in "$here"/exercises/[0-9]*/; do
    dir="${dir%/}"
    names+=("${dir##*/}")
  done
fi

passed=0
failed=0
for name in "${names[@]}"; do
  dir="$here/exercises/$name"
  if [[ ! -f "$dir/test.sh" ]]; then
    echo "no exercise called $name (see exercises/)" >&2
    exit 2
  fi
  if ((solutions)); then
    target="$dir/solution.sh"
  else
    target="$dir/${name#[0-9][0-9]_}.sh"
  fi
  echo "$name ($( ((solutions)) && echo solution || echo your answer))"

  # List the test functions the file defines, without running anything yet.
  mapfile -t tests < <(
    bash -c 'source "$1" >/dev/null 2>&1; declare -F' _ "$dir/test.sh" \
      | awk '$3 ~ /^test_/ { print $3 }'
  )
  for t in "${tests[@]}"; do
    [[ "$t" == *"$filter"* ]] || continue
    tmp="$(mktemp -d)"
    log="$(mktemp)"
    if (
      # Each test runs in its own subshell, so a failed test can't affect the next one.
      export TARGET="$target" EXERCISE_DIR="$dir" TMP="$tmp"
      # shellcheck source=test/lib.sh
      source "$here/test/lib.sh"
      # shellcheck disable=SC1090,SC1091
      source "$dir/test.sh"
      cd "$tmp" || exit 1
      "$t"
    ) >"$log" 2>&1; then
      echo "  ok    $t"
      passed=$((passed + 1))
    else
      echo "  FAIL  $t"
      cat "$log"
      failed=$((failed + 1))
    fi
    rm -rf "$tmp" "$log"
  done
done

echo
echo "$passed passed, $failed failed"
if ((passed + failed == 0)); then
  echo "no tests ran${filter:+: no test name contains \"$filter\"}" >&2
  exit 2
fi
((failed == 0))
