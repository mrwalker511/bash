# B6. Data on the command line: grep, sed, awk and jq

*[Home](../README.md) · Module 6 of 9 · Previous: [B5](b5-functions-arguments.md) · Next: [B7. Production scripts](b7-production-scripts.md)*

**Goal:** answer questions about CSV, JSON and log files in one line, before you open a notebook. By the end you can ask a service's JSON logs "which requests failed, and why?" from the terminal.

## Lesson

### Regular expressions, the portable kind

A **regular expression** (regex) is a pattern for text. `grep`, `sed` and `awk` all use them. There are two POSIX flavors, basic and extended; use extended everywhere (`grep -E`, `sed -E`, and `awk` always), where `+ ? | ( ) {}` work without backslashes.

| Pattern | Matches |
|---|---|
| `.` | any one character |
| `^` and `$` | the start and the end of the line |
| `[abc]`, `[^0-9]` | one of a, b, c; one character that isn't a digit |
| `[[:digit:]]`, `[[:alpha:]]`, `[[:alnum:]]`, `[[:space:]]` | a digit, letter, letter or digit, whitespace |
| `x*`, `x+`, `x?` | zero or more x; one or more; zero or one |
| `x{3}`, `x{2,4}`, `x{6,}` | exactly 3 x; 2 to 4; 6 or more |
| `(ab\|cd)` | ab or cd |
| `\.` | a literal dot |

```bash
grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}T' app.log            # lines that start with a timestamp
grep -Eo 'request_id=[a-z0-9-]+' app.log | sort -u       # -o: print only the matching part
grep -Ec ' (ERROR|FATAL) ' app.log                        # count lines with either level
grep -Ev '^(#|$)' settings.conf                           # drop comments and blank lines
```

**Linux and macOS:** `\d`, `\w`, `\s` and `\b` aren't POSIX, and each tool picks its own subset. The one that catches most people is `\d`: macOS's `grep -E` takes it as a digit, and GNU `grep -E` on Linux doesn't, so a pattern tested on a Mac silently finds nothing on the server. GNU `grep` and `sed` do accept `\w`, `\s` and `\b`. `grep -P` (Perl syntax) is GNU only. Write `[0-9]` and `[[:space:]]` and your patterns work everywhere.

### `sed`: edit a stream

`sed` applies edits to each line as it passes through. You'll mostly use one command, `s/pattern/replacement/flags`:

```bash
sed 's/ERROR/E/' app.log                  # replace the first match on each line
sed 's/ERROR/E/g' app.log                 # every match (g for global)
sed -E 's/(user|member)_id=[0-9]+/\1_id=[ID]/g' app.log   # \1 is the first group in ( )
sed -n '10,20p' app.log                   # -n: print nothing by default; p: print lines 10 to 20
sed '/^#/d' settings.conf                 # delete lines that start with #
sed 's|/var/log|/data/logs|g' paths.txt   # any character can replace / as the separator
```

**Editing a file in place differs between systems.** GNU `sed -i 's/a/b/' f` edits `f`. BSD `sed` on a Mac reads `-i` as needing a backup suffix, so the same command fails or misreads the script; it wants `sed -i '' 's/a/b/' f`. The form that works on both is a suffix joined to the flag: `sed -i.bak 's/a/b/' f && rm f.bak`. In scripts, the clearest option is to write to a new file and rename it, which B7 turns into a habit.

### `awk`: fields, sums and counts

`awk` reads a line, splits it into fields `$1`, `$2` ... `$NF` (the last), and runs `pattern { action }` for each line where the pattern is true. It has numbers with decimals, variables and arrays keyed by strings, so it's where a pipeline goes when `cut` and `sort` aren't enough.

```bash
awk '{ print $1, $3 }' app.log                      # fields 1 and 3, split on spaces
awk -F, 'NR > 1 { print $2 }' claims.csv            # -F, splits on commas; NR > 1 skips the header
awk -F, 'NR > 1 { sum += $5 } END { printf "%.2f\n", sum }' claims.csv   # total of column 5
awk -F, 'NR > 1 { n[$2]++ } END { for (p in n) print n[p], p }' claims.csv   # rows per payer
awk 'length($0) > 500' app.log                      # a pattern with no action prints the line
awk -F, 'NF != 5 { print FILENAME ": line " NR " has " NF " fields" }' *.csv   # find broken rows
```

`NR` is the line number, `NF` the number of fields on this line, `BEGIN { }` runs before the first line and `END { }` after the last. `for (k in arr)` visits keys in no particular order, so pipe to `sort` when order matters.

Two limits to know. **`-F,` isn't a CSV parser:** a field like `"Smith, Jane"` has a comma inside quotes, and `awk` splits it in two. The last example above finds such rows. When a file has quoted fields, use a CSV-aware tool: Python's `csv` module, or DuckDB's `read_csv_auto`. And **stick to POSIX `awk`:** Linux usually has `gawk` or `mawk` and macOS has the original "one true awk"; functions like `gensub` or `asort` are `gawk` only.

### `jq`: JSON from the command line

APIs, service logs and traces are JSON, often one object per line (JSON Lines). `jq` applies a filter to each object:

