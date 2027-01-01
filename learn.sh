#!/usr/bin/env bash
# The whole course in a terminal: lessons, tasks, exercises, tests, quizzes and progress.
# Made for small screens, such as Termux on Android (docs/termux.md), and works anywhere.
#
# Usage: ./learn.sh                 open the menu
#        ./learn.sh COMMAND [B]     B is a module, 1 to 9 (b3 works too)
#   list      the modules and your progress
#   next      open the first module you haven't finished
#   read B    read the lesson
#   try B     the small tasks, then their answers
#   task B    what the exercise asks for
#   edit B    write your answer to the exercise
#   test B    run the exercise's tests
#   compare B see the reference answer
#   quiz B    the self-check questions, one at a time
#   hint B    hints for the exercise, without the answer
#   ask B     ask your own AI model a question (optional, see docs/termux.md)
#   aihint B  ask it for a hint on your exercise answer
#   check     see whether the tools the course needs are installed
#
# Environment: EDITOR, NO_COLOR, LEARN_AI_URL, LEARN_AI_MODEL.
# Exit status: 0 success, 1 failure, 2 usage problem.

# This is longer than the 100 lines module B8 recommends. It stays in Bash because it mostly
# calls other tools (less, your editor, the test runner), and so the course needs nothing
# else installed.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
data="${XDG_DATA_HOME:-$HOME/.local/share}/bash-training"
progress="$data/progress"

if ((BASH_VERSINFO[0] < 5)); then
  echo "This training needs Bash 5 or newer; this is Bash $BASH_VERSION." >&2
  echo "On a Mac: brew install bash, then open a new terminal." >&2
  exit 2
fi

die() { echo "learn.sh: $1" >&2; exit "${2:-1}"; }

