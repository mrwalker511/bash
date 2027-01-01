# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 06.

test_payers_sample_file() {
  run "$TARGET" payers "$EXERCISE_DIR/data/claims.csv"
  assert_status 0
  assert_eq $'Blue Ridge Health Plan,2,410.10\nMedicaid,3,248.50\nMedicare Advantage,2,85.25' "$out"
}

test_payers_handles_unix_line_endings_too() {
  printf '%s\n' 'claim_id,payer,status,billed,paid' 'a,X,paid,10,7.5' 'b,Y,paid,10,10' 'c,X,paid,10,0.75' >c.csv
  run "$TARGET" payers c.csv
  assert_eq $'Y,1,10.00\nX,2,8.25' "$out"
}

test_payers_no_carriage_returns_in_output() {
  run "$TARGET" payers "$EXERCISE_DIR/data/claims.csv"
  assert_status 0
  assert_not_contains "$out" $'\r' "strip the \\r from Windows line endings"
}

test_errors_sample_file() {
  run "$TARGET" errors "$EXERCISE_DIR/data/traces.jsonl"
  assert_status 0
  assert_eq $'3 rate_limited\n2 timeout\n1 unknown' "$out"
}

test_errors_ties_alphabetical() {
  printf '%s\n' \
    '{"status":"error","error":{"code":"zeta"}}' \
    '{"status":"error","error":{"code":"alpha"}}' \
    '{"status":"ok"}' >t.jsonl
  run "$TARGET" errors t.jsonl
  assert_eq $'1 alpha\n1 zeta' "$out"
  printf '%s\n' '{"status":"error","error":{"code":"rate limited"}}' >t.jsonl
  run "$TARGET" errors t.jsonl
  assert_eq "1 rate limited" "$out" "print the whole code, even with a space in it"
}

test_errors_bad_json_fails() {
  printf '%s\n' '{"status":"error","error":{"code":"x"}}' '{not json' >t.jsonl
  run "$TARGET" errors t.jsonl
  [[ "$status" != 0 ]] || fail "expected a non-zero exit status for invalid JSON"
  assert_contains "$err" "parse error" "expected jq's message on standard error"
}

test_redact_email_and_ssn() {
  printf '%s\n' \
    "Call Dana (dana.whitfield@kestrel-valley.example) re: member 123-45-6789." \
    "Fax 555-123-4567 and order 99123-45-67890 are fine." \
    "123-45-6789 at the start, and at the end 987-65-4321" >notes.txt
  run "$TARGET" redact notes.txt
  assert_status 0
  assert_eq $'Call Dana ([EMAIL]) re: member [SSN].\nFax 555-123-4567 and order 99123-45-67890 are fine.\n[SSN] at the start, and at the end [SSN]' "$out"
}

test_redact_two_ssns_one_space_apart() {
  printf 'ids: 123-45-6789 987-65-4321\n' >n.txt
  run "$TARGET" redact n.txt
  assert_eq "ids: [SSN] [SSN]" "$out"
}

test_redact_two_emails_on_a_line() {
  printf 'cc a_b+tag@x.org; ops@y-z.co.uk\n' >n.txt
  run "$TARGET" redact n.txt
  assert_eq "cc [EMAIL]; [EMAIL]" "$out"
}

test_usage_errors() {
  run "$TARGET" totals "$EXERCISE_DIR/data/claims.csv"
  assert_status 2
  run "$TARGET" payers
  assert_status 2
  run "$TARGET" payers missing.csv
  assert_status 2
}
