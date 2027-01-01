# shellcheck shell=bash
# shellcheck disable=SC1090,SC2154 # TARGET is picked at run time; run() in test/lib.sh sets out, err and status
# Tests for exercise 03. Some run in a folder with files in it, so an unquoted * would
# expand to those file names and fail the test.

make_decoys() { touch decoy-one decoy-two; }

test_show_args_keeps_spaces_and_stars() {
  make_decoys
  source "$TARGET"
  run show_args "a b" "*" "  two  spaces  "
  assert_status 0
  assert_eq $'[a b]\n[*]\n[  two  spaces  ]' "$out"
}

test_show_args_keeps_empty_and_dash_args() {
  source "$TARGET"
  run show_args "" "-n" "-e"
  assert_eq $'[]\n[-n]\n[-e]' "$out"
}

test_show_args_with_no_args_prints_nothing() {
  source "$TARGET"
  run show_args
  assert_status 0
  assert_eq "" "$out"
}

test_slugify_simple_name() {
  source "$TARGET"
  run slugify "Kestrel Valley Health"
  assert_eq "kestrel-valley-health" "$out"
}

test_slugify_punctuation_runs() {
  source "$TARGET"
  run slugify "St. Mary's (North)"
  assert_eq "st-mary-s-north" "$out"
}

test_slugify_trims_and_handles_stars() {
  make_decoys
  source "$TARGET"
  run slugify "  * ACME  Health, Inc. * "
  assert_eq "acme-health-inc" "$out"
  run slugify "-n"
  assert_eq "n" "$out"
}

test_slugify_keeps_digits() {
  source "$TARGET"
  run slugify "Region 7 / Site 12"
  assert_eq "region-7-site-12" "$out"
}

test_split_path_nested() {
  source "$TARGET"
  run split_path "reports/2026/denials.tar.gz"
  assert_eq $'reports/2026\ndenials.tar.gz\ngz' "$out"
}

test_split_path_no_folder_no_extension() {
  source "$TARGET"
  # $(...) drops trailing newlines, so add an x to see the empty third line.
  assert_eq $'.\nMakefile\n\nx' "$(split_path "Makefile"; printf x)" "three lines, the last one empty"
}

test_split_path_hidden_file_and_spaces() {
  source "$TARGET"
  assert_eq $'config\n.env\n\nx' "$(split_path "config/.env"; printf x)" "three lines, the last one empty"
  run split_path "my docs/Q4 review.final.md"
  assert_eq $'my docs\nQ4 review.final.md\nmd' "$out"
}

test_setting_uses_value_when_set() {
  source "$TARGET"
  export LOG_LEVEL="debug level"
  run setting LOG_LEVEL info
  assert_eq "debug level" "$out"
}

test_setting_uses_default_when_unset_or_empty() {
  source "$TARGET"
  unset LOG_LEVEL
  run setting LOG_LEVEL info
  assert_eq "info" "$out"
  export LOG_LEVEL=""
  run setting LOG_LEVEL info
  assert_eq "info" "$out"
}
