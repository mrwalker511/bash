#!/usr/bin/env bash
# preflight.sh: check that a customer's machine is ready before you install or deploy.
#
# Usage: preflight.sh [-q] CHECKS_FILE
#   -q  print only failures, warnings and the summary
#
# CHECKS_FILE lists one check per line. Blank lines and # comments are skipped.
#   tool NAME [MIN_VERSION]   NAME is on PATH, and its --version is at least MIN_VERSION
#   env NAME                  environment variable NAME is set and not empty
#   disk PATH MIN_MB          the filesystem holding PATH has at least MIN_MB MB free
#   writable DIR              DIR exists and you can write to it
#   url URL                   URL answers over HTTP(S) within 5 seconds (any status)
#
# Prints one line per check (PASS, WARN or FAIL), then a summary. Never prints the value
# of an environment variable. A tool whose version can't be read gets a WARN, and so does
# a url check on a machine without curl.
# Exit status: 0 no failures, 1 at least one FAIL, 2 usage or checks-file problem
# (including a file with no checks in it: checking nothing must not look like success).
#
# Why this is still Bash at this length: it runs before anything else is installed, so it
# can't assume Python or any other language is there.
set -euo pipefail

readonly PROG="${0##*/}"
quiet=0
passes=0
fails=0
warns=0

usage() {
  echo "usage: $PROG [-q] CHECKS_FILE" >&2
  exit 2
}

report() { # LEVEL MESSAGE
  case "$1" in
    PASS) passes=$((passes + 1)); ((quiet)) && return 0 ;;
    WARN) warns=$((warns + 1)) ;;
    FAIL) fails=$((fails + 1)) ;;
  esac
  printf '%-4s %s\n' "$1" "$2"
}

# version_ge A B: true when version A is at least version B, comparing each dot-separated
# part as a number (so 2.10 is newer than 2.9, which a plain string compare gets wrong).
version_ge() {
  local IFS=.
  local -a a b
  read -r -a a <<<"$1"
  read -r -a b <<<"$2"
  local i n=${#a[@]}
  if ((${#b[@]} > n)); then n=${#b[@]}; fi
  for ((i = 0; i < n; i++)); do
    local x="${a[i]:-0}" y="${b[i]:-0}"
    ((10#$x > 10#$y)) && return 0
    ((10#$x < 10#$y)) && return 1
  done
  return 0
}

check_tool() { # NAME [MIN]
  local name="$1" min="${2:-}" line version
  if ! command -v "$name" >/dev/null 2>&1; then
    report FAIL "tool $name: not found on PATH"
    return
  fi
  if [[ -z "$min" ]]; then
    report PASS "tool $name"
    return
  fi
  # The first x.y or x.y.z on the first line of --version output: "git version 2.43.0",
  # "Docker version 27.3.1, build ce12230", "v26.1.0" all work.
  line="$("$name" --version </dev/null 2>&1 | head -n 1 || true)"
  version="$(grep -Eo '[0-9]+(\.[0-9]+)+' <<<"$line" | head -n 1 || true)"
  if [[ -z "$version" ]]; then
    report WARN "tool $name: can't read a version from '$line'"
  elif version_ge "$version" "$min"; then
    report PASS "tool $name $version (need $min)"
  else
    report FAIL "tool $name $version is older than $min"
  fi
}

check_env() { # NAME
  if [[ -n "${!1:-}" ]]; then
    report PASS "env $1 is set"
  else
    report FAIL "env $1 is not set"
  fi
}

check_disk() { # PATH MIN_MB
  local path="$1" min_mb=$((10#$2)) free_kb # 10#: a leading zero doesn't mean octal
  # -P: the POSIX output format, one line per filesystem; -k: sizes in 1024-byte blocks.
  # Both work the same on Linux and macOS. Field 4 of line 2 is the space available.
  if ! free_kb="$(df -Pk -- "$path" 2>/dev/null | awk 'NR == 2 { print $4 }')" || [[ -z "$free_kb" ]]; then
    report FAIL "disk $path: can't read free space (does the path exist?)"
  elif ((free_kb >= min_mb * 1024)); then
    report PASS "disk $path: $((free_kb / 1024)) MB free (need $min_mb)"
  else
    report FAIL "disk $path: $((free_kb / 1024)) MB free, need $min_mb"
  fi
}

check_writable() { # DIR
  if [[ -d "$1" && -w "$1" ]]; then
    report PASS "writable $1"
  else
    report FAIL "writable $1: missing or not writable"
  fi
}

check_url() { # URL
  local code
  if ! command -v curl >/dev/null 2>&1; then
    report WARN "url $1: skipped, curl is not installed"
    return
  fi
  # -o /dev/null drops the body; -w prints the HTTP status, or 000 if nothing answered.
  code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 5 -- "$1" 2>/dev/null || true)"
  if [[ -n "$code" && "$code" != "000" ]]; then
    report PASS "url $1 answered ($code)"
  else
    report FAIL "url $1: no answer within 5 seconds"
  fi
}

main() {
  local opt
  while getopts ":q" opt; do
    case "$opt" in
      q) quiet=1 ;;
      *) usage ;;
    esac
  done
  shift $((OPTIND - 1))
  (($# == 1)) || usage
  local file="$1"
  [[ -r "$file" && ! -d "$file" ]] || { echo "$PROG: can't read $file" >&2; exit 2; }

  # Read every check first and stop on a bad line before running anything.
  local -a checks=()
  local line n=0 kind
  local -a f
  while IFS= read -r line || [[ -n "$line" ]]; do
    n=$((n + 1))
    line="${line%%#*}" # drop a comment
    read -r -a f <<<"$line"
    ((${#f[@]} == 0)) && continue
    kind="${f[0]}"
    case "$kind:${#f[@]}" in
      tool:2 | tool:3 | env:2 | disk:3 | writable:2 | url:2) ;;
      *)
        echo "$PROG: $file line $n: can't understand '$line'" >&2
        exit 2
        ;;
    esac
    if [[ "$kind" == env && ! "${f[1]}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
      echo "$PROG: $file line $n: not a variable name: ${f[1]}" >&2
      exit 2
    fi
    if [[ "$kind" == disk && ! "${f[2]}" =~ ^[0-9]+$ ]]; then
      echo "$PROG: $file line $n: MIN_MB must be a whole number" >&2
      exit 2
    fi
    if [[ "$kind" == tool && ${#f[@]} == 3 && ! "${f[2]}" =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
      echo "$PROG: $file line $n: not a version: ${f[2]}" >&2
      exit 2
    fi
    checks+=("$line")
  done <"$file"

  if ((${#checks[@]} == 0)); then
    echo "$PROG: no checks in $file" >&2
    exit 2
  fi

  for line in "${checks[@]}"; do
    read -r -a f <<<"$line"
    case "${f[0]}" in
      tool) check_tool "${f[1]}" "${f[2]:-}" ;;
      env) check_env "${f[1]}" ;;
      disk) check_disk "${f[1]}" "${f[2]}" ;;
      writable) check_writable "${f[1]}" ;;
      url) check_url "${f[1]}" ;;
    esac
  done

  echo "preflight: $passes passed, $fails failed, $warns warnings"
  ((fails == 0))
}

main "$@"
