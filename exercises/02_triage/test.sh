# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 02.

test_top_three_from_sample_log() {
  run "$TARGET" <"$EXERCISE_DIR/data/app.log"
  assert_status 0
  assert_eq $'9 payments: connection refused\n5 auth: token expired\n3 export: disk full' "$out"
}

test_ignores_warn_and_info() {
  printf '%s\n' \
    "2026-12-14T09:00:01Z WARN db: slow" \
    "2026-12-14T09:00:02Z WARN db: slow" \
    "2026-12-14T09:00:03Z ERROR db: down" \
    "2026-12-14T09:00:04Z INFO retrying ERROR-prone job" >log
  run "$TARGET" <log
  assert_eq "1 db: down" "$out"
}

test_keeps_whole_message_with_spaces() {
  printf '%s\n' \
    "2026-12-14T09:00:01Z ERROR export: permission denied on /data/out" \
    "2026-12-14T09:00:02Z ERROR export: permission denied on /data/out" >log
  run "$TARGET" <log
  assert_eq "2 export: permission denied on /data/out" "$out"
}

test_no_errors_prints_nothing_and_succeeds() {
  printf '%s\n' "2026-12-14T09:00:01Z INFO all good" >log
  run "$TARGET" <log
  assert_status 0
  assert_eq "" "$out"
}

test_reads_from_a_pipe() {
  run bash -c 'grep -v auth "$1" | "$2"' _ "$EXERCISE_DIR/data/app.log" "$TARGET"
  assert_eq $'9 payments: connection refused\n3 export: disk full\n1 export: permission denied on /data/out' "$out"
}
