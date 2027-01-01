# B4. Tests, branches, loops and exit status

*[Home](../README.md) · Module 4 of 9 · Previous: [B3](b3-variables-quoting.md) · Next: [B5. Functions, arguments and scripts others can use](b5-functions-arguments.md)*

**Goal:** make decisions and repeat work in a script, and report success or failure through the exit status, which is how CI, `make` and every other program judge your script. An eval gate, which fails a CI build when a model's pass rate drops below a threshold, works exactly this way; by the end you'll have written one in Bash.

## Lesson

### Exit status: the contract

Every command ends with an **exit status**, a number from 0 to 255. Zero means success; anything else means failure. `$?` holds the status of the last command:

```bash
grep -q 'ERROR' app.log
echo $?          # 0 if a line matched, 1 if none did, 2 if grep hit an error (like a missing file)
```

That's the whole interface between your script and whatever runs it. A CI step fails when its command exits non-zero; `make` stops at the first target whose command fails; `&&` runs the next command only after a success. So a script that prints "FAILED" but exits 0 has told CI that everything is fine.

Some statuses have fixed meanings in Bash: a command that isn't found gives 127, one found but not executable gives 126, and a command killed by signal N gives 128 + N, so Ctrl-C (signal 2) gives 130 ([Bash manual: Exit Status](https://www.gnu.org/software/bash/manual/html_node/Exit-Status.html)). By convention, many tools use 1 for "it didn't work" and 2 for "you called me wrong". The scripts in this training do the same, and say so in their help.

### `&&`, `||` and `!`

```bash
make check && git push                       # push only if the checks passed
cd "$dir" || exit 1                          # stop if the folder isn't there
command -v jq >/dev/null || { echo "jq is required" >&2; exit 2; }
! grep -q 'DEBUG=true' .env                  # succeeds when the line is NOT there
```

`{ ...; }` groups commands without starting a new shell; note the spaces and the final `;`.

### `if` runs a command and checks its status

```bash
if grep -q ' ERROR ' app.log; then
  echo "errors found" >&2
elif [[ -s app.log ]]; then
  echo "clean"
else
  echo "log is empty"
fi
```

`if` doesn't take a true/false expression: it runs the command after it and branches on the exit status. `[[ ... ]]` is a command too (a Bash keyword) that succeeds or fails depending on its test:

| Test | True when |
|---|---|
| `[[ -z "$s" ]]`, `[[ -n "$s" ]]` | `s` is empty, not empty |
| `[[ "$a" == "$b" ]]`, `!=` | the strings are equal, different |
| `[[ "$f" == *.csv ]]` | the string matches a wildcard pattern (right side unquoted) |
| `[[ "$v" =~ ^[0-9]+$ ]]` | the string matches a regular expression (right side unquoted) |
| `[[ -e p ]]`, `-f`, `-d` | the path exists; is a regular file; is a folder |
| `[[ -s f ]]` | the file exists and isn't empty |
| `[[ -r p ]]`, `-w`, `-x` | you can read, write, execute it |
| `[[ cond1 && cond2 ]]`, `\|\|`, `!` | combine tests |

`[ ... ]` (the `test` command) is the older, POSIX version. It word-splits unquoted variables, so `[ $s == x ]` breaks when `s` is empty or has spaces. In Bash scripts, use `[[ ]]`; in `sh` scripts, use `[ ]` and quote everything.

### Numbers: `(( ))`

```bash
count=$(grep -c ' ERROR ' app.log)
if ((count > 10)); then echo "noisy"; fi
((total += count))
percent=$((passed * 100 / total))   # whole numbers only, rounded down: 2 of 3 gives 66
```

Multiply before you divide: `passed / total * 100` gives 0 for 2 of 3, because `2 / 3` is already 0. Bash also reads a number with a leading zero as octal, so `$((08 + 1))` is an error. That bites with dates and times: `hour=$(date +%H)` gives `08` at 8 a.m. Write `$((10#$hour + 1))` to force base 10. For decimals, use `awk` (B6) or a real language.

Inside `(( ))`, a word is treated as a variable name and evaluated. A value such as `a[$(some command)]` even runs the command. So never put untrusted input there, or next to `-eq` and friends inside `[[ ]]`, without checking it first: check that it's digits with `[[ "$x" =~ ^[0-9]+$ ]]`.

### `case`: matching one value against patterns

```bash
case "$1" in
  start | up) start_service ;;
  stop) stop_service ;;
  *.json) load_json "$1" ;;
  -h | --help) usage; exit 0 ;;
  *) echo "unknown command: $1" >&2; exit 2 ;;
esac
```

Patterns are wildcards, tried in order, and `*` catches the rest. `case` is clearer than a chain of `elif`s whenever you're matching one value.

### Loops

```bash
for f in exports/*.csv; do          # over files: let the shell expand the wildcard
  printf '%s\n' "$f"
done

for ((i = 1; i <= 3; i++)); do      # a counter
  echo "attempt $i"
done

while IFS= read -r line; do         # over lines of a file
  printf '%s\n' "$line"
done < servers.txt
```

