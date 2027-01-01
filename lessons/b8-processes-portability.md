# B8. Processes, parallel jobs and portability

*[Home](../README.md) · Module 8 of 9 · Previous: [B7](b7-production-scripts.md) · Next: [B9. Capstone](b9-capstone-preflight.md)*

**Goal:** run work in parallel without losing track of failures, stop processes cleanly, run commands on another machine, write scripts that behave the same on Linux, macOS and inside a container, and know when a script should stop being Bash. By the end you can run a slow step over many inputs, a few at a time.

## Lesson

### Processes and signals

Every running program is a **process** with an ID (PID). `$$` is your script's own PID and `$!` is the PID of the last thing you started in the background.

```bash
ps aux | grep '[u]vicorn'      # find a process; [u] stops grep from matching itself
pgrep -fl uvicorn              # the same, more simply
kill 4242                      # send TERM: "please stop", which a program can catch and clean up
kill -INT 4242                 # what Ctrl-C sends
kill -KILL 4242                # can't be caught or ignored; no cleanup happens. Last resort.
```

Send TERM first, give the program a few seconds, and use KILL only if it's still there. Docker does the same when you run `docker stop`: TERM, then KILL after a grace period (10 seconds by default for Linux containers) ([Docker: docker container stop](https://docs.docker.com/reference/cli/docker/container/stop/)).

### Subshells and the environment

`( ... )` runs commands in a **subshell**, a copy of the current shell. Changes inside it, like `cd` or setting a variable, vanish when it ends. `{ ...; }` groups commands in the current shell. `$( ... )` and each part of a pipeline are subshells too, which is why B4's pipe-into-`while` counter was lost.

```bash
(cd /tmp && ls)       # you're still in the original folder afterwards
{ echo a; echo b; } > both.txt
```

The environment only flows down: a child process gets a copy of the exported variables, and nothing it changes comes back to the parent.

### Background jobs and `wait`

```bash
./load.sh claims.csv &          # start in the background
pid=$!
./load.sh payers.csv            # meanwhile, do something else
wait "$pid"                     # wait for that one job; $? is now its exit status
echo "load finished with $?"
```

`wait` with no arguments waits for every background job (and returns 0). `wait -n` (Bash 4.3+) returns when any one job finishes, which is how you keep a fixed number running:

```bash
max=4
for f in data/*.csv; do
  while (($(jobs -rp | wc -l) >= max)); do wait -n; done   # jobs -rp: PIDs of running jobs
  ./load.sh "$f" > "logs/${f##*/}.log" 2>&1 &
done
wait
```

