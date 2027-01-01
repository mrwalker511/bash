# B5. Functions, arguments and scripts others can use

*[Home](../README.md) · Module 5 of 9 · Previous: [B4](b4-tests-loops-exit-status.md) · Next: [B6. Data on the command line](b6-data-tools.md)*

**Goal:** structure a script so a teammate, or a customer's engineer, can run it without reading it: options, help text, clear errors, and functions small enough to test. This module reads this training's own test runner and builds a script like it.

## Lesson

### The shape of a script

Scripts you hand to someone else follow one layout, top to bottom:

```bash
#!/usr/bin/env bash
# fetch-report.sh: one line on what it does.
#
# Usage: fetch-report.sh [-q] [-o DIR] DATE
# Exit status: 0 done, 1 failed, 2 called wrong.
set -euo pipefail              # B7 explains this line and its limits

readonly OUT_DEFAULT="reports" # constants in capitals

usage() { ...; }               # then functions, each doing one thing
fetch() { ...; }

main() {                       # then main, which reads the arguments and calls the rest
  ...
}

main "$@"                      # the only line that runs at the top level
```

The header is the script's manual: what it does, how to call it, what its exit statuses mean. Putting everything in functions and calling `main "$@"` on the last line means Bash has read the whole file before anything runs, so a half-downloaded script can't run half its steps, and the order you read it in is the order that matters.

### Functions

```bash
log() {
  printf '%s %s\n' "$(date -u +%H:%M:%S)" "$*" >&2
}

count_errors() {
  local file="$1"
  grep -c ' ERROR ' "$file"
}

n="$(count_errors app.log)"
log "found $n errors"
```

- Arguments arrive as `$1`, `$2`, `"$@"`, just like a script's.
- A function's `return` sets its **exit status** (0 to 255), not a value. To hand back data, print it and capture it with `$(...)`.
- Variables are global unless you declare them `local`. Declare every variable in a function `local` unless you mean to share it.
- **Declare and assign in two steps when the value comes from a command:** `local n; n="$(cmd)"`. In `local n="$(cmd)"`, the exit status is `local`'s (always 0), so a failing `cmd` goes unnoticed, even under `set -e`. Google's guide makes this a rule, because "the `local` builtin does not propagate the exit code from the command substitution" ([Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)).

### Arrays

An array holds a list of values, each kept whole, which a space-separated string can't do safely:

```bash
files=()                          # empty array
files+=("Q4 claims.csv")          # append; the quotes keep it one element
files+=("payers.csv")
echo "${#files[@]}"               # 2: the number of elements
for f in "${files[@]}"; do        # each element, whole: always quote this
  wc -l "$f"
done
echo "${files[0]}"                # the first element
for i in "${!files[@]}"; do       # the indexes: 0, 1
  echo "$i: ${files[$i]}"
done

mapfile -t hosts < servers.txt    # each line of a file into one element (Bash 4+)

declare -A owner=()               # an associative array, keyed by strings (Bash 4+)
owner[payments]="Tom"
owner[auth]="Priya"
echo "${owner[payments]}"
```

`"${files[@]}"` works like `"$@"`: every element, each as one word. Without the quotes, elements get split on spaces again.

### Options with `getopts`

`getopts` reads short options like `-q` and `-o DIR` the standard way, in any order, grouped or not:

```bash
main() {
  local quiet=0 out="$OUT_DEFAULT" opt
  while getopts ":qo:h" opt; do
    case "$opt" in
      q) quiet=1 ;;
      o) out="$OPTARG" ;;         # a letter followed by : takes a value, in $OPTARG
      h) usage; exit 0 ;;
      :) echo "-$OPTARG needs a value" >&2; exit 2 ;;
      *) echo "unknown option -$OPTARG" >&2; exit 2 ;;
    esac
  done
  shift $((OPTIND - 1))           # drop the options; what's left are the other arguments
  (($# == 1)) || { usage >&2; exit 2; }
  local date="$1"
  ...
}
```

The leading `:` in `":qo:h"` turns off `getopts`'s own messages, so you print clear ones. `getopts` stops at the first argument that isn't an option, and at `--`, which is how a user passes an argument that starts with a dash. It doesn't do long options like `--quiet`; if you need those, loop over `"$@"` with a `case` yourself, as this training's [`run-tests.sh`](../run-tests.sh) does.

### Help text and errors

```bash
usage() {
  cat <<'EOF'
Usage: fetch-report.sh [-q] [-o DIR] DATE
Download the daily remittance report for DATE (YYYY-MM-DD).
  -o DIR  where to save it (default: reports)
  -q      no progress messages
Exit status: 0 done, 1 download failed, 2 called wrong.
EOF
}
```

