#!/usr/bin/env bash
# learn-test.sh: tests for learn.sh and lib/render.awk.
# Usage: test/learn-test.sh
# Exit status: 0 if every test passed, 1 if any failed.
# shellcheck disable=SC2154 # run() in lib.sh sets out, err and status
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
learn="$here/learn.sh"
# shellcheck source=test/lib.sh
source "$here/test/lib.sh"
unset LEARN_AI_URL LEARN_AI_MODEL

plain() { awk -v width=40 -v color=0 -f "$here/lib/render.awk"; }

test_every_lesson_fits_a_phone_screen() {
  local page text long
  for page in "$here"/lessons/*.md; do
    text="$(plain <"$page")"
    # Code is never wrapped (it starts with two spaces), and a word can't be split.
    long="$(awk 'length($0) > 40 && !/^  / && NF > 1' <<<"$text" | grep -v '<http' || true)"
    assert_eq "" "$long" "${page##*/}: prose wider than 40 columns"
    assert_not_contains "$text" "](" "${page##*/}: a link wasn't converted"
    assert_not_contains "$text" "<details>" "${page##*/}: HTML left in the text"
  done
}

test_render_keeps_code_exact() {
  # shellcheck disable=SC2016
  run plain <<<$'```bash\nx="**a** [b](c) `d`"\n```'
  # shellcheck disable=SC2016
  assert_eq '  x="**a** [b](c) `d`"' "$out"
}

test_render_moves_long_comments_above_the_command() {
  run plain <<<$'```bash\ntail -f app.log     # keep printing new lines as written\n```'
  assert_eq $'  # keep printing new lines as written\n  tail -f app.log' "$out"
}

test_render_drops_the_stars_around_a_note() {
  # shellcheck disable=SC2016
  run plain <<<'*On a Mac, type `bash`.*'
  assert_eq "On a Mac, type bash." "$out"
}

test_render_inline_marks() {
  # shellcheck disable=SC2016
  run plain <<<'Use `"$@"` and **bold**, see [B1](b1.md).'
  # shellcheck disable=SC2016
  assert_eq $'Use "$@" and bold, see B1.' "$out"
}

test_every_exercise_has_hints() {
  local m
  for m in {1..9}; do
    run "$learn" hint "$m"
    assert_status 0
    assert_contains "$out" "-"
    assert_not_contains "$out" "<"
    run "$learn" read "$m"
    assert_contains "$out" "Before you start the exercise"
    assert_not_contains "$out" "Stuck?"
  done
}

test_lesson_hides_the_answers() {
  run "$learn" read 1
  assert_status 0
  assert_contains "$out" "Where am I?"
  assert_not_contains "$out" "Self-check"
  assert_not_contains "$out" "Answer"
  run "$learn" list
  assert_contains "$out" "lesson read"
}

test_every_quiz_has_five_questions_and_answers() {
  local m
  for m in 1 2 3 4 5 6 7 8 9; do
    run "$learn" quiz "$m" <<<$'\ny\n\nn\n\ny\n\ny\n\ny'
    assert_status 0 "quiz $m"
    assert_contains "$out" "4 of 5." "quiz $m"
    assert_not_contains "$out" "summary" "quiz $m"
  done
  run "$learn" list
  assert_eq "9" "$(grep -c 'quiz 4/5' <<<"$out")" "scores are saved"
}

test_quiz_keeps_code_in_a_question() {
  run "$learn" quiz 4 <<<$'\ny\n\ny\n\ny\n\ny\n\ny'
  assert_contains "$out" "grep ERROR app.log | while read"
}

test_menu_reads_a_choice_and_quits() {
  run "$learn" <<<$'1\n0\nq'
  assert_status 0
  assert_contains "$out" "1 Read the lesson"
  assert_contains "$out" "1 ---  The terminal, files and help"
  run "$learn" </dev/null
  assert_status 0 "Ctrl-D leaves cleanly"
}

test_tests_command_reports_failure_for_a_stub() {
  cp -R "$here" course
  cp course/exercises/02_triage/solution.sh course/exercises/02_triage/triage.sh
  run course/learn.sh test 2
  assert_status 0
  run course/learn.sh list
  assert_contains "$out" "tests passed"
  printf '#!/usr/bin/env bash\nexit 1\n' >course/exercises/02_triage/triage.sh
  run course/learn.sh test 2
  assert_status 1
  assert_eq "1" "$(grep -c 'expected' <<<"$out")" "details for the first failure only"
  assert_contains "$out" "passed, "
}

test_usage_errors() {
  run "$learn" read
  assert_status 2
  run "$learn" read 12
  assert_status 2
  run "$learn" dance
  assert_status 2
  run "$learn" -h
  assert_status 0
  assert_contains "$out" "Usage"
}

test_ai_is_off_by_default() {
  run "$learn" ask 1 "why quote?"
  assert_status 1
  assert_contains "$err" "optional"
}

test_ai_sends_the_question_and_cleans_the_reply() {
  mkdir fakebin
  cat >fakebin/curl <<'FAKE'
#!/usr/bin/env bash
case "$*" in
  */v1/models*) echo '{"data":[{"id":"tiny"}]}' ;;
  *) cat >sent.json; printf '{"choices":[{"message":{"content":"Quote \\u001b[31mit."}}]}' ;;
esac
FAKE
  chmod +x fakebin/curl
  PATH="$PWD/fakebin:$PATH" LEARN_AI_URL=http://127.0.0.1:1/v1 run "$learn" ask 3 'why "quote"?'
  assert_status 0
  assert_contains "$out" "Quote [31mit."
  assert_not_contains "$out" $'\033' "control characters must not reach the terminal"
  assert_eq 'tiny why "quote"?' "$(jq -r '.model + " " + .messages[1].content' sent.json)"
}

passed=0
failed=0
for t in $(declare -F | awk '$3 ~ /^test_/ { print $3 }'); do
  tmp="$(mktemp -d)"
  if (
    export XDG_DATA_HOME="$tmp/data"
    cd "$tmp" && "$t"
  ); then
    echo "  ok    $t"
    passed=$((passed + 1))
  else
    echo "  FAIL  $t"
    failed=$((failed + 1))
  fi
  rm -rf -- "$tmp"
done
echo "$passed passed, $failed failed"
((failed == 0))
