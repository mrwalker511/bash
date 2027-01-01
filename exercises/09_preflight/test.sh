# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 09. Fake tools on PATH print known versions, so results don't depend
# on what's installed on the machine running the tests.

fake_tool() { # NAME VERSION_LINE
  mkdir -p fakebin
  printf '#!/bin/sh\necho "%s"\n' "$2" >"fakebin/$1"
  chmod +x "fakebin/$1"
}

setup() {
  fake_tool git "git version 2.43.0"
  fake_tool docker "Docker version 27.3.1, build ce12230"
  fake_tool node "v26.1.0"
  fake_tool oldjq "jq-1.6"
  fake_tool weird "no version here"
  fake_tool tenth "tool 2.10.1"
  PATH="$PWD/fakebin:$PATH"
  export API_KEY="sk-SECRET-value"
  unset MISSING_VAR
  mkdir -p data
}

checks() { printf '%s\n' "$@" >checks.txt; }

test_all_pass() {
  setup
  checks "# tools" "tool git 2.30" "tool docker 24" "" "env API_KEY" "writable data" "disk . 1"
  run "$TARGET" checks.txt
  assert_status 0
  assert_contains "$out" "preflight: 5 passed, 0 failed, 0 warnings"
  local lines
  lines="$(grep -c '^PASS ' <<<"$out")"
  assert_eq "5" "$lines" "one PASS line per check"
}

test_versions_compare_as_numbers() {
  setup
  checks "tool tenth 2.9" "tool node 26.0.5" "tool git 2.43" "tool git 2.43.0.0"
  run "$TARGET" checks.txt
  assert_status 0 "2.10.1 >= 2.9, 26.1.0 >= 26.0.5, and equal versions pass"
}

test_old_version_fails() {
  setup
  checks "tool git 2.44" "tool oldjq 1.7"
  run "$TARGET" checks.txt
  assert_status 1
  assert_eq "2" "$(grep -c '^FAIL ' <<<"$out")"
  assert_contains "$out" "preflight: 0 passed, 2 failed, 0 warnings"
}

test_missing_tool_fails() {
  setup
  checks "tool definitely-not-installed-xyz"
  run "$TARGET" checks.txt
  assert_status 1
  assert_contains "$out" "FAIL "
}

test_unreadable_version_is_a_warning() {
  setup
  checks "tool weird 1.0" "tool weird"
  run "$TARGET" checks.txt
  assert_status 0 "a warning alone doesn't fail the preflight"
  assert_contains "$out" "preflight: 1 passed, 0 failed, 1 warnings"
  assert_contains "$out" "WARN "
}

test_env_never_prints_values() {
  setup
  export EMPTY_VAR=""
  checks "env API_KEY" "env MISSING_VAR" "env EMPTY_VAR"
  run "$TARGET" checks.txt
  assert_status 1
  assert_not_contains "$out$err" "SECRET"
  assert_contains "$out" "preflight: 1 passed, 2 failed, 0 warnings"
}

test_disk_and_writable() {
  setup
  checks "disk . 08"
  run "$TARGET" checks.txt
  assert_status 0 "08 means 8, not a bad octal number"
  checks "disk . 999999999" "writable no-such-dir" "disk no-such-dir/x 1"
  run "$TARGET" checks.txt
  assert_status 1
  assert_contains "$out" "preflight: 0 passed, 3 failed, 0 warnings"
}

test_url_uses_curl() {
  setup
  printf '#!/bin/sh\necho 200\n' >fakebin/curl
  chmod +x fakebin/curl
  checks "url https://api.example.com/health"
  run "$TARGET" checks.txt
  assert_status 0
  printf '#!/bin/sh\necho 000\nexit 28\n' >fakebin/curl
  run "$TARGET" checks.txt
  assert_status 1
}

test_url_without_curl_is_a_warning() {
  setup
  # A PATH with only the fake tools and the basics preflight needs, and no curl.
  mkdir -p minbin
  local t
  for t in bash awk grep head df cat dirname; do ln -s "$(command -v "$t")" "minbin/$t"; done
  checks "url https://api.example.com/health"
  run env PATH="$PWD/minbin" "$TARGET" checks.txt
  assert_status 0 "a skipped url check is a warning, not a failure"
  assert_contains "$out" "WARN "
  assert_contains "$out" "preflight: 0 passed, 0 failed, 1 warnings"
}

test_quiet_hides_passes_only() {
  setup
  checks "tool git" "env MISSING_VAR" "tool weird 1"
  run "$TARGET" -q checks.txt
  assert_status 1
  assert_not_contains "$out" "PASS "
  assert_contains "$out" "FAIL "
  assert_contains "$out" "WARN "
  assert_contains "$out" "preflight: 1 passed, 1 failed, 1 warnings"
}

test_comments_at_end_of_line() {
  setup
  checks "tool git 2.30   # we use worktrees" "env API_KEY # from the vault"
  run "$TARGET" checks.txt
  assert_status 0
}

test_bad_lines_stop_before_any_check() {
  setup
  for bad in "tool" "tool git 2.30 extra" "service nginx" "env 9LIVES" "disk . lots" "tool git two"; do
    checks "tool git" "$bad"
    run "$TARGET" checks.txt
    assert_status 2 "line '$bad' should be rejected"
    assert_eq "" "$out" "nothing runs when the file has a bad line"
    assert_contains "$err" "line 2"
  done
}

test_no_checks_is_a_usage_problem() {
  setup
  checks "# nothing yet" ""
  run "$TARGET" checks.txt
  assert_status 2 "checking nothing must not look like success"
  assert_eq "" "$out"
  run "$TARGET" data
  assert_status 2 "a folder isn't a checks file"
}

test_usage_errors() {
  setup
  run "$TARGET"
  assert_status 2
  run "$TARGET" no-such-file.txt
  assert_status 2
  checks "tool git"
  run "$TARGET" -x checks.txt
  assert_status 2
  run "$TARGET" checks.txt checks.txt
  assert_status 2
}