usage() { sed -n '2,/^$/s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; }

is_termux() { [[ "${PREFIX:-}" == *com.termux* ]]; }

# --- Finding a module's files

# pick MODULE: checks the module number, then sets n, lesson, exercise and answer.
pick() {
  n="${1#[bB]}"
  [[ "$n" =~ ^[1-9]$ ]] || die "choose a module from 1 to 9, like: ./learn.sh read 3" 2
  local found
  found=("$here/lessons/b$n-"*.md)
  lesson="${found[0]}"
  found=("$here/exercises/0${n}_"*/)
  exercise="${found[0]%/}"
  exercise="${exercise##*/}"
  answer="$here/exercises/$exercise/${exercise#0?_}.sh"
}

title() { sed -n '1s/^# //p' "$lesson"; }

# section NAME: the lines under "## NAME", up to the next heading of that level.
section() {
  awk -v want="## $1" '
    /^ *```/ { code = !code }
    !code && /^## / { on = ($0 == want); next }
    on' "$lesson"
}

# quiz_part NUMBER question|answer: one piece of the self-check.
quiz_part() {
  section "Self-check" | awk -v q="$1" -v part="$2" '
    /^[0-9]+\. / { mine = ($0 ~ ("^" q "\\. ")); inside = 0 }
    !mine { next }
    /<details>/ { inside = 1; next }
    /<\/details>/ { inside = 0; next }
    (part == "answer") == inside { sub(/^    /, ""); print }'
}

# --- The screen

screen_width() {
  local size width
  size="$(stty size 2>/dev/null </dev/tty)" || size=""
  width="${size#* }"
  [[ "$width" =~ ^[1-9][0-9]*$ ]] || width="${COLUMNS:-80}"
  ((width > 90)) && width=90
  echo "$width"
}

render() {
  local color=0
  # Color only for a person at a terminal who hasn't turned it off (no-color.org).
  [[ -t 1 || -n "${paging:-}" ]] && [[ -z "${NO_COLOR:-}" ]] && color=1
  awk -v width="$(screen_width)" -v color="$color" -f "$here/lib/render.awk"
}

# page: shows its input one screen at a time, or plainly when there's no terminal.
page() {
  if [[ -t 1 ]] && command -v less >/dev/null 2>&1; then
    less -R -F -P 'space\: more  b\: back  q\: done'
  else
    cat
  fi
}

# show: Markdown in, readable text out, in the pager.
show() {
  local paging=""
  [[ -t 1 ]] && paging=1
  paging="$paging" render | page
}

# ask_user PROMPT: one line of input in $reply. Ctrl-D leaves the program.
ask_user() {
  if ! read -r -p "$1" reply; then
    echo
    exit 0
  fi
}

# --- Progress: lines like "b3.quiz 4/5" in one small file

get() { awk -v key="b$n.$1" '$1 == key { print $2 }' "$progress" 2>/dev/null; }

put() { # KEY VALUE, for the current module
  local tmp
  if ! mkdir -p "$data" || ! tmp="$(mktemp "$data/.progress.XXXXXX")"; then
    echo "can't save your progress in $data" >&2
    return 0
  fi
  { awk -v key="b$n.$1" '$1 != key' "$progress" 2>/dev/null; echo "b$n.$1 $2"; } | sort >"$tmp"
  mv -f -- "$tmp" "$progress"
}

status_line() {
  local quiz
  quiz="$(get quiz)"
  echo "lesson $([[ -n "$(get lesson)" ]] && echo read || echo -) | quiz ${quiz:--} | tests $([[ -n "$(get tests)" ]] && echo passed || echo -)"
}

# --- Commands

list() {
  local m
  for m in {1..9}; do
    pick "$m"
    title
    echo "    $(status_line)"
  done
}

# overview: one line per module, so the list fits above a phone's keyboard.
overview() {
  local m name marks width
  width=$(($(screen_width) - 7))
  for m in {1..9}; do
    pick "$m"
    name="$(title)"
    name="${name#*. }"
    ((${#name} <= width)) || name="${name:0:width-3}..."
    marks="$([[ -n "$(get lesson)" ]] && echo R || echo -)"
    marks+="$([[ -n "$(get tests)" ]] && echo T || echo -)"
    marks+="$([[ -n "$(get quiz)" ]] && echo Q || echo -)"
    printf '%s %s  %s\n' "$m" "$marks" "$name"
  done
  echo "Done so far: R read, T tests, Q quiz"
}

read_lesson() {
  # Stops before the tasks and the self-check, whose answers shouldn't be in view.
  awk '/^ *```/ { code = !code } !code && /^## (Try it|Exercise|Self-check)$/ { exit }
    /<summary>Stuck/ { skip = 1 } !skip { print } /<\/details>/ { skip = 0 }' \
    "$lesson" | show
  put lesson read
}

try_it() {
  local tasks
  tasks="$(section "Try it")"
  if [[ -z "$tasks" ]]; then
    echo "This module has no small tasks: its steps are in the lesson."
    return 0
  fi
  awk '/<details>/ { exit } { print }' <<<"$tasks" | show
  if [[ -t 0 ]]; then
    ask_user "Do them first. Enter for the answers, s to skip: "
    [[ "$reply" == s* ]] && return 0
  fi
  awk '/<\/details>/ { on = 0 } on { print } /<details>/ { on = 1 }' <<<"$tasks" | show
}

task() {
  # The exercise's header comment is its specification.
  { echo "Your answer goes in: ${answer#"$here"/}"; echo "New to this? Read \"Before you start the exercise\" in the lesson first."; echo; sed -n '/^#!/d; /^# shellcheck/d; /^#/!q; s/^# \{0,1\}//p' "$answer"; } \
    | fold -s -w "$(screen_width)" | page
}

edit() {
  local -a editor=()
  local e
  read -r -a editor <<<"${VISUAL:-${EDITOR:-}}"
  if ((${#editor[@]} == 0)); then
    for e in nano vim vi; do
      if command -v "$e" >/dev/null 2>&1; then
        editor=("$e")
        break
      fi
    done
  fi
  # Wrap long lines on a small screen. macOS's nano is another program without this option.
  if [[ "${editor[*]}" == nano && "$(nano --version 2>/dev/null)" == *GNU* ]]; then
    editor+=(--softwrap)
  fi
  ((${#editor[@]} > 0)) || die "no editor found; install nano, or set EDITOR"
  "${editor[@]}" "$answer"
}

run_tests() {
  local results code=0
  results="$("$BASH" "$here/run-tests.sh" "$exercise" 2>&1)" || code=$?
  # Details for the first failure only: a wall of them scrolls off a small screen.
  awk '/^  (ok|FAIL) / { fails += /^  FAIL/; print; next }
    /^[0-9]+ passed/ { fails = 0 }
    fails < 2' <<<"$results"
  if ((code == 0)); then
    put tests passed
    echo "Well done. Now compare your answer with the reference answer."
  else
    echo "Fix the first FAIL, then run the tests again. Stuck? ./learn.sh hint $n"
    return 1
  fi
}

compare() {
  if [[ -z "$(get tests)" && -t 0 ]]; then
    ask_user "Your tests haven't passed yet. See the answer anyway? y/n: "
    [[ "$reply" == [yY]* ]] || return 0
  fi
  local solution="$here/exercises/$exercise/solution.sh"
  # Two reference answers are the finished scripts in bin/.
  [[ -f "$here/bin/${answer##*/}" ]] && solution="$here/bin/${answer##*/}"
  page <"$solution"
}

quiz() {
  local q right=0 total
  total="$(section "Self-check" | grep -c '^[0-9][0-9]*\. ')"
  for ((q = 1; q <= total; q++)); do
    echo
    quiz_part "$q" question | render
    ask_user "Say your answer out loud, then press Enter: "
    echo
    quiz_part "$q" answer | render
    ask_user "Did you get it? y/n: "
    [[ "$reply" == [yY]* ]] && right=$((right + 1))
  done
  put quiz "$right/$total"
  echo
  echo "$right of $total."
  ((right == total)) || echo "Reread the part of the lesson you missed, then try the quiz again."
}

practice() {
  echo "A Bash shell in the course folder. Type exit to come back."
  (cd "$here" && "$BASH")
}

# --- Optional: your own AI model, through the API that Ollama, llama.cpp's server and
# LM Studio all offer. Nothing is sent anywhere unless LEARN_AI_URL is set.

ai() { # INSTRUCTIONS CONTENT
  local url="${LEARN_AI_URL:-}" model="${LEARN_AI_MODEL:-}" body text
  [[ -n "$url" ]] || die "no AI model set up; docs/termux.md shows how (it's optional)"
  url="${url%/}"
  url="${url%/v1}"
  if [[ -z "$model" ]]; then
    model="$(curl -fsS --connect-timeout 5 --max-time 15 "$url/v1/models" | jq -r '.data[0].id // empty')"
    [[ -n "$model" ]] || die "no model answered at $url. Is it running?"
  fi
  echo "Asking $model at $url. This can take a minute or two..." >&2
  body="$(jq -n --arg model "$model" --arg system "$1" --arg user "$2" \
    '{model: $model, stream: false, messages: [{role: "system", content: $system}, {role: "user", content: $user}]}')"
  text="$(curl -fsS --connect-timeout 5 --max-time 600 -H 'Content-Type: application/json' \
    --data-binary @- "$url/v1/chat/completions" <<<"$body" | jq -r '.choices[0].message.content // empty')"
  [[ -n "$text" ]] || die "$url gave no answer"
  # Drop control characters, so a reply can't send commands to your terminal.
  printf '%s\n' "$text" | LC_ALL=C tr -d '\000-\010\013-\037\177' | show
  echo "Models get Bash wrong sometimes. The tests and the lesson are the judge." >&2
}

ask() {
  local question="$*"
  if [[ -z "$question" ]]; then
    ask_user "Your question: "
    question="$reply"
  fi
  [[ -n "$question" ]] || return 0
  ai "You are a patient Bash tutor. The learner is on the module \"$(title)\". Answer in under 150 words of plain English, with one short example. Use Bash 5 that works on Linux and macOS. Say so if you aren't sure." "$question"
}

hint() {
  awk '/<\/details>/ { on = 0 } on { print } /<summary>Stuck/ { on = 1 }' "$lesson" | show
  echo "See also: \"Before you start the exercise\" in the lesson."
}

aihint() {
  local results
  results="$("$BASH" "$here/run-tests.sh" "$exercise" 2>&1 | grep -v '^  ok' | head -n 30)"
  ai "You are a patient Bash tutor. Give ONE short hint about the first failing test, in under 100 words. Do not write the solution or any complete line of it." \
    "My script (its header comment is the task):
$(<"$answer")

Test results:
$results"
}

# --- Setup

check() {
  local -a missing=()
  local tool install="your package manager: install"
  for tool in git curl jq shellcheck less; do
    if command -v "$tool" >/dev/null 2>&1; then
      echo "ok       $tool"
    else
      echo "missing  $tool"
      missing+=("$tool")
    fi
  done
  echo "ok       bash $BASH_VERSION"
  if is_termux; then
    install="pkg install"
  elif command -v brew >/dev/null 2>&1; then
    install="brew install"
  elif command -v apt-get >/dev/null 2>&1; then
    install="sudo apt-get install"
  fi
  if [[ "$here" == /sdcard* || "$here" == /storage/* ]]; then
    echo "The course is in Android's shared storage, where scripts can't run."
    echo "Clone it again under your home folder: $HOME/projects"
    return 1
  fi
  if ((${#missing[@]} > 0)); then
    echo "To fix: $install ${missing[*]}"
    return 1
  fi
  echo "Ready. Start with: ./learn.sh"
}

# --- Menus

module_menu() {
  while true; do
    echo
    title
    status_line
    cat <<'MENU'
  1 Read the lesson
  2 Try the small tasks
  3 Exercise: see the task
  4 Exercise: write your answer
  5 Exercise: run the tests
  6 Exercise: compare answers
  7 Quiz
  h Hints for the exercise
  8 Practice shell
  9 Ask your AI model (optional)
  a AI hint on your answer (optional)
  0 Back
MENU
    ask_user "> "
    # Each choice runs in a subshell, so a problem in one comes back to this menu.
    case "$reply" in
      1) (read_lesson) ;;
      2) (try_it) ;;
      3) (task) ;;
      4) (edit) ;;
      5) (run_tests) ;;
      6) (compare) ;;
      7) (quiz) ;;
      8) practice ;;
      9) (ask "") ;;
      h) (hint) ;;
      a) (aihint) ;;
      0 | q) return 0 ;;
      *) echo "Type a number from the list." ;;
    esac
  done
}

main_menu() {
  while true; do
    echo
    echo "Bash: from your first command to production scripts"
    echo
    overview
    echo
    ask_user "Module 1-9, n for next, q to quit: "
    case "$reply" in
      [1-9] | [bB][1-9]) pick "$reply"; module_menu ;;
      n) next ;;
      q | 0) return 0 ;;
      *) echo "Type a number from 1 to 9, n or q." ;;
    esac
  done
}

next() {
  local m
  for m in {1..9}; do
    pick "$m"
    [[ -n "$(get tests)" ]] || { module_menu; return 0; }
  done
  echo "You've finished every exercise. Redo one from scratch in a few weeks."
}

main() {
  local command="${1:-}"
  (($# == 0)) || shift
  case "$command" in
    "") main_menu ;;
    -h | --help | help) usage ;;
    list | next | check) "$command" ;;
    read | try | task | edit | test | compare | quiz | hint | ask | aihint)
      (($# >= 1)) || die "which module? like: ./learn.sh $command 3" 2
      pick "$1"
      shift
      case "$command" in
        read) read_lesson ;;
        try) try_it ;;
        test) run_tests ;;
        *) "$command" "$@" ;;
      esac
      ;;
    *) die "unknown command: $command (try ./learn.sh -h)" 2 ;;
  esac
}

main "$@"
