# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 08. The job command is a small script that sleeps, prints some lines,
# and fails for any file whose name contains "bad".

make_job() {
  mkdir -p bin in
  cat >bin/job <<'JOB'
#!/usr/bin/env bash
for n in 1 2 3 4 5 6 7; do echo "$1 line $n"; done
sleep "${JOB_SLEEP:-0}"
case "$1" in *bad*) echo "boom on $1" >&2; exit 3 ;; esac
exit 0
JOB
  chmod +x bin/job
  touch "in/a.txt" "in/b c.txt" "in/bad one.txt" "in/d.txt"
}

ms_since() { awk -v a="$1" -v b="$EPOCHREALTIME" 'BEGIN { printf "%d", (b - a) * 1000 }'; }

test_all_ok() {
  make_job
  run "$TARGET" bin/job in/a.txt "in/b c.txt"
  assert_status 0
  assert_eq $'ok in/a.txt\nok in/b c.txt' "$out"
  assert_eq "" "$err"
}

test_failure_reported_in_order() {
  make_job
  run "$TARGET" -j 2 bin/job in/a.txt "in/bad one.txt" "in/b c.txt" in/d.txt
  assert_status 1
  assert_eq $'ok in/a.txt\nFAIL in/bad one.txt (exit 3)\nok in/b c.txt\nok in/d.txt' "$out"
}

test_failed_job_shows_last_five_lines() {
  make_job
  run "$TARGET" bin/job "in/bad one.txt"
  assert_contains "$err" "boom on in/bad one.txt"
  assert_contains "$err" "line 7"
  assert_not_contains "$err" "line 3" "only the last 5 lines"
  assert_not_contains "$out" "line" "job output must not reach standard output"
}

test_runs_in_parallel() {
  make_job
  local start
  start=$EPOCHREALTIME
  JOB_SLEEP=0.6 run "$TARGET" -j 4 bin/job in/a.txt "in/b c.txt" in/d.txt in/a.txt
  assert_status 0
  local t
  t=$(ms_since "$start")
  ((t < 1800)) || fail "4 jobs of 0.6 s with -j 4 should take about 0.6 s, took ${t} ms"
}

test_respects_the_limit() {
  make_job
  local start
  start=$EPOCHREALTIME
  JOB_SLEEP=0.4 run "$TARGET" -j 1 bin/job in/a.txt "in/b c.txt" in/d.txt
  assert_status 0
  local t
  t=$(ms_since "$start")
  ((t >= 1150)) || fail "3 jobs of 0.4 s with -j 1 must run one at a time, took only ${t} ms"
}

test_usage_errors() {
  make_job
  run "$TARGET" bin/job
  assert_status 2
  run "$TARGET"
  assert_status 2
  run "$TARGET" -j 0 bin/job in/a.txt
  assert_status 2
  run "$TARGET" -j x bin/job in/a.txt
  assert_status 2
  run "$TARGET" -q bin/job in/a.txt
  assert_status 2
}

test_term_stops_running_jobs() {
  make_job
  mkdir -p marks
  cat >bin/slow <<SLOW
#!/usr/bin/env bash
sleep 3
touch "$PWD/marks/finished"
SLOW
  chmod +x bin/slow
  local pid code
  "$TARGET" -j 2 bin/slow in/a.txt in/d.txt >/dev/null 2>&1 &
  pid=$!
  sleep 0.5
  kill -TERM "$pid" 2>/dev/null
  wait "$pid"
  code=$?
  assert_eq "143" "$code"
  sleep 3.2
  assert_no_file marks/finished "the jobs should have been stopped"
}
