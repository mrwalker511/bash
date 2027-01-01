# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 01. Each test builds a small handoff folder in $TMP.

make_handoff() {
  mkdir -p handoff/logs/old handoff/notes
  printf 'start\nERROR disk full\nstop\n' >handoff/logs/app.log
  printf 'one\ntwo\n' >handoff/logs/worker.log
  printf 'ERROR timeout\n' >handoff/logs/old/app-2026-12.log
  printf 'Call Dana about the VPN\n' >handoff/notes/kickoff.md
  printf 'VPN works now\n' >handoff/notes/followup.md
  # Fixed times, oldest first (touch -t works the same on Linux and macOS).
  touch -t 202612010900 handoff/logs/worker.log
  touch -t 202612020900 handoff/logs/old
  touch -t 202612030900 handoff/logs/app.log
}

test_count_files_searches_subfolders() {
  make_handoff
  source "$TARGET"
  run count_files handoff log
  assert_status 0
  assert_eq "3" "$out"
}

test_count_files_other_extension() {
  make_handoff
  source "$TARGET"
  run count_files handoff md
  assert_eq "2" "$out"
  run count_files handoff csv
  assert_eq "0" "$out" "no matches should print 0"
}

test_newest_file_prints_name_only() {
  make_handoff
  source "$TARGET"
  run newest_file handoff/logs
  assert_status 0
  assert_eq "app.log" "$out"
}

test_newest_file_after_a_change() {
  make_handoff
  source "$TARGET"
  touch -t 202612040900 handoff/logs/worker.log
  run newest_file handoff/logs
  assert_eq "worker.log" "$out"
}

test_total_lines_top_level_only() {
  make_handoff
  source "$TARGET"
  run total_lines handoff/logs
  assert_status 0
  assert_eq "5" "$out" "3 lines in app.log + 2 in worker.log; old/ is a subfolder"
}

test_files_mentioning_sorted_paths() {
  make_handoff
  source "$TARGET"
  run files_mentioning handoff VPN
  assert_status 0
  assert_eq $'handoff/notes/followup.md\nhandoff/notes/kickoff.md' "$out"
}

test_files_mentioning_word_with_a_dot() {
  make_handoff
  printf 'v1.2 deployed\n' >handoff/notes/release.md
  printf 'v112 planned\n' >handoff/notes/plan.md
  source "$TARGET"
  run files_mentioning handoff v1.2
  assert_eq "handoff/notes/release.md" "$out" "WORD is plain text, so the dot is not a wildcard"
}
