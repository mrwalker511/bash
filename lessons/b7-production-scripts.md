# B7. Production scripts: fail safely, clean up, retry

*[Home](../README.md) · Module 7 of 9 · Previous: [B6](b6-data-tools.md) · Next: [B8. Processes, parallel jobs and portability](b8-processes-portability.md)*

**Goal:** write scripts that are safe to run on a customer's machine: they stop at the first real problem, never leave a half-written file, clean up after themselves even when killed, retry what's worth retrying, and are safe to run twice. By the end you'll have a download step that survives a flaky connection.

## Lesson

### Strict mode, and where it stops protecting you

Most production scripts start with:

```bash
set -euo pipefail
```

What each part does, in the Bash manual's words ([The Set Builtin](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html)):

- `-e` (errexit): "Exit immediately if a pipeline ... returns a non-zero status."
- `-u` (nounset): treat unset variables as an error; "a non-interactive shell will exit." This catches typos like `$DATA_DRI`, which would otherwise expand to nothing, so a line like `rm -rf "$DATA_DRI/"*` would act on `/`.
- `-o pipefail`: "the return value of a pipeline is the value of the last (rightmost) command to exit with a non-zero status, or zero if all commands in the pipeline exit successfully." Without it, `curl ... | sort > names.txt` reports success when the download failed.

**`-e` has deliberate exceptions, and they surprise people.** The shell doesn't exit when the failing command is part of the test in an `if`, `while` or `until`, any command in an `&&` or `||` list except the last one, any command in a pipeline but the last (unless `pipefail` is on), or a command inverted with `!`. Two more cases catch almost everyone:

```bash
set -e
get() {
  local out="$(curl -fsS "$url")"   # a failure never exits: the status is local's, not curl's (B5)
}
count=0
((count++))                         # exits! (( )) returns 1 when the result is 0, and count++ gives 0
```

Google's guide gives that second one as an example: "`set -e; i=0; (( i++ ))` will cause the shell to exit" ([Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)). Write `count=$((count + 1))` instead. And a function called as an `if` condition runs with `-e` switched off for its whole body.

Two more to know:

- **`$( ... )` doesn't inherit `-e`.** In `x="$(step1; step2)"`, a failing `step1` is ignored and `step2` still runs. `shopt -s inherit_errexit` (Bash 4.4+) makes it stop.
- **`pipefail` can fail a pipeline that worked.** In `big_command | head -n 1`, `head` exits after one line, and `big_command` is then killed by a signal, SIGPIPE, for writing to a closed pipe. The pipeline's status is 141 (128 + 13), and `-e` stops the script. (Some CI runners, GitHub's Linux ones included, ignore SIGPIPE; there `big_command` gets a write error instead and exits with its own status, often 1.) It depends on timing and the amount of output, so it may fail only now and then. Where stopping early is fine, say so: `first="$(big_command | head -n 1 || true)"`.

Because of these rules, experienced people disagree about `set -e`. The BashFAQ's main author recommends "don't use `set -e`. Add your own error checking instead," and the page records other views too ([BashFAQ 105](https://mywiki.wooledge.org/BashFAQ/105)). This course's position: use `set -euo pipefail` as a safety net, and still check the commands that matter explicitly, with `if` or `|| die`, so the script says what failed. The net catches what you forgot; the explicit checks carry the real error handling.

### Errors people can act on

```bash
readonly PROG="${0##*/}"
log() { printf '%s %s: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$PROG" "$*" >&2; }
die() { log "error: $1"; exit "${2:-1}"; }

[[ -r "$config" ]] || die "can't read config file $config" 2
command -v docker >/dev/null || die "docker is required but not installed" 2
```

Timestamps in UTC, the script's name, and what's wrong with which file. When a customer's engineer sends you the output, those three things are what you need.

### Cleaning up: `trap`

`trap` runs a command when the script exits or receives a signal:

```bash
tmpdir=""
cleanup() { if [[ -n "$tmpdir" ]]; then rm -rf -- "$tmpdir"; fi; }
trap cleanup EXIT          # on every exit: normal end, exit, or set -e stopping the script
trap 'exit 130' INT        # Ctrl-C: exit with 128 + 2; exiting runs the EXIT trap
trap 'exit 143' TERM       # kill, or a container stopping: 128 + 15
tmpdir="$(mktemp -d)"
```

Why `if` in `cleanup`, and not `[[ -n "$tmpdir" ]] && rm ...`? With `&&`, `cleanup` returns 1 whenever there's nothing to delete, and under `set -e` that 1 becomes the exit status of a script that succeeded.