That loop has two gaps a production version must close, and the exercise closes both. **It loses failures:** plain `wait` doesn't tell you which jobs failed. Have each job write its own status to a file, or `wait` on each PID. **Ctrl-C doesn't reach the jobs:** the Bash manual says that "when job control is not in effect, asynchronous commands ignore SIGINT and SIGQUIT" ([Signals](https://www.gnu.org/software/bash/manual/html_node/Signals.html)), and killing your script doesn't kill its children. Trap TERM and INT, and kill the jobs still running (`jobs -p` lists them) before you exit.

### `xargs -P`: parallel in one line

For simple cases, `xargs` builds and runs the commands for you:

```bash
find data -name '*.csv' -print0 | xargs -0 -n 1 -P 4 ./load.sh
```

`-print0` and `-0` separate names with a null byte instead of a newline, so any file name works. `-n 1` passes one name per command and `-P 4` runs four at a time. `xargs` exits non-zero if any command failed (GNU `xargs` uses 123), but it doesn't say which one, and the outputs of parallel commands interleave. When you need a per-input result, write the loop.

### Running commands on another machine

```bash
ssh app-01 'df -h /data && systemctl is-active app'
ssh app-01 bash -s -- /data < check-disk.sh    # run a local script there, with /data as $1
```

The command string after `ssh host` is parsed twice: once by your shell, then again by the shell on the far side. Single quotes keep your shell's hands off it. For anything longer than a line, send a script on stdin with `bash -s`, as in the second line, instead of fighting nested quotes. Inside a `while read` loop, use `ssh -n`: otherwise `ssh` reads the rest of the loop's input and the loop ends after one host. On a customer's machines, agree first on what you're allowed to run, and keep a log of what you ran.

### Linux and macOS: the differences that bite

| Task | Linux (GNU) | macOS (BSD) | What works on both |
|---|---|---|---|
| Edit a file in place | `sed -i 's/a/b/' f` | `sed -i '' 's/a/b/' f` | `sed -i.bak 's/a/b/' f && rm f.bak`, or a temporary file and `mv` |
| Date arithmetic | `date -d '2 days ago'` | `date -v-2d` | Do date math in Python, or pass dates in |
| File size or time | `stat -c %s f` | `stat -f %z f` | `wc -c < f` for size |
| Full path of a file | `readlink -f f` | `readlink -f f` since macOS 12.3 ([Scripting OS X](https://scriptingosx.com/2022/03/some-cli-updates-in-macos-monterey)) | `cd "$(dirname "$f")" && pwd` |
| Perl-style regex | `grep -P` | not available | POSIX classes with `grep -E` (B6) |
| SHA-256 of a file | `sha256sum f` | `shasum -a 256 f` | Check which exists with `command -v`, as `fetch.sh` does |
| Time limit on a command | `timeout 30 cmd` | not installed by default | `curl --max-time`, or your own background job and `kill` |
| File locking | `flock` | not available | `mkdir lockdir` succeeds for exactly one process, so it works as a lock |
| Counts from `wc -l < f`, `uniq -c` | `wc` not padded, `uniq` padded | both padded, by different amounts | `$(( $(wc -l < f) ))`, or `sed 's/^ *//'` |
| Bash itself | 5.x | 3.2 at `/bin/bash` | `#!/usr/bin/env bash` with Homebrew's Bash first on `PATH` |

The same split exists inside containers. Some images have no Bash at all: Alpine has only BusyBox's `sh`. Debian and Ubuntu images include Bash, but their `/bin/sh` is `dash`, which doesn't have Bash's extras. A Dockerfile's `RUN` line runs with `/bin/sh -c`. So a script that runs in a container either installs Bash, or is written for POSIX `sh` with `#!/bin/sh`. ShellCheck checks a `#!/bin/sh` script for Bash-only features, like `[[ ]]` and arrays, and flags each one.

### When to stop writing Bash

Google's style guide is blunt: "If you are writing a script that is more than 100 lines long, or that uses non-straightforward control flow logic, you should rewrite it in a more structured language *now*. Bear in mind that scripts grow." It also says shell is acceptable "if you're mostly calling other utilities and are doing relatively little data manipulation" ([Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)).

In customer work, move to Python when any of these is true:

- You're parsing structured data beyond a `jq` filter or an `awk` sum: real CSV with quoted fields, nested JSON you transform, or anything you'd join.
- You need decimals, dates, or data structures beyond a flat array and a string-keyed map.
- Error handling spans several steps that each need their own recovery.
- You need tests beyond "run it and check the output", or other people will extend it.

Keep Bash for what it's best at: glue between programs, a setup or deploy step, a check that has to run before anything else is installed. That last one is why this repo's [`preflight.sh`](../bin/preflight.sh), at about 200 lines, is still Bash: it checks whether Python and the rest are even there, so it can't depend on them. That's a reasoned exception, and it's written down in the script's header, which is the point: when you break a guideline, know why and say so.

### Before you start the exercise

**Knowing which job failed.** Save each job's PID in an array, in the order you start them. Later, `wait` on each PID gives you that job's exit status, even if it ended long ago:

```bash
hosts=(app-01 app-02 app-03)
pids=()
workdir="$(mktemp -d)"
for i in "${!hosts[@]}"; do                          # the indexes: 0, 1, 2
  ping -c 1 "${hosts[$i]}" > "$workdir/$i.log" 2>&1 &
  pids+=("$!")
done
for i in "${!hosts[@]}"; do
  code=0
  wait "${pids[$i]}" || code=$?                      # this job's own exit status
  echo "${hosts[$i]}: $code"
done
```

Everything shares the index: job 1 is `hosts[1]`, `pids[1]` and `1.log`. Naming the log files by number also avoids trouble with file names that have spaces or slashes in them.

**Running a command you were given.** A command's name can come from a variable: `"$cmd" "$file"` runs whatever `cmd` holds, with `file` as its argument.

**Stopping the jobs when you're stopped.** Put it in the cleanup function that `trap` runs (B7). `jobs -p` lists the PIDs of your background jobs. Here the missing quotes are on purpose, so that each PID becomes its own argument:

```bash
cleanup() {
  local pids
  pids="$(jobs -p)"
  if [[ -n "$pids" ]]; then
    # shellcheck disable=SC2086 # split the list of PIDs on purpose
    kill $pids 2>/dev/null
  fi
  rm -rf -- "$workdir"
}
```

## Try it

1. Start `sleep 300 &`, find it with `pgrep -fl sleep`, stop it with `kill`, and check `$?` after `wait` on its PID. Which number is it, and why?
2. Run `x=1; (x=2); echo $x`, then `x=1; { x=2; }; echo $x`.
3. Run three `sleep 1` commands in parallel with `&` and `wait`, and time the whole thing with `time`.
4. With `find -print0` and `xargs -0 -P 2`, run `wc -l` on every CSV under `exercises/`.
5. Rewrite `sed -i 's/Medicaid/MCD/' copy.csv` in the form that works on both Linux and macOS, and check the result.

<details><summary>Answers</summary>

1. 143, which is 128 + 15: TERM is signal 15.
2. 1, then 2. `( )` is a subshell, so its change is lost; `{ }` runs in the current shell.
3. `time { sleep 1 & sleep 1 & sleep 1 & wait; }` takes about 1 second, not 3.
4. `find exercises -name '*.csv' -print0 | xargs -0 -n 1 -P 2 wc -l`.
5. `cp exercises/06_report/data/claims.csv copy.csv`, then `sed -i.bak 's/Medicaid/MCD/' copy.csv && rm copy.csv.bak`. `grep -c MCD copy.csv` prints 3.

</details>

## Exercise

Open [`exercises/08_batch/batch.sh`](../exercises/08_batch/batch.sh). It runs a command over many files, at most N at a time, keeps each job's output out of the terminal, reports every file's result in the order given with the tail of each failure's output, and stops its jobs cleanly when it's killed. Two of the tests time it, to check it really runs in parallel and really respects the limit.

```bash
cd ~/projects/bash
./run-tests.sh 08_batch
```

<details><summary>Stuck? Hints</summary>

- **Put two examples together:** the `max` loop from "Background jobs and `wait`", which limits how many run, and the `hosts` loop, which remembers the PIDs.
- **Leave out `set -e`.** Jobs are expected to fail here, and you check each status yourself. `set -uo pipefail` is fine.
- **After the options,** the first argument is the command. Save it, `shift`, and the files are what's left: `files=("$@")`.
- **The report** comes after every job has finished: one line per file on standard output, then `tail -n 5` of each failed job's log on standard error.
- **Killed?** `trap 'exit 143' TERM` and `trap 'exit 130' INT`. Exiting then runs your `EXIT` trap, which stops the jobs.

</details>

**Done when:** it prints `7 passed, 0 failed`, and ShellCheck has nothing to say about your script. Then compare with `solution.sh` and note one difference.

## Self-check

1. You stop a script with Ctrl-C, but its background jobs keep running and writing files. Why, and what should the script do?

    <details><summary>Answer</summary>

    Without job control, which scripts don't have, background jobs ignore SIGINT, and stopping a parent doesn't stop its children. The script should trap INT and TERM and kill its running jobs (`kill $(jobs -p)`) before exiting.

    </details>

2. Why send TERM before KILL?

    <details><summary>Answer</summary>

    TERM can be caught, so the program can finish writing, remove temporary files and exit cleanly. KILL can't be caught: the process stops mid-write, with no cleanup. Use KILL only when TERM hasn't worked after a grace period.

    </details>

3. A teammate's script uses `date -d yesterday +%F`. It works in CI and fails on their Mac. What's happening, and what would you do?

    <details><summary>Answer</summary>

    `-d` is a GNU `date` option; macOS's BSD `date` uses `-v-1d` instead. Either do the date math in Python, pass the date in as an argument, or detect which `date` you have. Don't maintain two code paths unless you must.

    </details>

4. Your `#!/bin/bash` script works locally and fails in an Alpine-based container with "not found". Why?

    <details><summary>Answer</summary>

    Alpine images don't include Bash; `/bin/sh` is BusyBox. Either install Bash in the image, or write the script for POSIX `sh` (`#!/bin/sh`, no `[[ ]]`, arrays or other Bash-only features) and let ShellCheck check it.

    </details>

5. Review of B7: why does this repo's `fetch.sh` write the download to a temporary file in the destination's own folder, not in `/tmp`?

    <details><summary>Answer</summary>

    The final `mv` must be a rename within one filesystem, which is atomic: readers see the old file or the new one. `/tmp` is often a different filesystem, and a move across filesystems is a copy, which a reader can catch half done.

    </details>

## Sources

- [GNU Bash manual: Signals](https://www.gnu.org/software/bash/manual/html_node/Signals.html), [Job Control Builtins](https://www.gnu.org/software/bash/manual/html_node/Job-Control-Builtins.html) and [Command Execution Environment](https://www.gnu.org/software/bash/manual/html_node/Command-Execution-Environment.html)
- [POSIX: xargs](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/xargs.html)
- [Docker: docker container stop](https://docs.docker.com/reference/cli/docker/container/stop/)
- [Scripting OS X: CLI updates in macOS Monterey](https://scriptingosx.com/2022/03/some-cli-updates-in-macos-monterey)
- [Google Shell Style Guide: when to use shell](https://google.github.io/styleguide/shellguide.html)

Next: [B9. Capstone: a preflight check for customer environments](b9-capstone-preflight.md)