`while IFS= read -r line` is the safe way to read lines. `-r` keeps backslashes as they are, and `IFS=` keeps leading and trailing spaces. Two traps:

1. **A last line without a newline is skipped.** `read` fills the variable but reports failure at the end of the file, so the loop stops before using it. Write `while IFS= read -r line || [[ -n "$line" ]]` to handle files from editors that don't end with a newline.
2. **Variables set inside `cmd | while` are lost.** Each part of a pipeline runs in a subshell, so a counter incremented in the loop is back to 0 afterwards. Feed the loop with a redirect instead: `done < file`, or `done < <(cmd)` for a command's output (`<(cmd)` is process substitution: the command's output, readable like a file).

If `servers.txt` has no newline at all between its last two entries, nothing in Bash can split them for you: look at the data (`cat -e` shows each line end as `$`, and a Windows line end as `^M$`).

### Worked example: check a customer's export before you load it

A customer's data team drops CSV exports in a folder each night. Before your loader runs, you want a script that fails loudly if any file is missing its header or has no rows. It's a natural first CI step:

```bash
#!/usr/bin/env bash
# check-exports.sh DIR: every CSV in DIR must start with the expected header and have rows.
# Exit status: 0 all good, 1 a problem with a file, 2 called wrong.
expected="claim_id,payer,status,billed,paid"

if (($# != 1)) || [[ ! -d "$1" ]]; then
  echo "usage: check-exports.sh DIR" >&2
  exit 2
fi

problems=0
found=0
for f in "$1"/*.csv; do
  [[ -e "$f" ]] || continue            # no matches: the pattern stays as the literal "*.csv"
  found=$((found + 1))
  IFS= read -r header < "$f" || true   # the first line; "|| true" copes with a file with no newline
  header="${header%$'\r'}"             # drop a Windows \r, if any
  rows=$(($(wc -l < "$f") - 1))
  if [[ "$header" != "$expected" ]]; then
    echo "$f: unexpected header: $header" >&2
    problems=$((problems + 1))
  elif ((rows < 1)); then
    echo "$f: no data rows" >&2
    problems=$((problems + 1))
  else
    echo "$f: $rows rows"
  fi
done

if ((found == 0)); then
  echo "no CSV files in $1" >&2
  exit 1
fi
((problems == 0))    # the script's exit status is this test's: 0 only if there were no problems
```

Three things to notice. The `[[ -e "$f" ]] || continue` line handles an empty folder, where Bash leaves the pattern `*.csv` as it is. The last line makes the script's exit status mean something without an `if`. And every problem goes to stderr while the good lines go to stdout, so the output can be kept as a report. Note that `wc -l` counts newlines, so a last row without one isn't counted; good enough for a smoke check, and the kind of limit worth writing in the script's header.

### Before you start the exercise

**Splitting each line into variables.** Give `read` several names, and it puts the first word in the first variable, the second word in the second, and so on. Without `IFS=`, it also ignores spaces at the start and end of the line:

```bash
# scores.txt has lines like:   ana 12
lineno=0
while read -r name score _ || [[ -n "$name" ]]; do
  lineno=$((lineno + 1))
  if [[ -z "$name" ]]; then continue; fi           # a blank line: go on to the next one
  if [[ "$name" == "#"* ]]; then continue; fi      # a comment
  if [[ ! "$score" =~ ^[0-9]+$ ]]; then
    echo "line $lineno: not a number: $score" >&2
    exit 2
  fi
  echo "$name scored $score"
done < scores.txt
```

- `_` catches anything left on the line that you don't need. Without it, the last variable would get the whole rest of the line.
- `continue` skips to the next time round the loop. `break` leaves the loop.
- `|| [[ -n "$name" ]]` is the fix for a last line without a newline, from trap 1 above.

To split text that's in a variable, use `<<<`, which hands a command a piece of text as its input: `read -r first rest <<< "$line"`.

**Refuse bad input first.** Check everything you were given before you do any work, and give each problem its own message. Note the order here: first that it's made of digits, and only then the arithmetic.

```bash
age="$1"
if [[ ! "$age" =~ ^[0-9]+$ ]]; then
  echo "AGE must be a whole number, got: $age" >&2
  exit 2
fi
if ((10#$age > 150)); then        # 10#: so 08 is read as 8, not as a bad octal number
  echo "AGE must be 150 or less" >&2
  exit 2
fi
```

**Plan the script before you write it.** Most scripts that check something have the same five steps: check the arguments, check the file, loop over the lines and count, check that you counted something, print the result and exit with the right status.

## Try it

1. Run `grep -q nothing-matches /etc/hosts; echo $?`, then `grep -q x /no/such/file; echo $?`. What do the two statuses tell a script?
2. Write a one-line `if` that prints "big" when `/var/log` holds more than 100 files.
3. Run `hour=08; echo $((hour + 1))`, read the error, and fix it.
4. Count the lines of a file in a `cat file | while read` loop and print the count after the loop. Then fix it with `done < file`.
5. Write a `case` that prints "csv", "json" or "other" for a file name in `$1`.

