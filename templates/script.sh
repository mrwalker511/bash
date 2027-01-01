#!/usr/bin/env bash
# NAME: one line on what this script does.
#
# Usage: NAME [-n] [-v] ARG...
#   -n  dry run: print what would change, change nothing
#   -v  verbose: log more detail to standard error
#   -h  show this help
#
# Exit status: 0 success, 1 failure, 2 usage problem.

# This is the training's starting point for a production script (module B7). Copy it, rename
# it, replace NAME and the body of main, and delete what you don't use. Keep it passing
# ShellCheck. If it grows past about 100 lines or its logic gets complicated, consider
# rewriting it in Python; module B8 covers that decision.

# Strict mode. -e: exit when a command fails (with exceptions; module B7 lists them).
# -u: an unset variable is an error, not an empty string. -o pipefail: a pipeline fails
# if any command in it fails, not only the last one.
set -euo pipefail

readonly PROG="${0##*/}"
dry_run=0
verbose=0
tmpdir=""

log() { printf '%s %s: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$PROG" "$*" >&2; }
debug() { if ((verbose)); then log "$@"; fi; }
die() { log "error: $1"; exit "${2:-1}"; }

usage() {
  # Prints the first comment block of this file (up to the first blank line), without
  # the leading "# ", so the help text and the header can't drift apart.
  sed -n '2,/^$/s/^# \{0,1\}//p' "$0"
}

# run CMD...: runs a command, or only logs it in dry-run mode. Use it for every command
# that changes something, so -n is trustworthy.
run() {
  if ((dry_run)); then
    log "dry run:$(printf ' %q' "$@")"
  else
    debug "running:$(printf ' %q' "$@")"
    "$@"
  fi
}

need() { # need CMD...: stop early, with a clear message, if a tool is missing
  local cmd
  for cmd in "$@"; do
    command -v "$cmd" >/dev/null 2>&1 || die "$cmd is required but not installed" 2
  done
}

cleanup() {
  if [[ -n "$tmpdir" ]]; then
    rm -rf -- "$tmpdir"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT  # exit runs the EXIT trap, so cleanup happens once
trap 'exit 143' TERM

main() {
  local opt
  while getopts ":nvh" opt; do
    case "$opt" in
      n) dry_run=1 ;;
      v) verbose=1 ;;
      h) usage; exit 0 ;;
      *) usage >&2; exit 2 ;;
    esac
  done
  shift $((OPTIND - 1))
  (($# >= 1)) || { usage >&2; exit 2; }

  need mktemp
  tmpdir="$(mktemp -d)"
  debug "working in $tmpdir"

  local arg
  for arg in "$@"; do
    run touch -- "$tmpdir/${arg##*/}" # replace with the real work
  done
  log "done: $# item(s)"
}

main "$@"
