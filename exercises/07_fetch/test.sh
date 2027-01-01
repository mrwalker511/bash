# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 07. Downloads use file:// URLs, which curl reads like any other URL.
# To test retries, a fake curl on PATH fails a set number of times first.

export FETCH_BACKOFF=0

sha_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d ' ' -f 1; else shasum -a 256 "$1" | cut -d ' ' -f 1; fi
}

make_source() {
  mkdir -p src out
  printf 'claim_id,payer\nc-1,Medicaid\n' >src/claims.csv
  url="file://$PWD/src/claims.csv"
}

# A fake curl: fails $FAKE_FAILS times, counting in a file, then hands over to the real
# curl. It fails with exit 7 ("couldn't connect") or, when $FAKE_HTTP is set, the way
# curl -f does for that HTTP status: exit 22, and the status printed where -w asks for it.
# Every call is logged to fakebin/calls.
make_flaky_curl() {
  local real
  real="$(command -v curl)"
  mkdir -p fakebin
  echo 0 >fakebin/count
  cat >fakebin/curl <<FAKE
#!/usr/bin/env bash
echo "\$*" >>"$PWD/fakebin/calls"
n=\$((\$(cat "$PWD/fakebin/count") + 1))
echo "\$n" >"$PWD/fakebin/count"
if ((n <= \${FAKE_FAILS:-0})); then
  code="\${FAKE_HTTP:-000}"
  for arg in "\$@"; do
    case "\$arg" in
      *%{http_code}* | *%{response_code}*)
        arg="\${arg//%\{http_code\}/\$code}"
        printf '%b' "\${arg//%\{response_code\}/\$code}"
        ;;
    esac
  done
  [[ "\$code" == 000 ]] && exit 7
  echo "curl: (22) The requested URL returned error: \$code" >&2
  exit 22
fi
exec "$real" "\$@"
FAKE
  chmod +x fakebin/curl
  PATH="$PWD/fakebin:$PATH"
}

leftovers() { find out -name '.*' -type f | wc -l | tr -d ' '; }

test_downloads_to_dest() {
  make_source
  run "$TARGET" "$url" out/claims.csv
  assert_status 0
  assert_eq "" "$out" "nothing on standard output"
  assert_eq "$(cat src/claims.csv)" "$(cat out/claims.csv)"
  assert_eq "0" "$(leftovers)" "no temporary files left behind"
}

test_uses_curl_fail_flag_on_http_errors() {
  make_source
  make_flaky_curl
  run "$TARGET" "$url" out/claims.csv
  assert_status 0
  grep -qE -- '(^| )-[a-zA-Z]*f' fakebin/calls || fail "call curl with -f (or a flag group that includes f)" "calls: $(cat fakebin/calls)"
}

test_missing_source_fails_and_leaves_dest_alone() {
  make_source
  printf 'old\n' >out/claims.csv
  run "$TARGET" -r 2 "file://$PWD/src/nope.csv" out/claims.csv
  assert_status 1
  assert_eq "old" "$(cat out/claims.csv)" "DEST must keep its old contents"
  assert_eq "0" "$(leftovers)"
  assert_contains "$err" "nope.csv" "the error message should name the URL"
}

test_retries_then_succeeds() {
  make_source
  make_flaky_curl
  FAKE_FAILS=2 run "$TARGET" -r 3 "$url" out/claims.csv
  assert_status 0
  assert_eq "3" "$(cat fakebin/count)" "two failures, then success on the third try"
  assert_file out/claims.csv
}

test_gives_up_after_attempts() {
  make_source
  make_flaky_curl
  FAKE_FAILS=10 run "$TARGET" -r 4 "$url" out/claims.csv
  assert_status 1
  assert_eq "4" "$(cat fakebin/count)" "exactly 4 tries with -r 4"
  assert_no_file out/claims.csv
  assert_eq "0" "$(leftovers)"
}

test_http_404_is_not_retried() {
  make_source
  make_flaky_curl
  FAKE_HTTP=404 FAKE_FAILS=10 run "$TARGET" -r 4 "$url" out/claims.csv
  assert_status 1
  assert_eq "1" "$(cat fakebin/count)" "a 404 won't change, so try only once"
  assert_contains "$err" "claims.csv" "the error message should name the URL"
  assert_eq "0" "$(leftovers)"
}

