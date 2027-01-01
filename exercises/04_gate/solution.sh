#!/usr/bin/env bash
# Reference answer for exercise 04.

usage() {
  echo "usage: ${0##*/} THRESHOLD RESULTS_FILE" >&2
  exit 2
}

(($# == 2)) || usage
threshold="$1"
file="$2"

# A regex match, not arithmetic: (( )) would happily evaluate "1+1" or a variable name.
if [[ ! "$threshold" =~ ^[0-9]+$ ]] || ((10#$threshold > 100)); then
  echo "THRESHOLD must be a whole number from 0 to 100, got: $threshold" >&2
  exit 2
fi
if [[ ! -r "$file" ]]; then
  echo "can't read results file: $file" >&2
  exit 2
fi

passed=0
total=0
n=0
# -r keeps backslashes as they are. "|| [[ -n $line ]]" handles a last line with no
# newline, which read reports as a failure even though it filled $line.
while IFS= read -r line || [[ -n "$line" ]]; do
  n=$((n + 1))
  [[ -z "${line//[[:space:]]/}" || "$line" == "#"* ]] && continue
  read -r _id result _rest <<<"$line"
  case "$result" in
    pass) passed=$((passed + 1)) ;;
    fail) ;;
    *)
      echo "line $n: unknown result '$result' (expected pass or fail)" >&2
      exit 2
      ;;
  esac
  total=$((total + 1))
done <"$file"

if ((total == 0)); then
  echo "no cases in $file" >&2
  exit 2
fi

percent=$((passed * 100 / total)) # Bash arithmetic is whole numbers only: this rounds down
# Multiply instead of dividing, so nothing is rounded and the comparison is exact.
if ((passed * 100 >= 10#$threshold * total)); then
  verdict=PASS
  code=0
else
  verdict=FAIL
  code=1
fi
echo "pass rate: $passed/$total ($percent%) threshold $((10#$threshold))%: $verdict"
exit "$code"
