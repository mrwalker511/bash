# shellcheck shell=bash
# Exercise 03 (module B3): names and paths that don't break.
#
# Customer names, file names and folder names arrive with spaces, dots, quotes and the odd
# asterisk. These functions use parameter expansion (${...}) and careful quoting, so each
# one works on any input. The tests source this file and call the functions.
#
# Use Bash itself for these (parameter expansion, printf); slugify may also use tr.
# Test: ./run-tests.sh 03_names

# show_args ARG...
# Print each argument on its own line inside square brackets, exactly as given:
#   show_args "a b" "*"   prints   [a b]   then   [*]
# Print nothing when there are no arguments.
show_args() {
  echo "not written yet" >&2
  return 1
}

# slugify NAME
# Turn a customer's name into a folder name: lowercase; every run of characters that
# aren't letters or digits becomes one dash; no dash at the start or end.
#   "Kestrel Valley Health"  ->  kestrel-valley-health
#   "St. Mary's (North)"     ->  st-mary-s-north
# Only plain letters a to z count as letters here.
slugify() {
  echo "not written yet" >&2
  return 1
}

# split_path PATH
# Print three lines: the folder, the file name, and the extension.
#   reports/2026/denials.tar.gz  ->  reports/2026, denials.tar.gz, gz
# The folder is "." when PATH has no slash. The extension is what follows the last dot
# of the file name, or an empty line when the name has no dot after its first character
# (so .env has no extension).
split_path() {
  echo "not written yet" >&2
  return 1
}

# setting NAME DEFAULT
# Print the value of the environment variable called NAME, or DEFAULT when that variable
# is unset or empty.
#   LOG_LEVEL=debug  setting LOG_LEVEL info   prints  debug
#                    setting LOG_LEVEL info   prints  info
setting() {
  echo "not written yet" >&2
  return 1
}