```bash
jq '.' response.json                          # pretty-print
jq -r '.status' response.json                 # one field; -r prints strings without quotes
jq -c 'select(.status == "error")' t.jsonl    # keep matching objects; -c: one per line
jq -r '.error.code // "unknown"' t.jsonl      # // gives a fallback when the value is missing, null or false
jq -r '[.request_id, .latency_ms] | @tsv' t.jsonl   # fields as tab-separated columns
jq -s 'length' t.jsonl                        # -s reads every line into one array first
jq -s 'map(.latency_ms) | add / length' t.jsonl   # mean latency
```

### Worked example: which requests failed, and why?

A customer's service writes one JSON object per request, with a `request_id`, a `status` of `ok` or `error`, a `latency_ms`, and, for errors, an `error` object with a `code` and a `message`. The exercise's sample is in [`exercises/06_report/data/traces.jsonl`](../exercises/06_report/data/traces.jsonl):

```bash
cd ~/projects/bash/exercises/06_report/data
jq -s 'length' traces.jsonl                                      # how many requests
jq -s 'map(select(.status == "error")) | length' traces.jsonl    # how many failed
jq -r 'select(.status == "error") | .error.code // "unknown"' traces.jsonl | sort | uniq -c | sort -rn
                                                                 # which error is most common
jq -r 'select(.latency_ms >= 10000) | [.request_id, .latency_ms] | @tsv' traces.jsonl
                                                                 # the slow ones, as columns
jq -c 'select(.status == "error" and .error == null)' traces.jsonl
                                                                 # errors that logged no detail
jq -s 'map(.latency_ms) | max' traces.jsonl                      # the slowest request
```

The third line is error analysis in one command: it counts failures by kind, which tells you where to look first. `jq` does the JSON, and the B2 pipeline does the counting. The fifth line finds a logging gap worth raising with the customer: failures with nothing recorded about why.

### Before you start the exercise

The exercise is one script with three jobs, and each job uses one tool. These are the pieces that go beyond the one-liners above.

**One script, several subcommands.** Give each job a function, and let `case` ([B4](b4-tests-loops-exit-status.md)) pick one from the first argument:

```bash
#!/usr/bin/env bash
set -euo pipefail

usage() { echo "usage: files.sh count|biggest DIR" >&2; exit 2; }
count() { find "$1" -type f | wc -l; }
biggest() { ls -S "$1" | head -n 1; }

(($# == 2)) || usage
case "$1" in
  count) count "$2" ;;
  biggest) biggest "$2" ;;
  *) usage ;;
esac
```

