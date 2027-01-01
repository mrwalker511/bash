# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 05. Values are made-up secrets; none may appear in any output.

setup_env() {
  export API_KEY="sk-test-SECRET-123" DB_URL="postgres://u:SECRETPW@db/x"
  unset REGION EMPTY_ONE
  export EMPTY_ONE=""
}

test_all_set_exits_0() {
  setup_env
  run "$TARGET" API_KEY DB_URL
  assert_status 0
  assert_eq $'ok API_KEY\nok DB_URL' "$out"
  assert_eq "" "$err"
}

test_missing_and_empty_exit_1() {
  setup_env
  run "$TARGET" API_KEY REGION EMPTY_ONE
  assert_status 1
  assert_eq "ok API_KEY" "$out"
  assert_eq $'missing REGION\nmissing EMPTY_ONE' "$err"
}

test_never_prints_values() {
  setup_env
  run "$TARGET" API_KEY DB_URL REGION
  assert_contains "$out" "ok API_KEY"
  assert_not_contains "$out$err" "SECRET" "a value leaked into the output"
  run "$TARGET" -f /dev/null API_KEY
  assert_not_contains "$out$err" "SECRET" "a value leaked into the output"
}

test_quiet_hides_ok_lines() {
  setup_env
  run "$TARGET" -q API_KEY REGION
  assert_status 1
  assert_eq "" "$out"
  assert_eq "missing REGION" "$err"
}

test_names_from_file_then_args_once_each() {
  setup_env
  printf '%s\n' "# needed by the deploy" "" "DB_URL" "  API_KEY  " "DB_URL" >required.txt
  run "$TARGET" -f required.txt API_KEY REGION
  assert_status 1
  assert_eq $'ok DB_URL\nok API_KEY' "$out"
  assert_eq "missing REGION" "$err"
}

test_options_in_any_order() {
  setup_env
  printf 'API_KEY\n' >required.txt
  run "$TARGET" -f required.txt -q
  assert_status 0
  assert_eq "" "$out"
  run "$TARGET" -q -f required.txt
  assert_status 0
}

test_help_goes_to_stdout() {
  run "$TARGET" -h
  assert_status 0
  assert_contains "$out" "Usage"
}

test_usage_problems_exit_2() {
  setup_env
  run "$TARGET"
  assert_status 2
  assert_eq "" "$out"
  run "$TARGET" -x API_KEY
  assert_status 2
  run "$TARGET" -f
  assert_status 2
  run "$TARGET" -f no-such-file.txt
  assert_status 2
}

test_invalid_name_exits_2_before_checking() {
  setup_env
  run "$TARGET" API_KEY "2FAST" REGION
  assert_status 2
  assert_eq "" "$out" "nothing is checked when a name is invalid"
  assert_contains "$err" "2FAST"
  run "$TARGET" 'API_KEY;rm'
  assert_status 2
  printf 'API KEY\n' >required.txt
  run "$TARGET" -f required.txt
  assert_status 2 "a name with a space in it is not valid"
}
