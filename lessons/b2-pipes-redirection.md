# B2. Pipes, redirection and the text tools

*[Home](../README.md) · Module 2 of 9 · Previous: [B1](b1-terminal-files-help.md) · Next: [B3. Variables, quoting and expansion](b3-variables-quoting.md)*

**Goal:** chain small tools into a pipeline that answers a question, send output and errors where you want them, and know the half-dozen text tools that do most of the work. By the end you can turn a customer's raw log into a ranked list of what's going wrong.

## Lesson

### Three streams

Every program starts with three open streams, each with a number:

| Stream | Number | Usually connected to | Used for |
|---|---|---|---|
| Standard input (stdin) | 0 | The keyboard | What the program reads |
| Standard output (stdout) | 1 | The terminal | The program's results |
| Standard error (stderr) | 2 | The terminal | Errors, warnings and progress |

Results and errors go to different streams on purpose. When you save a program's output to a file or pipe it into another program, errors still reach your screen, and the next program only sees results. This is why every script in this training prints its data on stdout and everything else on stderr. Google's style guide puts it as "All error messages should go to `STDERR`" ([Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)).

### Redirection

```bash
ls -la > listing.txt          # stdout to a file, replacing what was there
echo "checked" >> audit.txt   # stdout to a file, added to the end
sort < names.txt              # stdin from a file
make check 2> errors.txt      # stderr to a file; results still on screen
make check > all.txt 2>&1     # both to one file
grep -r token . 2>/dev/null   # throw errors away (/dev/null discards whatever is written to it)
```

`2>&1` means "send stream 2 wherever stream 1 is going right now". Redirections are read left to right, so order matters:

```bash
cmd > all.txt 2>&1    # stdout to the file, then stderr to the same place: both in the file
cmd 2>&1 > all.txt    # stderr to the terminal (where stdout was), then stdout to the file
```

Bash also has `&> all.txt` as a short form of the first line. It isn't in POSIX `sh`, where it quietly means something else: run the command in the background, then create an empty `all.txt`. Dockerfile `RUN` lines and anything started with `sh` use `sh`, so write the long form there.

**`>` empties the file first, before the command runs.** `sort names.txt > names.txt` leaves you with an empty file: the shell truncates it, then `sort` reads nothing. Write to a new file and rename it (B7 shows the safe way).

### Pipes

A pipe, `|`, connects one program's stdout to the next program's stdin. The programs run at the same time, so a pipeline over a huge log starts printing before the log has been read to the end.

```bash
grep ' ERROR ' app.log | wc -l
```

Only stdout goes through the pipe. Errors still go to the screen, which is usually what you want. To send both through, use `2>&1 |`, or `|&` in Bash.

### The text tools

These few, with `grep` from B1, handle most log and data questions. The ones shown without a file name read stdin, so they go after a pipe; typed alone, they wait for you to type input (Ctrl-C gets you out):

```bash
cut -d ',' -f 2,5 claims.csv      # fields 2 and 5, split on commas
cut -d ' ' -f 3- app.log          # field 3 to the end of the line, split on spaces
sort names.txt                    # alphabetical
sort -n counts.txt                # numeric: 9 before 10 (plain sort puts "10" before "9")
sort -rn counts.txt               # numeric, biggest first
sort -t ',' -k 3,3n data.csv      # by field 3, numerically, fields split on commas
sort -u ids.txt                   # sorted, with duplicates removed
uniq -c                           # collapse repeated neighboring lines, with a count
head -n 3                         # the first 3 lines
tail -n +2 claims.csv             # everything from line 2 on: skips a header row
wc -l                             # count lines
tr 'A-Z' 'a-z'                    # translate characters: here, uppercase to lowercase
tr -d '\r'                        # delete characters: here, the \r in Windows line endings
tee copy.txt                      # pass input through, and also write it to a file
```

`uniq` only collapses lines that are next to each other, so it almost always comes after `sort`. The pair `sort | uniq -c | sort -rn` is the shell's "count and rank".

### Worked example: which errors matter?

A customer's integration engine writes lines like these:

```text
2026-12-14T09:08:54Z ERROR export: disk full
2026-12-14T09:10:21Z INFO request ok
2026-12-14T09:12:03Z ERROR payments: connection refused
```

The question: which error messages come up most? Build the pipeline one stage at a time, and look at the output after each stage before adding the next. That's how you catch a wrong field number before it costs you.

```bash
cd ~/projects/bash/exercises/02_triage/data
grep ' ERROR ' app.log | head -n 3                     # 1. only error lines. Right lines?
grep ' ERROR ' app.log | cut -d ' ' -f 3- | head -n 3  # 2. drop timestamp and level
grep ' ERROR ' app.log | cut -d ' ' -f 3- | sort | uniq -c   # 3. count each message
grep ' ERROR ' app.log | cut -d ' ' -f 3- | sort | uniq -c | sort -rn | head -n 3   # 4. rank
```

Why `' ERROR '` with spaces? The log also has an INFO line that says `retrying ERROR-prone job 42`. Without the spaces, `grep` counts it. Check what your pattern matches: `grep ERROR app.log | grep -v ' ERROR '` shows the lines the spaces kept out.

This is the exercise, nearly. What's left is tidying the output.

**Linux and macOS:** `uniq -c` pads its counts with spaces, and GNU and BSD pad by different amounts, so strip them if another program or a test reads the output: `sed 's/^ *//'` removes spaces at the start of each line (`sed` comes properly in B6). And `sort`'s order depends on your locale: in `en_US.UTF-8` on Linux, `a` sorts next to `A` and before `B`, while `LC_ALL=C sort` compares raw bytes, so every capital comes before every lowercase letter, the same on every machine. Use `LC_ALL=C` when the order has to match across machines.

