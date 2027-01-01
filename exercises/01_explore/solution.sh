# shellcheck shell=bash
# Reference answer for exercise 01. Read it after your own version passes.

count_files() {
  # wc -l pads its number with spaces on macOS, so let arithmetic expansion tidy it.
  echo $(( $(find "$1" -type f -name "*.$2" | wc -l) ))
}

newest_file() {
  # ls -t sorts newest first. Fine for names a person chose; see module B3 for why
  # parsing ls breaks on unusual names.
  # shellcheck disable=SC2012 # a deliberate, simple answer for module B1
  ls -t "$1" | head -n 1
}

total_lines() {
  # cat joins the files, so wc counts one total instead of printing a line per file.
  echo $(( $(cat "$1"/*.log | wc -l) ))
}

files_mentioning() {
  # -r: search subfolders; -l: print names only; -F: treat WORD as text, not a pattern.
  grep -rlF -- "$2" "$1" | sort
}
