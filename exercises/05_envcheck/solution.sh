#!/usr/bin/env bash
# Reference answer for exercise 05.
set -euo pipefail

usage() {
  cat <<'HELP'
Usage: envcheck.sh [-q] [-f FILE] [NAME...]
Check that environment variables are set, without printing their values.
  -f FILE  read required names from FILE, one per line (# comments allowed)
  -q       print nothing for variables that are set
  -h       show this help
Exit status: 0 all set, 1 some missing, 2 usage problem.
HELP
}

die_usage() {
  echo "envcheck: $*" >&2
  echo "Try 'envcheck.sh -h'." >&2
  exit 2
}

# Appends the names in a file to the global array "names".
read_names_file() {
  local file="$1" line
  [[ -r "$file" ]] || die_usage "can't read $file"
  # No IFS= here, on purpose: read then trims spaces around the name for us. A space inside
  # it stays, so "API KEY" is rejected below instead of turning into APIKEY.
  while read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}" # drop a Windows line ending
    [[ -z "$line" || "$line" == "#"* ]] && continue
    names+=("$line")
  done <"$file"
}

main() {
  local quiet=0 opt name missing=0
  names=()
  local -A seen=() # associative array: needs Bash 4+

  # A leading colon makes getopts quiet, so we print our own messages.
  while getopts ":qf:h" opt; do
    case "$opt" in
      q) quiet=1 ;;
      f) read_names_file "$OPTARG" ;;
      h) usage; exit 0 ;;
      :) die_usage "-$OPTARG needs a value" ;;
      *) die_usage "unknown option -$OPTARG" ;;
    esac
  done
  shift $((OPTIND - 1))
  names+=("$@")

  ((${#names[@]} > 0)) || die_usage "no variable names given"

  # Check every name before looking at any value, so a typo fails fast with exit 2.
  for name in "${names[@]}"; do
    [[ "$name" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || die_usage "not a valid variable name: $name"
  done

  for name in "${names[@]}"; do
    [[ -n "${seen[$name]:-}" ]] && continue
    seen[$name]=1
    # ${!name:-} is the value of the variable named in $name, or empty if unset.
    # It is only tested, never printed.
    if [[ -n "${!name:-}" ]]; then
      ((quiet)) || echo "ok $name"
    else
      echo "missing $name" >&2
      missing=1
    fi
  done
  return "$missing"
}

main "$@"