### A pipeline's exit status

A pipeline succeeds or fails according to its **last** command only. In `grep ERROR missing.log | wc -l`, `grep` fails (no such file) but `wc` succeeds and prints `0`, so the pipeline reports success. That's usually not what you want in a script. [B7](b7-production-scripts.md#strict-mode-and-where-it-stops-protecting-you) shows `set -o pipefail`, which makes a pipeline fail if any part of it fails.

### Before you start the exercise

This exercise is a whole **script**, a file of commands you run by its name, and not a function. Two things to know:

**A script passes its input to its first command.** In `./script.sh < app.log`, nothing inside the script has to mention `app.log`. The first command, if you give it no file name, reads whatever was sent in:

```bash
#!/usr/bin/env bash
# first-names.sh: the first word of each line, sorted, without duplicates
cut -d ' ' -f 1 | sort -u
```

Run it as `./first-names.sh < people.txt` or `cat people.txt | ./first-names.sh`. Leave the first line of the file as it is: it says to run the file with Bash, and B3 explains it.

**Where your answer goes.** The exercise file ends with these two lines. Delete them and put your pipeline there:

```bash
echo "not written yet" >&2
exit 1
```

## Try it

Use `exercises/02_triage/data/app.log`:

1. How many lines are WARN lines?
2. Print the first and last timestamps in the log, and nothing else.
3. Save only the error lines to `errors.txt`, and the count of them to your screen, in one pipeline using `tee`.
4. Run `ls /nonexistent /tmp > out.txt`. Where did each part of the output go, and why?
5. Count how many different levels (INFO, WARN, ERROR) appear, without knowing them in advance.

<details><summary>Answers</summary>

1. `grep -c ' WARN ' app.log` prints 6.
2. `head -n 1 app.log | cut -d ' ' -f 1`, then the same with `tail -n 1`: `2026-12-14T09:03:15Z` and `2026-12-14T11:35:49Z`.
3. `grep ' ERROR ' app.log | tee errors.txt | wc -l` prints 18.
4. The listing of `/tmp` is in `out.txt`, because it's stdout. The error about `/nonexistent` is on your screen, because `>` redirects only stdout and errors go to stderr.
5. `cut -d ' ' -f 2 app.log | sort -u | wc -l` prints 3.

</details>

## Exercise

Open [`exercises/02_triage/triage.sh`](../exercises/02_triage/triage.sh) and write the script as one pipeline. It reads a log on stdin and prints the 3 most common error messages.

```bash
cd ~/projects/bash
./run-tests.sh 02_triage
./exercises/02_triage/triage.sh < exercises/02_triage/data/app.log   # try it by hand
```

<details><summary>Stuck? Hints</summary>

- **Work on the real file first.** Go to `exercises/02_triage/data` and build the pipeline at the prompt, as in the worked example. When the output is right, move it into the script and take out the file name `app.log`.
- **Too many lines counted?** Check the spaces around `ERROR`.
- **The message is cut short?** `-f 3` is one word. `-f 3-` is the third word and everything after it.
- **The output looks right but the test fails?** Look for spaces before the count, and remove them with the `sed` command in the "Linux and macOS" note.

</details>

**Done when:** it prints `5 passed, 0 failed`. Then compare with `solution.sh` and note one difference.

## Self-check

1. A script prints results and progress messages. Its results go into a file with `> results.txt`, but the file is full of "processing..." lines. What's wrong with the script?

    <details><summary>Answer</summary>

    It prints progress on stdout instead of stderr. Progress, warnings and errors belong on stderr (`echo "processing..." >&2`), so `>` captures only the results.

    </details>

2. What does `sort data.txt > data.txt` do, and why?

    <details><summary>Answer</summary>

    It empties `data.txt`. The shell sets up the redirection, which truncates the file, before `sort` starts, so `sort` reads an empty file. Write to a new file, then rename it.

    </details>

3. Why does `uniq -c` usually come after `sort`?

    <details><summary>Answer</summary>

    `uniq` only collapses identical lines that are next to each other. Without sorting first, the same message appearing in three separate places gets three separate counts.

    </details>

4. You run `cmd 2>&1 > out.txt` to capture everything, but errors still appear on your screen. Why?

    <details><summary>Answer</summary>

    Redirections apply left to right. `2>&1` points stderr at where stdout goes at that moment, the terminal. Then `> out.txt` moves only stdout to the file. Write `cmd > out.txt 2>&1` instead.

    </details>

5. Review of B1: you want the names of files under `logs/` that contain `token`, not the matching lines. Which command, and why would you check this on a customer's handoff?

    <details><summary>Answer</summary>

    `grep -rl token logs/`. `-r` searches subfolders and `-l` prints only file names. On a handoff, it's a quick way to spot credentials sent by mistake, so the customer can rotate them.

    </details>

## Sources

- [GNU Bash manual: Redirections](https://www.gnu.org/software/bash/manual/html_node/Redirections.html) and [Pipelines](https://www.gnu.org/software/bash/manual/html_node/Pipelines.html)
- [POSIX: sort](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/sort.html), [uniq](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/uniq.html) and [cut](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/cut.html)
- [Google Shell Style Guide: STDOUT vs STDERR](https://google.github.io/styleguide/shellguide.html)

Next: [B3. Variables, quoting and expansion](b3-variables-quoting.md)
