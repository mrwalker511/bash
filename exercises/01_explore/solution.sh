# shellcheck shell=bash
# Reference answer for exercise 01. Read it after your own version passes.

count_files() {
  # $1 is DIR and $2 is EXT. find prints one line per file, wc -l counts the lines, and
  # tr removes the spaces that macOS puts in front of the number.
  find "$1" -type f -name "*.$2" | wc -l | tr -d ' '
}

newest_file() {
  # ls -t sorts newest first. Fine for names a person chose; see module B3 for why
  # parsing ls breaks on unusual names.
  # shellcheck disable=SC2012 # a deliberate, simple answer for module B1
  ls -t "$1" | head -n 1
}

total_lines() {
  # cat joins the files, so wc counts one total instead of printing a line per file.
  # The * is outside the quotes, so that the shell expands it.
  cat "$1"/*.log | wc -l | tr -d ' '
}

files_mentioning() {
  # -r: search subfolders; -l: print names only; -F: treat WORD as text, not a pattern.
  # grep takes the word first and the folder second, so $2 comes before $1.
  grep -rlF "$2" "$1" | sort
}