One subtlety matters for long waits. The Bash manual says that if Bash "is waiting for a command to complete and receives a signal for which a trap has been set, it will not execute the trap until the command completes", but the `wait` builtin "will return immediately" ([Bash manual: Signals](https://www.gnu.org/software/bash/manual/html_node/Signals.html)). So `sleep 60` in a retry loop delays a `kill` by up to a minute, while `sleep 60 & wait $!` lets the trap run at once. That's why a container platform's stop signal sometimes seems to be ignored.

### Temporary files and atomic writes

- **Always `mktemp`**, never a fixed name like `/tmp/data.csv`. A fixed name collides with a second copy of your script, and on a shared machine another user can create it first.
- **Write to a temporary file, then rename it into place.** POSIX says `rename()`, which `mv` uses within one filesystem, replaces the target atomically: anyone reading the file sees the old version or the new one, never half of each ([POSIX: rename](https://pubs.opengroup.org/onlinepubs/9799919799/functions/rename.html)). So make the temporary file in the same folder as the target, `mktemp "$dir/.name.XXXXXX"`, because a rename across filesystems becomes a copy, which isn't atomic.

```bash
tmp="$(mktemp "$(dirname "$out")/.report.XXXXXX")"
generate_report > "$tmp"       # if this fails, set -e stops the script and the trap deletes $tmp
chmod 644 "$tmp"               # mktemp makes files only you can read; open it up if others need it
mv -f -- "$tmp" "$out"         # readers of $out never see a half-written report
```

### Idempotence: safe to run twice

An **idempotent** script gives the same result whether you run it once or five times. It's what lets a customer's engineer re-run your script after a failure without calling you. The habits:

- `mkdir -p` instead of `mkdir`; `ln -sfn` to replace a symlink; `cp` to a temporary name and `mv`.
- Check before you act: skip a download when the file already matches its checksum; skip creating a user who exists.
- Refuse to overwrite what you didn't create, and say so.

### Retries, backoff and timeouts

Networks fail briefly all the time. Retry failures that may be temporary, like a dropped connection or a 503, a few times, waiting longer each time (exponential backoff), and give up with a clear error. Don't retry what won't change, like a 404 or a bad password.

```bash
for ((n = 1; n <= attempts; n++)); do
  if curl -fsSL --connect-timeout 10 --max-time 300 -o "$tmp" -- "$url"; then
    break
  fi
  ((n == attempts)) && die "giving up on $url after $attempts attempts"
  log "attempt $n failed; retrying in ${delay}s"
  sleep "$delay" & wait $!
  delay=$((delay * 2))
done
```

`curl` has its own `--retry` option too, which is fine for curl alone; a loop like this works for any command. This short version retries every failure; `bin/fetch.sh` also reads the HTTP status, so it can stop at once on a 404. Always set timeouts on network calls (`--connect-timeout`, `--max-time`), or one hung connection hangs the whole deploy. When files may be large, `--speed-limit 1 --speed-time 60` is a better fit than `--max-time`: it gives up only when the transfer has stalled for a minute. **Linux and macOS:** the `timeout` command, which stops any command after a time limit, is part of GNU coreutils and isn't on macOS unless you add it with `brew install coreutils`.

### ShellCheck: let a linter find the bugs

[ShellCheck](https://www.shellcheck.net/) reads a script and points out bugs before you run it: unquoted variables, `local x="$(cmd)"`, a `cd` without `|| exit`, and hundreds more. Every warning has a code and a wiki page explaining it, such as [SC2086](https://www.shellcheck.net/wiki/SC2086) for unquoted expansions.

```bash
shellcheck deploy.sh
```

Fix what it reports. When a warning is wrong for a specific line, turn it off on that line with the reason, so the next reader knows it was deliberate:

```bash
# shellcheck disable=SC2086 # the list of IDs is meant to split into separate arguments
kill $pids
```

Run it in CI next to your tests. B9 sets that up.

### The production template

[`templates/script.sh`](../templates/script.sh) puts this module together: strict mode, `log` and `die`, a `-h` built from the header comment, `-n` for a dry run through a `run` function, `-v`, a `need` check for required tools, `mktemp` with a cleanup trap, and `main "$@"`. Copy it when you start a script someone else will run.

### Worked example: a download step that survives

Read [`bin/fetch.sh`](../bin/fetch.sh), about 140 lines. It downloads a URL to a file with every habit above: `-f` so an HTTP error page isn't saved as data, a temporary file in the target folder and an atomic `mv`, retries with backoff and an interruptible wait, no retry on answers that won't change such as a 404, a limit on stalled transfers, an optional SHA-256 check, a skip when the file already matches, and traps that remove the temporary file on any exit. Its header says what it promises, and its exit statuses mean one thing each.

Here's how you'd use it for a set of public data files. Put the URLs in `data/urls.txt`, one per line, then:

```bash
cd ~/projects/my-project
mkdir -p data/raw
while IFS= read -r url || [[ -n "$url" ]]; do
  [[ -z "$url" || "$url" == "#"* ]] && continue
  ~/projects/bash/bin/fetch.sh -r 5 "$url" "data/raw/${url##*/}" || exit 1
done < data/urls.txt
sha256sum data/raw/* > data/SHA256SUMS    # on a Mac: shasum -a 256 data/raw/*
```

The last line records what you downloaded. Many sources don't publish checksums, so record your own the first time; next time, `sha256sum -c data/SHA256SUMS` (on a Mac, `shasum -a 256 -c data/SHA256SUMS`) proves a teammate has exactly the same data, which is what makes a result reproducible.

### Before you start the exercise

`fetch.sh` is the longest script so far, but it's made of pieces you can write and try one at a time.

**Keeping a command's exit status.** In the `else` branch, `$?` is still the status of the command that failed. Save it at once, because the next command replaces it:

```bash
if curl -fsSL -o page.html "$url"; then
  echo "saved" >&2
else
  code=$?
  echo "curl failed with status $code" >&2
fi
```

**Asking curl for the HTTP status.** `-w '%{http_code}'` makes `curl` print the status, such as 200 or 404, when it finishes. The page itself goes to the `-o` file, so you can capture the status by itself. It's `000` when nothing answered:

```bash
if http="$(curl -fsSL -w '%{http_code}' -o page.html "$url")"; then
  echo "got it: $http" >&2
fi
case "$http" in
  429) echo "asked too often: try later" >&2 ;;
  4??) echo "this won't change: give up" >&2 ;;    # ? is any one character: 400 to 499
esac
```

**Doubling a wait that may be a fraction.** Bash can't do `0.5 * 2`, so let `awk` do it. `-v` passes a value in, and `BEGIN` runs without reading any input:

```bash
delay="${WAIT:-1}"                                       # from the environment, or 1
delay="$(awk -v d="$delay" 'BEGIN { print d * 2 }')"
```

**A checksum on any system.** Linux has `sha256sum`, and some Macs have only `shasum`. Both print the checksum, a space, then the file's name, so keep the first field. Checksums may be written in capitals, so turn yours into lowercase with `tr 'A-F' 'a-f'` before you compare.

```bash
sha256() {
  if command -v sha256sum >/dev/null; then
    sha256sum "$1" | cut -d ' ' -f 1
  else
    shasum -a 256 "$1" | cut -d ' ' -f 1
  fi
}
```

**The two halves of a path.** `dirname "$dest"` prints the folder, and prints `.` when there isn't one. `${dest##*/}` is the name (B3).

**The order of work:** read the options, check them all, stop if the file is already right, make the temporary file, download with retries, check the checksum, move the file into place.

## Try it

1. Run `bash -c 'set -e; i=0; ((i++)); echo reached'`. Then change it to `i=$((i + 1))`.
2. Run `bash -c 'set -u; echo "$UNDEFINED_THING"'` and read the message.
3. Run `bash -c 'false | true; echo $?'`, then with `set -o pipefail;` in front.
4. Write a 10-line script that makes a temporary folder, traps its removal on `EXIT`, sleeps 30 seconds in the background with `wait`, and prints the folder's name. Kill it from another terminal with `kill PID` and check the folder is gone.
5. Run `shellcheck` on your B4 or B5 exercise answer and fix everything it reports.

<details><summary>Answers</summary>

1. The first prints nothing and exits 1: `((i++))` gives 0, which counts as failure. The second prints `reached`.
2. `UNDEFINED_THING: unbound variable`, and a non-zero exit status.
3. 0, then 1. Without `pipefail` only `true`, the last command, counts.
4. One way:

    ```bash
    #!/usr/bin/env bash
    set -euo pipefail
    tmpdir=""
    cleanup() { if [[ -n "$tmpdir" ]]; then rm -rf -- "$tmpdir"; fi; }
    trap cleanup EXIT
    trap 'exit 143' TERM
    tmpdir="$(mktemp -d)"
    echo "PID $$, folder $tmpdir"
    sleep 30 &
    wait $!
    ```

    `kill PID` ends it at once and the folder is gone. With a plain `sleep 30`, both would wait for the sleep to finish.
5. Each warning's code has a page at `https://www.shellcheck.net/wiki/SCnnnn`.

</details>

## Exercise

Open [`exercises/07_fetch/fetch.sh`](../exercises/07_fetch/fetch.sh). Write `fetch.sh` yourself from its seven requirements, starting from the template, before reading this repo's version. The tests use `file://` URLs, which `curl` reads like any other, and a fake `curl` on `PATH` that fails a set number of times, which is how you test retry logic without a network. One test kills your script during a backoff wait and checks it cleans up at once.

```bash
cd ~/projects/bash
./run-tests.sh 07_fetch
shellcheck exercises/07_fetch/fetch.sh
```

<details><summary>Stuck? Hints</summary>

- **Add the template under the task's comment:** `tail -n +2 templates/script.sh >> exercises/07_fetch/fetch.sh`, then delete the two "not written yet" lines. It has the strict mode, `log`, `die`, traps and option loop already. Change `tmpdir` to one temporary file.
- **Get a plain download working first,** with no options. Then add one requirement at a time, in the order they're numbered.
- **Checks that exit 2:** `-r` matches `^[1-9][0-9]*$`. `-s` in lowercase matches `^[0-9a-f]{64}$`. The folder passes both `-d` and `-w`, and DEST itself isn't a folder (`-d`).
- **The retry loop** in "Retries, backoff and timeouts" is the right shape. Replace its doubling with the `awk` one, and stop early on a 4xx.
- **Killed during the wait?** `sleep "$delay" &` and then `wait $!`, with traps on both INT and TERM.
- **Nothing on standard output:** `log` must end in `>&2`, and the `-w` output must be captured.

</details>

**Done when:** it prints `14 passed, 0 failed` and ShellCheck prints nothing. Then compare with [`bin/fetch.sh`](../bin/fetch.sh) and note one difference.

## Self-check

1. Your script has `set -e`, and `cleanup_old_files` fails halfway, yet the script carries on. It's called as `if cleanup_old_files; then ...`. Why didn't `-e` stop it?

    <details><summary>Answer</summary>

    A command that's part of an `if` test is exempt from `-e`, and that includes everything inside a function called there: `-e` is ignored for the whole body. Check the failing command inside the function explicitly (`cmd || return 1`).

    </details>

2. A script writes `results.csv` directly, and a dashboard reads it every minute. Once a week the dashboard shows half the rows. What's happening, and what's the fix?

    <details><summary>Answer</summary>

    The dashboard sometimes reads while the script is still writing. Write to a temporary file in the same folder (`mktemp "$dir/.results.XXXXXX"`), then `mv` it over `results.csv`: a rename within one filesystem is atomic, so readers see the old file or the new one.

    </details>

3. A container platform sends TERM to your script, waits 10 seconds, then kills it, and your cleanup never runs. The script is in `sleep 30` between retries. Why, and what changes?

    <details><summary>Answer</summary>

    Bash runs a trap only after the foreground command finishes, so the TERM trap waits for `sleep 30`, and the platform kills the script first. Run `sleep 30 & wait $!`: `wait` returns as soon as a trapped signal arrives, so the trap runs at once.

    </details>

4. What makes a script idempotent, and why does it matter more on a customer's machine than on yours?

    <details><summary>Answer</summary>

    Running it again gives the same end state, with no errors and no duplicates: `mkdir -p`, check before acting, skip work that's already done. On a customer's machine you often can't watch it run; if it fails halfway, their engineer should be able to just run it again.

    </details>

5. Review of B6: why does `grep -E '\d+'` find nothing on a Linux server when it worked on your Mac, and what do you write instead?

    <details><summary>Answer</summary>

    `\d` is Perl syntax, not POSIX. macOS's `grep -E` accepts it as an extra; GNU `grep -E` doesn't treat it as a digit. Write `grep -E '[0-9]+'`.

    </details>

## Sources

- [GNU Bash manual: The Set Builtin](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html) and [Signals](https://www.gnu.org/software/bash/manual/html_node/Signals.html)
- [BashFAQ 105: why doesn't set -e do what I expected?](https://mywiki.wooledge.org/BashFAQ/105)
- [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)
- [POSIX: rename](https://pubs.opengroup.org/onlinepubs/9799919799/functions/rename.html)
- [ShellCheck wiki](https://www.shellcheck.net/wiki/)

Next: [B8. Processes, parallel jobs and portability](b8-processes-portability.md)
