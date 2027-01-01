# shellcheck shell=bash
# Reference answer for exercise 03.

show_args() {
  # "$@" expands to every argument as its own word, untouched, and printf reuses its
  # format once per argument. With no arguments printf still runs the format once and
  # prints [], so return early in that case.
  if (($# == 0)); then
    return 0
  fi
  printf '[%s]\n' "$@"
}

slugify() {
  local s="${1,,}" # ,, lowercases (Bash 4 and newer)
  # tr -c: the complement of the set, -s: squeeze each run into one character.
  s="$(printf '%s' "$s" | LC_ALL=C tr -cs 'a-z0-9' '-')"
  s="${s#-}" # drop one leading dash; tr -s left at most one
  s="${s%-}" # and one trailing dash
  printf '%s\n' "$s"
}

split_path() {
  local path="$1" dir name ext=""
  if [[ "$path" == */* ]]; then
    dir="${path%/*}"  # shortest match of /* removed from the end
    name="${path##*/}" # longest match of */ removed from the front
  else
    dir="."
    name="$path"
  fi
  # A dot after the first character means there is an extension.
  if [[ "${name:1}" == *.* ]]; then
    ext="${name##*.}"
  fi
  printf '%s\n' "$dir" "$name" "$ext"
}

setting() {
  # ${!1} is indirect expansion: the value of the variable whose name is in $1.
  # :- uses the default when that value is unset or empty.
  local name="$1" default="$2"
  printf '%s\n' "${!name:-$default}"
}