`<<'EOF'` is a **here document**: the lines up to `EOF` become the command's input. Quoting the first `'EOF'` stops `$` expansion inside, so the text prints exactly as written.

Two conventions make a script pleasant to use. Help asked for with `-h` goes to stdout with exit 0, because the user wanted it. Help printed because of a mistake goes to stderr with exit 2, with one line saying what was wrong. And errors name the thing that's wrong: "can't read /etc/app/env: permission denied" gets fixed in a minute; "error" gets a support ticket.

### Running versus sourcing

`./script.sh` starts a new Bash process. `source lib.sh` (or `. lib.sh`) runs the file in your current shell, so its functions and variables stay defined afterwards. That's how you share functions between scripts, and how the exercises' tests load your functions. A file meant to be sourced doesn't need a shebang, and shouldn't call `exit`, which would close the shell that sourced it.

### Worked example: reading `run-tests.sh`

Open [`run-tests.sh`](../run-tests.sh), the script that runs this training's tests. It's about 100 lines; read it top to bottom, then check these:

```bash
set -uo pipefail                                   # strict mode without -e (B7 explains why)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # its own folder, wherever you run it from
if ((BASH_VERSINFO[0] < 5)); then                  # fail early, with the fix in the message
  echo "This training needs Bash 5 or newer; this is Bash $BASH_VERSION." >&2
  ...
  exit 2
fi
```

Then the option loop. It takes `--solutions`, a long option, so it can't use `getopts`; it loops over the arguments with `case` and `shift` instead:

```bash
while (($# > 0)); do
  case "$1" in
    --solutions) solutions=1 ;;
    -k)
      [[ $# -ge 2 ]] || { echo "usage: -k needs a word" >&2; exit 2; }
      filter="$2"
      shift
      ;;
    -h | --help) ...; exit 0 ;;
    -*) echo "unknown option: $1" >&2; exit 2 ;;
    *) names+=("${1%/}") ;;                          # anything else is an exercise name
  esac
  shift
done
```

Notice how the names go into an array, `names+=(...)`, so a name is never split; how `-h` exits 0 and a mistake exits 2 with a message on stderr; and how each test runs in its own `( ... )` subshell further down, so one failing test can't change the variables another one sees (B8 covers subshells).

What could be better, as a learning exercise: its main logic runs at the top level rather than in a `main` function, so you can't source it to test one piece. For a runner this size that's a fair trade. As a script grows, that's the signal to restructure it, or, past about 100 lines, to move to Python (B8).

### Before you start the exercise

**Doing something once for each different value.** Keep an associative array of what you've seen:

```bash
declare -A seen=()                       # inside a function, use local -A
for fruit in apple pear apple; do
  if [[ -n "${seen[$fruit]:-}" ]]; then  # :- means "empty if it isn't there", for set -u
    continue
  fi
  seen[$fruit]=1
  echo "$fruit"                          # apple, then pear: the second apple is skipped
done
```

**Adding a file's lines to an array.** The function adds to an array that `main` created without `local`, so both can see it:

```bash
read_list() {
  local file="$1" line
  while read -r line || [[ -n "$line" ]]; do   # no IFS=, so spaces around the text go
    if [[ -z "$line" || "$line" == "#"* ]]; then continue; fi
    items+=("$line")
  done < "$file"
}
items=()
read_list shopping.txt
items+=("$@")                                  # then add the arguments after them
```

