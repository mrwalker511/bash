#!/usr/bin/env bash
# Reference answer for exercise 06.
set -euo pipefail

usage() {
  echo "usage: report.sh payers|errors|redact FILE" >&2
  exit 2
}

payers() {
  # -F, splits fields on commas. NR > 1 skips the header. sub() strips a \r left by
  # Windows line endings from the last field. Arrays in awk are keyed by any string.
  awk -F, '
    NR > 1 {
      sub(/\r$/, "", $5)
      claims[$2]++
      paid[$2] += $5
    }
    END {
      for (p in claims) printf "%s,%d,%.2f\n", p, claims[p], paid[p]
    }
  ' "$1" | LC_ALL=C sort -t, -k3,3 -rn
  # sort -t, splits on commas; -k3,3 sorts on field 3 only; -rn: as a number, descending.
  # LC_ALL=C: in some locales sort -n expects a comma as the decimal point.
}

errors() {
  # -r prints strings without quotes. // gives a fallback when the left side is null.
  jq -r 'select(.status == "error") | .error.code // "unknown"' "$1" \
    | sort | uniq -c \
    | sed 's/^ *//' \
    | LC_ALL=C sort -k1,1nr -k2
  # sed removes uniq's padding. Two sort keys: count as a number, descending; then
  # everything from field 2 on, alphabetical, so a code with a space in it works too.
}

redact() {
  # Portable ERE only. Instead of \b, the SSN pattern captures the character before and
  # after (or the start and end of the line) and puts them back with \1 and \2.
  # The SSN rule runs twice: in "123-45-6789 987-65-4321" the first match uses up the
  # space, so the second number has nothing before it to match until the next pass.
  local ssn='s/(^|[^0-9])[0-9]{3}-[0-9]{2}-[0-9]{4}([^0-9]|$)/\1[SSN]\2/g'
  sed -E \
    -e 's/[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]+/[EMAIL]/g' \
    -e "$ssn" -e "$ssn" \
    "$1"
}

(($# == 2)) || usage
[[ -r "$2" ]] || { echo "can't read $2" >&2; exit 2; }
case "$1" in
  payers) payers "$2" ;;
  errors) errors "$2" ;;
  redact) redact "$2" ;;
  *) usage ;;
esac
