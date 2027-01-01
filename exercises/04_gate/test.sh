# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 04.

results() { printf '%s\n' "$@" >results.txt; }

test_pass_above_threshold() {
  results "d-001 pass" "d-002 pass" "d-003 pass" "d-004 fail"
  run "$TARGET" 70 results.txt
  assert_status 0
  assert_eq "pass rate: 3/4 (75%) threshold 70%: PASS" "$out"
}

test_fail_below_threshold() {
  results "d-001 pass" "d-002 fail" "d-003 fail"
  run "$TARGET" 50 results.txt
  assert_status 1
  assert_eq "pass rate: 1/3 (33%) threshold 50%: FAIL" "$out"
}

test_exactly_at_threshold_passes() {
  results "a pass" "b pass" "c pass" "d pass" "e fail"
  run "$TARGET" 80 results.txt
  assert_status 0 "4/5 is exactly 80%, so it passes"
}

test_never_rounds_up_to_the_threshold() {
  # 2/3 is 66.67%, shown as 66%. It passes a 66 threshold and must fail 67, which a gate
  # that rounds to the nearest whole percent would let through.
  results "a pass" "b pass" "c fail"
  run "$TARGET" 66 results.txt
  assert_status 0
  assert_eq "pass rate: 2/3 (66%) threshold 66%: PASS" "$out"
  run "$TARGET" 67 results.txt
  assert_status 1
}

test_skips_comments_and_blank_lines() {
  results "# run 2026-12-14" "" "a pass" "   " "# a note" "b fail"
  run "$TARGET" 50 results.txt
  assert_status 0
  assert_eq "pass rate: 1/2 (50%) threshold 50%: PASS" "$out"
}

test_last_line_without_newline_counts() {
  printf 'a pass\nb fail' >results.txt
  run "$TARGET" 60 results.txt
  assert_eq "pass rate: 1/2 (50%) threshold 60%: FAIL" "$out"
  assert_status 1
}

test_usage_errors_exit_2() {
  results "a pass"
  run "$TARGET"
  assert_status 2
  assert_eq "" "$out" "usage errors print nothing on standard output"
  [[ -n "$err" ]] || fail "expected a message on standard error"
  run "$TARGET" 80
  assert_status 2
  run "$TARGET" 80 results.txt extra
  assert_status 2
}

test_bad_threshold_exits_2() {
  results "a pass"
  for bad in abc 101 -5 "8 0" "1+1" 80.5 ""; do
    run "$TARGET" "$bad" results.txt
    assert_status 2 "threshold $(printf '%q' "$bad") should be rejected"
    assert_eq "" "$out"
  done
}

test_missing_file_exits_2() {
  run "$TARGET" 80 no-such-file.txt
  assert_status 2
  assert_contains "$err" "no-such-file.txt"
}

test_unknown_result_names_the_line() {
  results "a pass" "# comment" "b PASSED"
  run "$TARGET" 80 results.txt
  assert_status 2
  assert_contains "$err" "line 3"
  assert_eq "" "$out"
}

test_no_cases_exits_2() {
  results "# nothing yet" ""
  run "$TARGET" 80 results.txt
  assert_status 2
}

test_zero_threshold_always_passes() {
  results "a fail"
  run "$TARGET" 0 results.txt
  assert_status 0
  assert_eq "pass rate: 0/1 (0%) threshold 0%: PASS" "$out"
}