`set -euo pipefail` makes the script stop when something fails, even in the middle of a pipeline, such as `jq` reading a broken line. [B7](b7-production-scripts.md#strict-mode-and-where-it-stops-protecting-you) explains it; for now, copy it.

**`awk`: a total for each name.** `n[$1]++` counts rows, and `+=` adds up a column. Use the same key for both, then print them together at the end. Say `sales.csv` has lines like `Ana,north,12.50`:

```bash
awk -F, '
  NR > 1 {
    sub(/\r$/, "")          # remove a Windows \r from the end of the line, if there is one
    rows[$1]++
    total[$1] += $3
  }
  END {
    for (name in rows) printf "%s,%d,%.2f\n", name, rows[name], total[name]
  }
' sales.csv
```

In `printf`, `%s` is text, `%d` a whole number and `%.2f` a number with 2 decimals. `sub(/pattern/, "new")` replaces the first match in the line, like `s` in `sed`.

**`sort`: by a column, and by two.** `-k3,3` means "compare field 3 only". Letters after it apply to that field: `n` as a number, `r` reversed.

```bash
sort -t, -k3,3nr totals.csv     # fields split on commas; field 3, biggest number first
sort -k1,1nr -k2 counts.txt     # field 1, biggest first; equal counts go by the text after it
```

Put `LC_ALL=C` in front so that the order is the same on every machine (B2).

**`sed`: a number that stands alone.** To replace a 4-digit PIN but not 4 digits inside a longer number, match the character on each side too, and put it back with `\1` and `\2`:

```bash
sed -E 's/(^|[^0-9])[0-9]{4}([^0-9]|$)/\1[PIN]\2/g' notes.txt
```

`(^|[^0-9])` means "the start of the line, or one character that isn't a digit". There's a catch: in `1234 5678`, the first match uses up the space, so the second number has nothing in front of it to match. Running the same edit twice fixes that. `-e` gives `sed` several edits, done in order:

```bash
pin='s/(^|[^0-9])[0-9]{4}([^0-9]|$)/\1[PIN]\2/g'
sed -E -e 's/colour/color/g' -e "$pin" -e "$pin" notes.txt
```

## Try it

Use the files in `exercises/06_report/data/`:

1. With `grep -E`, count the trace lines whose latency is 30000 ms or more. (Hint: five digits starting with 3 to 9, or six or more digits.)
2. With `awk`, print the claim IDs whose `paid` is less than `billed`. Watch out for the `\r` at the end of each line.
3. With `sed`, print `claims.csv` with its header line removed and its `\r` characters stripped.
4. With `jq`, print the `request_id` of every error with no `error` object.
5. With `jq -s`, print the mean `latency_ms` of the requests whose status is `ok`.

<details><summary>Answers</summary>

1. `grep -cE '"latency_ms":([3-9][0-9]{4}|[0-9]{6,})' traces.jsonl` prints 2. Comparing numbers with a regex is clumsy; `jq` does it better: `jq -c 'select(.latency_ms >= 30000)' traces.jsonl`.
2. `awk -F, 'NR > 1 { sub(/\r$/, ""); if ($5 + 0 < $4 + 0) print $1 }' claims.csv` prints every claim except `c-1003`. Adding 0 makes sure both sides are compared as numbers.
3. `sed -e 1d -e $'s/\r$//' claims.csv`. In `$'...'`, Bash itself turns `\r` into the real character, so it doesn't matter whether this `sed` knows `\r`.
4. `jq -r 'select(.status == "error" and .error == null) | .request_id' traces.jsonl` prints `r-06`.
5. `jq -s 'map(select(.status == "ok").latency_ms) | add / length' traces.jsonl` prints 726.

</details>

## Exercise

Open [`exercises/06_report/report.sh`](../exercises/06_report/report.sh). It has three subcommands: `payers` totals a claims CSV by payer with `awk`, `errors` counts error codes in a JSON Lines trace with `jq`, and `redact` masks emails and SSN-shaped numbers with portable `sed -E`. The claims file has Windows line endings, as customer files often do.

```bash
cd ~/projects/bash
./run-tests.sh 06_report
```

<details><summary>Stuck? Hints</summary>

- **Start from `files.sh` above** and change the names. Add a check that the file can be read, with exit status 2. Then do one job at a time: `./run-tests.sh 06_report -k payers` runs only the tests for that job.
- **`payers`:** the payer is field 2 and the paid amount is field 5. Sort after `awk`, by the third field of what it printed.
- **`errors`:** the third `jq` command in the worked example gives one code per line. Count them as in B2, remove the spaces in front of the counts, then sort by two keys.
- **`redact`, emails:** write the pattern in the order the task describes it: `[[:alnum:]._%+-]+`, then `@`, then letters, digits, dots or dashes, then `\.`, then letters.
- **`redact`, SSNs:** the PIN example with a different number in the middle.

</details>

**Done when:** it prints `10 passed, 0 failed`. Then compare with `solution.sh` and note one difference.

A caution on `redact`: pattern matching catches the obvious shapes, and that's all. De-identifying health data under HIPAA means one of two defined methods, removing 18 kinds of identifier (Safe Harbor) or a formal expert determination, not a regex. Use redaction like this as a safety net on logs you share for debugging, and keep real patient data out of logs in the first place.

## Self-check

1. `grep -E '\d{3}-\d{4}'` works on your Mac and finds nothing on the customer's Linux server. Why, and what's the portable version?

    <details><summary>Answer</summary>

    `\d` is Perl syntax, not POSIX. macOS's `grep -E` accepts it as an extra; GNU `grep -E` doesn't treat it as a digit. Use `[0-9]{3}-[0-9]{4}`, which means the same everywhere.

    </details>

2. `awk -F, '{ print $3 }' customers.csv` prints the wrong column for some rows. What's the likely cause, and how do you confirm it?

    <details><summary>Answer</summary>

    Some fields contain commas inside quotes, like `"Smith, Jane"`, which `-F,` splits. Confirm by counting fields per row: `awk -F, '{ print NF }' customers.csv | sort | uniq -c` shows rows with more fields than the header. Then use a real CSV parser.

    </details>

3. Why is `sed -i 's/old/new/' config.yml` a risky line in a script meant for Linux and macOS, and what would you write instead?

    <details><summary>Answer</summary>

    GNU and BSD `sed` read `-i` differently: BSD needs a backup suffix argument. Use `sed -i.bak 's/old/new/' config.yml && rm config.yml.bak`, or write to a temporary file and `mv` it into place.

    </details>

4. In `jq`, what's the difference between `jq '.latency_ms' t.jsonl` and `jq -s 'map(.latency_ms)' t.jsonl`?

    <details><summary>Answer</summary>

    The first runs the filter once per object and prints one number per line. The second slurps every object into one array first, then maps over it, so you get one array and can compute across all lines, like a sum or a mean.

    </details>

5. Review of B5: why declare `local result` on one line and assign `result="$(jq ...)"` on the next?

    <details><summary>Answer</summary>

    In `local result="$(jq ...)"`, the line's exit status is `local`'s, always 0, so a failing `jq` goes unnoticed even under `set -e`. Split, the assignment's status is `jq`'s.

    </details>

## Sources

- [POSIX: regular expressions](https://pubs.opengroup.org/onlinepubs/9799919799/basedefs/V1_chap09.html), [awk](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/awk.html) and [sed](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/sed.html)
- [The jq manual](https://jqlang.org/manual/)
- [HHS: methods for de-identification of PHI](https://www.hhs.gov/hipaa/for-professionals/special-topics/de-identification/index.html)

Next: [B7. Production scripts: fail safely, clean up, retry](b7-production-scripts.md)
