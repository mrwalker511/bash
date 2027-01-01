#!/usr/bin/env bash
# Reference answer for exercise 08.
set -uo pipefail
# No set -e here: jobs are expected to fail sometimes, and we check every status ourselves.

usage() {
  echo "usage: ${0##*/} [-j N] CMD FILE..." >&2
  exit 2
}

workdir=""
# ShellCheck doesn't always see that "trap cleanup EXIT" calls this function, and newer
# versions warn with a different code than older ones, so turn off both.
# shellcheck disable=SC2317,SC2329
cleanup() {
  # Stop any jobs still running (jobs -p lists their process IDs), then delete our logs.
  local pids
  pids="$(jobs -p)"
  if [[ -n "$pids" ]]; then
    # shellcheck disable=SC2086 # split the list of IDs on purpose
    kill $pids 2>/dev/null
    wait 2>/dev/null
  fi
  [[ -n "$workdir" ]] && rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT # exit runs the EXIT trap, so cleanup happens once
trap 'exit 143' TERM

max=4
while getopts ":j:" opt; do
  case "$opt" in
    j) max="$OPTARG" ;;
    *) usage ;;
  esac
done
shift $((OPTIND - 1))
[[ "$max" =~ ^[1-9][0-9]*$ ]] || usage
(($# >= 2)) || usage
cmd="$1"
shift
files=("$@")

workdir="$(mktemp -d)"

for i in "${!files[@]}"; do
  # Wait for a free slot. jobs -rp lists running jobs; wait -n returns when any one ends.
  while (($(jobs -rp | wc -l) >= max)); do
    wait -n
  done
  # Each job is a subshell that runs CMD and records its exit status in a file, so we
  # don't have to match process IDs to files afterwards. Killing the subshell wouldn't
  # stop CMD itself, so the subshell passes a TERM on to it: CMD runs in the background
  # and the subshell waits, because wait (unlike a foreground command) lets a trap run.
  (
    trap 'kill "$child" 2>/dev/null; exit 143' TERM
    "$cmd" "${files[$i]}" >"$workdir/$i.log" 2>&1 &
    child=$!
    wait "$child"
    echo $? >"$workdir/$i.status"
  ) &
done
wait # for all the rest

failed=0
for i in "${!files[@]}"; do
  code="$(cat "$workdir/$i.status" 2>/dev/null || echo 127)"
  if [[ "$code" == 0 ]]; then
    echo "ok ${files[$i]}"
  else
    echo "FAIL ${files[$i]} (exit $code)"
    failed=1
  fi
done

for i in "${!files[@]}"; do
  code="$(cat "$workdir/$i.status" 2>/dev/null || echo 127)"
  if [[ "$code" != 0 ]]; then
    {
      echo "--- ${files[$i]}, last 5 lines ---"
      tail -n 5 "$workdir/$i.log"
    } >&2
  fi
done

exit "$failed"