**Checking a variable you only know by name.** `${!name:-}` ([B3](b3-variables-quoting.md#before-you-start-the-exercise)) is the value of the variable whose name is in `name`, or empty if there isn't one. Test it, and don't print it:

```bash
name="HOME"
if [[ -n "${!name:-}" ]]; then echo "$name is set"; fi
```

**Saying how it went.** A function can keep a note of trouble and report it at the end: start with `missing=0`, set `missing=1` when something's wrong, and finish with `return "$missing"`. When `main` is the last thing a script runs, that becomes the script's exit status.

## Try it

1. Write a function `is_weekday` that returns 0 on Monday to Friday and 1 otherwise, using `date +%u` (1 is Monday). Use it in an `if`.
2. Put three file names with spaces in an array and print the array's length and each element in brackets.
3. Write a script with `getopts` that takes `-n NAME` and `-v`, prints both, then prints the remaining arguments one per line. Try `-vn Dana a b`, `-n` alone, and `-x`.
4. Inside a function, compare `local n="$(false)"; echo $?` with `local m; m="$(false)"; echo $?`.
5. Run `bash -c 'source ~/projects/bash/exercises/03_names/solution.sh; slugify "Acme Health/East"'`.

<details><summary>Answers</summary>

1. `is_weekday() { (($(date +%u) <= 5)); }`. The function's exit status is that of its last command, so no `return` is needed. Use it as `if is_weekday; then echo work; fi`.
2. `f=("a b.txt" "c d.txt" "e f.txt"); echo "${#f[@]}"; printf '[%s]\n' "${f[@]}"` prints 3, then each name whole.
3. Use `while getopts ":n:v" opt`, then `shift $((OPTIND - 1))` and `printf '%s\n' "$@"`. `-vn Dana a b` sets both options and leaves `a` and `b`; `-n` alone reaches your `:)` branch, and `-x` the `*)` branch.
4. 0, then 1. `local n="$(false)"` reports the status of `local`; the plain assignment reports that of `false`.
5. It prints `acme-health-east`. `source` defined the function in that new Bash process, which then called it.

</details>

## Exercise

Open [`exercises/05_envcheck/envcheck.sh`](../exercises/05_envcheck/envcheck.sh). It checks that the environment variables a deploy needs are set, from arguments or a file, with `-q` and `-h`, and never prints a value, because the values are API keys and passwords. Build it with the layout above: functions, `main`, `getopts`.

```bash
cd ~/projects/bash
./run-tests.sh 05_envcheck
```

<details><summary>Stuck? Hints</summary>

- **Build it in this order:** `usage` and `-h`, then the `getopts` loop, then names from the arguments, then `-f`, then `-q`.
- **Two loops, not one.** First go through all the names and stop with status 2 if any isn't valid. Then go through them again to check the variables. That's how nothing gets checked when a name is bad.
- **A valid name** matches `^[A-Za-z_][A-Za-z0-9_]*$`.
- **`-f`:** make sure the file is readable before you read it.
- **Streams:** `ok` goes to standard output and `missing` to standard error.
- **With `set -e`,** write `if ((quiet == 0)); then ...; fi`, so a false test can't stop the script.

</details>

**Done when:** it prints `9 passed, 0 failed`. Then compare with `solution.sh` and note one difference.

## Self-check

1. A function `get_total` ends with `echo "$total"; return 0`. One teammate writes `result=$(get_total)`. Another writes `get_total; result=$?`. Which one gets the total, and why?

    <details><summary>Answer</summary>

    The first. A function hands back data by printing it, and `$(...)` captures what it prints. `$?` is the exit status, here always 0, not the total. Exit statuses only go up to 255 anyway.

    </details>

2. Why does `local out="$(curl -fsS "$url")"` hide a failed download, even under `set -e`?

    <details><summary>Answer</summary>

    The line's exit status is that of `local`, which succeeds whether or not `curl` did. Declare first, then assign: `local out; out="$(curl -fsS "$url")"`, so the assignment carries `curl`'s status.

    </details>

3. You loop over `files="a.csv Q4 claims.csv"` with `for f in $files`. What goes wrong, and what should `files` be?

    <details><summary>Answer</summary>

    Word splitting turns it into three names: `a.csv`, `Q4` and `claims.csv`. Use an array, `files=("a.csv" "Q4 claims.csv")`, and loop with `for f in "${files[@]}"`.

    </details>

4. Where should help text go when the user runs `-h`, and where when they pass an unknown option? Why the difference?

    <details><summary>Answer</summary>

    For `-h`: stdout, exit 0, because the help is what they asked for and they may pipe it to `less`. For a mistake: stderr, exit 2, because it's an error message, and a script calling yours needs to see the failure.

    </details>

5. Review of B4: `month=$(date +%m)` gives `09` in September, and `$((month + 1))` fails. Why, and what's the fix?

    <details><summary>Answer</summary>

    Bash reads numbers with a leading zero as octal, and 9 isn't an octal digit. Force base 10: `$((10#$month + 1))`.

    </details>

## Sources

- [GNU Bash manual: Shell Functions](https://www.gnu.org/software/bash/manual/html_node/Shell-Functions.html), [Arrays](https://www.gnu.org/software/bash/manual/html_node/Arrays.html), [Bourne Shell Builtins (getopts)](https://www.gnu.org/software/bash/manual/html_node/Bourne-Shell-Builtins.html) and [Redirections (here documents)](https://www.gnu.org/software/bash/manual/html_node/Redirections.html)
- [Google Shell Style Guide: functions, local variables, main](https://google.github.io/styleguide/shellguide.html)
- [BashFAQ 35: handling command-line options](https://mywiki.wooledge.org/BashFAQ/035)

Next: [B6. Data on the command line: grep, sed, awk and jq](b6-data-tools.md)
