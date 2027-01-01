#!/usr/bin/env bash
# fetch.sh: download a file safely, the way a deploy or data-load script should.
#
# Usage: fetch.sh [-r ATTEMPTS] [-s SHA256] URL DEST
#   -r ATTEMPTS  how many tries in all before giving up (default 3)
#   -s SHA256    the file's expected SHA-256; the download must match it
#
# What it promises:
#   - DEST is replaced only by a complete, verified download. The file is written to a
#     temporary name in DEST's folder, then renamed, and a rename within one filesystem
#     is atomic: readers see the old file or the new one, never half of one.
#   - Failed attempts are retried with exponential backoff: FETCH_BACKOFF seconds (default
#     1, fractions allowed), then twice that, and so on. An HTTP 4xx answer such as 404
#     isn't retried, because asking again won't change it; 408 and 429 are, because they
#     mean "try again later".
#   - A dead or stalled connection counts as a failed attempt; it can't hang the script.
#   - With -s, if DEST already matches the checksum, nothing is downloaded. Running it
#     twice is safe (idempotent).
#   - The temporary file is removed on every exit, including Ctrl-C and kill.
#   - Progress and errors go to standard error, so standard output stays clean.
#
# Exit status: 0 done, 1 download or checksum failed, 2 usage problem or missing tool,
# 130 or 143 if interrupted.
set -euo pipefail

readonly PROG="${0##*/}"
tmp=""

log() { printf '%s %s: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$PROG" "$*" >&2; }
die() { log "$1"; exit "${2:-1}"; }

usage() {
  echo "usage: $PROG [-r ATTEMPTS] [-s SHA256] URL DEST" >&2
  exit 2
}

# sha256 FILE: prints the hex digest. GNU coreutils has sha256sum; older macOS has only
# shasum (from Perl). Use whichever exists.
sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d ' ' -f 1
  else
    shasum -a 256 "$1" | cut -d ' ' -f 1
  fi
}

cleanup() {
  if [[ -n "$tmp" ]]; then
    rm -f -- "$tmp"
  fi
}
# EXIT runs on every normal exit. INT and TERM need their own traps so the script stops
# with the conventional status (128 + signal number) after cleaning up.
trap cleanup EXIT
trap 'cleanup; exit 130' INT
trap 'cleanup; exit 143' TERM

main() {
  local attempts=3 want="" opt
  while getopts ":r:s:" opt; do
    case "$opt" in
      r) attempts="$OPTARG" ;;
      s) want="$OPTARG" ;;
      *) usage ;;
    esac
  done
  shift $((OPTIND - 1))
  (($# == 2)) || usage
  local url="$1" dest="$2"

  [[ "$attempts" =~ ^[1-9][0-9]*$ ]] || die "-r must be a whole number of 1 or more" 2
  if [[ -n "$want" ]]; then
    want="$(printf '%s' "$want" | tr 'A-F' 'a-f')"
    [[ "$want" =~ ^[0-9a-f]{64}$ ]] || die "-s must be 64 hex characters" 2
  fi
  command -v curl >/dev/null 2>&1 || die "curl is not installed" 2
  # mv would put the file inside a folder, under its temporary name.
  [[ ! -d "$dest" && "$dest" != */ ]] || die "DEST must be a file name, not a folder: $dest" 2

  local dir
  dir="$(dirname -- "$dest")"
  [[ -d "$dir" && -w "$dir" ]] || die "can't write to folder $dir" 2

  if [[ -n "$want" && -f "$dest" && "$(sha256 "$dest")" == "$want" ]]; then
    log "$dest is already up to date"
    return 0
  fi

  # Same folder as DEST, so the final mv is a rename, not a copy across filesystems.
  tmp="$(mktemp "$dir/.${dest##*/}.XXXXXX")"

  local n delay="${FETCH_BACKOFF:-1}" code http
  [[ "$delay" =~ ^[0-9]+([.][0-9]+)?$ ]] || die "FETCH_BACKOFF must be a number of seconds" 2
  for ((n = 1; n <= attempts; n++)); do
    # Inside an if, a failing curl doesn't trigger set -e; we handle it ourselves.
    # -f: fail on HTTP errors instead of saving the error page. -sS: quiet, but still
    # show errors. -L: follow redirects. --speed-limit and --speed-time: give up when less
    # than 1 byte per second arrives for 60 seconds. That catches a stalled connection
    # without capping how long a big file may take, as --max-time would.
    # -w prints the HTTP status, which we capture (000 when there was no HTTP answer).
    if http="$(curl -fsSL --connect-timeout 10 --speed-limit 1 --speed-time 60 \
      -w '%{http_code}' -o "$tmp" -- "$url")"; then
      break
    else
      code=$?
    fi
    case "$http" in
      408 | 429) ;; # timeout, too many requests: worth another try
      4??) die "$url answered HTTP $http; not retrying" ;;
    esac
    if ((n == attempts)); then
      die "giving up on $url after $attempts attempts (curl exit $code)"
    fi
    log "attempt $n/$attempts failed (curl exit $code); retrying in ${delay}s"
    # Sleep in the background and wait for it: Bash runs a trap only after a foreground
    # command finishes, but it interrupts wait as soon as a signal arrives.
    sleep "$delay" &
    wait $!
    # Bash arithmetic is whole numbers only, and the wait may be 0.5 s, so awk doubles it.
    delay="$(awk -v d="$delay" 'BEGIN { print d * 2 }')"
  done

  if [[ -n "$want" ]]; then
    local got
    got="$(sha256 "$tmp")"
    [[ "$got" == "$want" ]] || die "checksum mismatch for $url: expected $want, got $got"
  fi

  chmod 644 "$tmp" # mktemp creates files readable only by you
  mv -f -- "$tmp" "$dest"
  tmp=""
  log "saved $dest"
}

main "$@"