<details><summary>Answers</summary>

1. 1, then 2. 1 means grep ran and found nothing; 2 means it couldn't do its job. A script that treats both as "no match" hides a missing file.
2. `if (($(find /var/log -type f 2>/dev/null | wc -l) > 100)); then echo big; fi`.
3. "value too great for base": `08` is read as octal. Write `echo $((10#$hour + 1))`, which prints 9.
4. The first version prints 0 (or whatever the count was before the loop), because the loop ran in a subshell. With `n=0; while read -r _; do n=$((n + 1)); done < file; echo "$n"` the count survives.
5. `case "$1" in *.csv) echo csv ;; *.json) echo json ;; *) echo other ;; esac`.

</details>

## Exercise

Open [`exercises/04_gate/gate.sh`](../exercises/04_gate/gate.sh). It's an eval gate in Bash: it reads a results file of `ID pass|fail` lines, prints the pass rate, and exits 0 or 1 against a threshold, or 2 when it's called wrong. It has to get the threshold comparison exactly right with whole-number arithmetic.

```bash
cd ~/projects/bash
./run-tests.sh 04_gate
```

<details><summary>Stuck? Hints</summary>

- **Follow the five steps** above, and run the tests after each one. Some pass early.
- **Arguments:** `$#` must be exactly 2. A missing or unreadable file fails `[[ -r "$file" ]]`.
- **The loop** has the same shape as the scores example. Count every case in `total`, and the passes in `passed`. A `case` on the result needs three branches: `pass`, `fail` and `*`.
- **The verdict:** don't compare the rounded percentage. Passing means `passed * 100` is at least `threshold * total`.
- **Order matters:** print the result line before you `exit`, and print nothing on standard output for a usage problem.

</details>

**Done when:** it prints `12 passed, 0 failed`. Then compare with `solution.sh` and note one difference.

## Self-check

1. A CI step runs `./check.sh`, which prints "3 files failed validation", yet the build is green. What's wrong?

    <details><summary>Answer</summary>

    The script exits 0. CI judges only the exit status, not the words. It must `exit 1` (or end on a failing command) when there's a problem.

    </details>

2. Why is `[[ $name == "" ]]` safe in Bash when `[ $name == "" ]` isn't?

    <details><summary>Answer</summary>

    `[[ ]]` is part of Bash's syntax and doesn't word-split or glob variables inside it. `[ ]` is an ordinary command, so an empty `$name` disappears and it sees `[ == "" ]`, which fails with "unary operator expected"; a name with spaces becomes several words. With `[ ]`, quote: `[ "$name" = "" ]`.

    </details>

3. A teammate's gate works out the pass rate with `awk`, rounds it with `printf "%.0f"`, and compares that with a whole-number threshold. 2 of 3 pass and the threshold is 67. What does the gate say, what should it say, and how do you compare exactly in Bash?

    <details><summary>Answer</summary>

    It says PASS, because 66.67 rounds to 67, but 66.67% is below 67%, so it should say FAIL. Compare without dividing, so nothing is rounded: `((passed * 100 >= threshold * total))`. Here that's 200 against 201. (Bash's own division rounds down, which happens to be safe with a whole-number threshold: it can never lift a rate up to the threshold.) Exercise 04 checks this.

    </details>

4. This loop prints the right count for every line, but `total` is 0 after it. Why?

    ```bash
    total=0
    grep ERROR app.log | while read -r line; do total=$((total + 1)); done
    echo "$total"
    ```

    <details><summary>Answer</summary>

    The `while` loop is part of a pipeline, so it runs in a subshell; its `total` disappears when the loop ends. Use `while ...; done < <(grep ERROR app.log)`, or here just `grep -c ERROR app.log`.

    </details>

5. Review of B3: what does `${file%.*}` give for `report.final.csv`, and what would you use to get just `csv`?

    <details><summary>Answer</summary>

    `report.final`, because `%` removes the shortest match of `.*` from the end. `${file##*.}` gives `csv`: it removes the longest match of `*.` from the front.

    </details>

## Sources

- [GNU Bash manual: Exit Status](https://www.gnu.org/software/bash/manual/html_node/Exit-Status.html), [Conditional Constructs](https://www.gnu.org/software/bash/manual/html_node/Conditional-Constructs.html), [Bash Conditional Expressions](https://www.gnu.org/software/bash/manual/html_node/Bash-Conditional-Expressions.html) and [Shell Arithmetic](https://www.gnu.org/software/bash/manual/html_node/Shell-Arithmetic.html)
- [BashFAQ 1: how to read a file line by line](https://mywiki.wooledge.org/BashFAQ/001) and [BashFAQ 24: variables set in a pipeline loop](https://mywiki.wooledge.org/BashFAQ/024)
- [POSIX: grep, exit status](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html)

Next: [B5. Functions, arguments and scripts others can use](b5-functions-arguments.md)