test_http_429_and_503_are_retried() {
  make_source
  make_flaky_curl
  local code
  for code in 429 503; do
    echo 0 >fakebin/count
    FAKE_HTTP=$code FAKE_FAILS=1 run "$TARGET" -r 3 "$url" out/claims.csv
    assert_status 0 "HTTP $code is temporary, so retry it"
    assert_eq "2" "$(cat fakebin/count)"
  done
}

test_default_is_three_attempts() {
  make_source
  make_flaky_curl
  FAKE_FAILS=10 run "$TARGET" "$url" out/claims.csv
  assert_status 1
  assert_eq "3" "$(cat fakebin/count)"
}

test_backoff_doubles() {
  make_source
  make_flaky_curl
  local start elapsed
  start=$EPOCHREALTIME
  FETCH_BACKOFF=0.2 FAKE_FAILS=2 run "$TARGET" -r 3 "$url" out/claims.csv 2>/dev/null
  elapsed=$(awk -v a="$start" -v b="$EPOCHREALTIME" 'BEGIN { printf "%d", (b - a) * 1000 }')
  assert_status 0
  # Waits of 0.2 s then 0.4 s: at least 0.6 s in all.
  ((elapsed >= 550)) || fail "expected about 0.6 s of backoff, took ${elapsed} ms"
}

test_checksum_match_and_mismatch() {
  make_source
  local good bad
  good="$(sha_of src/claims.csv)"
  bad="$(printf '0%.0s' {1..64})"
  run "$TARGET" -s "$good" "$url" out/claims.csv
  assert_status 0
  printf 'old\n' >out/other.csv
  run "$TARGET" -s "$bad" "$url" out/other.csv
  assert_status 1
  assert_eq "old" "$(cat out/other.csv)" "a mismatch must not replace DEST"
  assert_eq "0" "$(leftovers)"
}

test_checksum_uppercase_is_accepted() {
  make_source
  local good
  good="$(sha_of src/claims.csv | tr 'a-f' 'A-F')"
  run "$TARGET" -s "$good" "$url" out/claims.csv
  assert_status 0
}

test_skips_download_when_already_current() {
  make_source
  cp src/claims.csv out/claims.csv
  make_flaky_curl
  run "$TARGET" -s "$(sha_of src/claims.csv)" "$url" out/claims.csv
  assert_status 0
  assert_eq "0" "$(cat fakebin/count)" "no download when DEST already matches"
}

test_usage_errors_exit_2() {
  make_source
  run "$TARGET" "$url"
  assert_status 2
  run "$TARGET" -x "$url" out/a
  assert_status 2
  run "$TARGET" -r 0 "$url" out/a
  assert_status 2
  run "$TARGET" -r two "$url" out/a
  assert_status 2
  run "$TARGET" -s abc "$url" out/a
  assert_status 2
  run "$TARGET" "$url" no-such-dir/a
  assert_status 2
  run "$TARGET" "$url" out
  assert_status 2 "DEST is a folder"
  assert_eq "0" "$(leftovers)"
}

test_term_during_backoff_cleans_up_fast() {
  make_source
  make_flaky_curl
  local pid start elapsed code
  FETCH_BACKOFF=5 FAKE_FAILS=10 "$TARGET" -r 3 "$url" out/claims.csv 2>/dev/null &
  pid=$!
  sleep 0.5
  start=$EPOCHREALTIME
  kill -TERM "$pid" 2>/dev/null
  wait "$pid"
  code=$?
  elapsed=$(awk -v a="$start" -v b="$EPOCHREALTIME" 'BEGIN { printf "%d", (b - a) * 1000 }')
  assert_eq "143" "$code" "exit 128 + 15 after TERM"
  ((elapsed < 2000)) || fail "TERM should stop the script during the wait, took ${elapsed} ms"
  assert_eq "0" "$(leftovers)" "temporary file removed after TERM"
}
