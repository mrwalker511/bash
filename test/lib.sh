# shellcheck shell=bash
# Tiny test helpers, in plain Bash, so the training needs nothing beyond Bash itself.
#
# A test file defines functions whose names start with test_. run-tests.sh sources the
# file and runs each test function in its own subshell, with these helpers loaded, the
# variable TARGET set to the script under test, and a fresh empty directory in TMP.
# A test passes if its function returns without calling fail.

# run CMD [ARG...]: runs a command and keeps its stdout in $out, its stderr in $err
# and its exit status in $status, so a test can check all three.
run() {
  local errfile
  errfile="$(mktemp)"
  if out="$("$@" 2>"$errfile")"; then
    status=0
  else
    status=$?
  fi
  err="$(<"$errfile")"
  rm -f "$errfile"
}

# run_in DIR CMD [ARG...]: like run, but from inside DIR.
run_in() {
  local dir="$1"
  shift
  run _in_dir "$dir" "$@"
}
_in_dir() {
  cd "$1" || return 97
  shift
  "$@"
}

fail() {
  printf '    %s\n' "$@" >&2
  exit 1
}

assert_eq() { # expected actual [message]
  if [[ "$1" != "$2" ]]; then
    fail "${3:-values differ}" "expected: $(printf '%q' "$1")" "actual:   $(printf '%q' "$2")"
  fi
}

assert_status() { # expected-status [message]; checks $status from the last run
  if [[ "$status" != "$1" ]]; then
    fail "${2:-wrong exit status}" "expected exit status $1, got $status" \
      "stdout: $(printf '%q' "$out")" "stderr: $(printf '%q' "$err")"
  fi
}

assert_contains() { # haystack needle [message]
  if [[ "$1" != *"$2"* ]]; then
    fail "${3:-text not found}" "looked for: $(printf '%q' "$2")" "in:         $(printf '%q' "$1")"
  fi
}

assert_not_contains() { # haystack needle [message]
  if [[ "$1" == *"$2"* ]]; then
    fail "${3:-text should not be there}" "found:  $(printf '%q' "$2")" "in:     $(printf '%q' "$1")"
  fi
}

assert_file() { # path [message]
  [[ -f "$1" ]] || fail "${2:-missing file}" "no file at $1"
}

assert_no_file() { # path [message]
  [[ ! -e "$1" ]] || fail "${2:-file should not exist}" "found $1"
}
