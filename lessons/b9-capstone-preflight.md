# B9. Capstone: a preflight check for customer environments

*[Home](../README.md) · Module 9 of 9 · Previous: [B8](b8-processes-portability.md)*

**Goal:** a preflight script in a repo of your own that checks a customer's machine before you install anything: the tools and versions you need, the settings (without printing secrets), disk space, folders you can write to, and the endpoints you're allowed to reach. It has tests, passes ShellCheck, runs in CI, and you've run it in a clean container the way it would meet a customer's server. It uses every earlier module.

## Why a preflight

The slowest part of an install at a customer is finding out, one failure at a time, what their machine doesn't have: Docker is a version too old, the API key isn't set, the data disk is full, the firewall blocks the endpoint. A preflight finds all of it in one run, before anything changes, and gives their engineer a list to fix. Security teams at hospitals and banks often allow outbound traffic only to approved endpoints, and many have been burned by a password stored in a script. A preflight that proves the approved endpoints answer, and checks that secrets exist without ever printing them, is exactly the kind of thing that earns a security team's trust.

It's also a good fit for Bash, even at around 200 lines, past the 100-line point where Google's guide says to switch languages (B8): it runs before anything else is installed, so it can't count on Python being there.

### Before you start the exercise

Most of the preflight is things you've already written. These pieces are new:

**Splitting a line into an array.** `read -r -a` puts each word of a line into an array, so you can count the words before you trust them:

```bash
line="disk /data 2048   # room for the image"
line="${line%%#*}"                    # remove a comment: from the first # to the end
read -r -a words <<< "$line"
echo "${#words[@]}"                   # 3: disk, /data and 2048
echo "${words[0]}"                    # disk
```

A `case` can check the kind and the number of words together: `case "${words[0]}:${#words[@]}" in disk:3) ... ;;`. Skip the line when there are no words, before you look at `words[0]`.

**Splitting on something other than spaces.** Set `IFS` just for that one `read`:

```bash
IFS=- read -r -a date_parts <<< "2026-12-14"
echo "${date_parts[0]}"               # 2026
```

**Comparing part by part.** To tell whether 2.10 is at least 2.9, split both on dots and compare the first parts, then the second, and so on. The first difference decides. When one version has fewer parts, `${a[i]:-0}` gives 0 for a part that isn't there. Put `10#` before each part, in case of a leading zero. If no part differs, the versions are equal, which counts as "at least".

**Reading a version out of a sentence.** Tools print theirs in different ways, so look for the first number with dots in it:

```bash
git --version | head -n 1 | grep -Eo '[0-9]+(\.[0-9]+)+' | head -n 1
```

`grep` fails when it finds nothing, and with `set -e` that would stop your script, so add `|| true` inside the `$( )` that captures it.

**Free disk space.** `df -Pk PATH` prints a heading, then one line whose fourth field is the free space in kilobytes:

```bash
df -Pk . | awk 'NR == 2 { print $4 }'
```

**Does an address answer?** Any HTTP status means yes, even 404. `-w '%{http_code}'` from B7 prints `000` when nothing answered:

```bash
curl -s -o /dev/null -w '%{http_code}' --max-time 5 https://example.com || true
```

**The order of work:** read the whole file into an array of good lines, stopping with status 2 at the first bad one. Only then loop over the array and run the checks. Keep three counters for the summary.

<details><summary>Stuck? Hints</summary>

- **Start small:** read the file, and handle only `env` checks and the summary line. `./run-tests.sh 09_preflight -k env` runs just that test. Then add one kind of check at a time.
- **One function for every result:** `report PASS "tool git"` prints the line and adds 1 to the right counter. That's also the one place to handle `-q`.
- **`env`:** you wrote this in exercise 05, including the pattern for a valid name.
- **Bad lines:** besides the number of words, check that a version matches `^[0-9]+(\.[0-9]+)*$` and that MIN_MB is digits.
- **Megabytes:** `df` gives kilobytes, so compare with `min_mb * 1024`.
- **A missing tool is a FAIL,** a version you can't read is a WARN, and so is a `url` check without `curl`.

</details>

## Steps

Do them in order. Tick a box when its **Done when** line is true.

- [ ] **1. Write the preflight from its tests** (long)  
  Open [`exercises/09_preflight/preflight.sh`](../exercises/09_preflight/preflight.sh). Its header is the spec: five kinds of check read from a file, one result line each, a summary, and exit statuses 0, 1 and 2. Start from the [production template](../templates/script.sh), and reuse your own code: the variable-name check and indirect expansion from 05, the careful line reading from 04.

  ```bash
  cd ~/projects/bash
  ./run-tests.sh 09_preflight
  shellcheck exercises/09_preflight/preflight.sh
  ```

  **Done when:** `14 passed, 0 failed`, and ShellCheck prints nothing.

- [ ] **2. Compare with the reference version** (short)  
  Read [`bin/preflight.sh`](../bin/preflight.sh). Look in particular at `version_ge`, which compares versions part by part so that 2.10 beats 2.9, and at how `main` reads and checks the whole file before running any check.  
  **Done when:** your notes have one thing the reference does better and one thing yours does better.

- [ ] **3. Give it a repo of its own, with a checks file** (medium)  
  Make a repo for the scripts you'll carry from customer to customer, and put your preflight and your `fetch.sh` from B7 in it:

  ```bash
  mkdir -p ~/projects/ops-scripts/scripts ~/projects/ops-scripts/tests && cd ~/projects/ops-scripts && git init -b main
  cp ~/projects/bash/exercises/09_preflight/preflight.sh scripts/preflight.sh
  cp ~/projects/bash/exercises/07_fetch/fetch.sh scripts/fetch.sh
  chmod +x scripts/*.sh
  ```

  Then write the checks for something you really deploy, such as a service that runs in Docker and calls an API:

  ```text
  # preflight.checks: what the deploy needs
  tool docker 24.0
  tool git 2.30
  env API_KEY                  # checked, never printed
  disk . 2048                  # the image and data need about 2 GB
  writable .
  url https://api.example.com  # the one endpoint the service calls
  ```

  Save that as `preflight.checks`, change the lines to match what your deploy really needs, and run `scripts/preflight.sh preflight.checks`.  
  **Done when:** it passes on your machine, and making it fail on purpose (unset the key, or ask for `tool docker 99`) gives exit status 1 and a clear FAIL line.

- [ ] **4. Give it tests of its own** (medium)  
  Use the same tiny harness as this training. Copy the helpers, then add a runner and a first test file:

  ```bash
  cp ~/projects/bash/test/lib.sh tests/lib.sh
  ```

  `tests/run.sh`, which runs every `test_` function in `tests/test_*.sh`:

  ```bash
  #!/usr/bin/env bash
  # shellcheck source-path=SCRIPTDIR
  # tests/run.sh: runs every test_ function in tests/test_*.sh, each in its own subshell
  # and its own empty folder. Exit status 0 if all pass, 1 if any fail.
  set -uo pipefail

  here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  export TARGET="$here/../scripts/preflight.sh"
  passed=0
  failed=0

  for file in "$here"/test_*.sh; do
    mapfile -t tests < <(bash -c 'source "$1"; declare -F' _ "$file" | awk '$3 ~ /^test_/ { print $3 }')
    for t in "${tests[@]}"; do
      tmp="$(mktemp -d)"
      if (
        export TMP="$tmp"
        # shellcheck source=lib.sh
        source "$here/lib.sh"
        # shellcheck disable=SC1090
        source "$file"
        cd "$tmp" && "$t"
      ); then
        echo "ok    $t"
        passed=$((passed + 1))
      else
        echo "FAIL  $t"
        failed=$((failed + 1))
      fi
      rm -rf "$tmp"
    done
  done

  echo "$passed passed, $failed failed"
  ((failed == 0))
  ```

  `tests/test_preflight.sh`, three tests to start from:

  ```bash
  # shellcheck shell=bash
  # shellcheck disable=SC2154 # run() in lib.sh sets out, err and status
  # Tests for scripts/preflight.sh.

  checks() { printf '%s\n' "$@" >checks.txt; }

  test_set_variable_passes_and_is_not_printed() {
    export PREFLIGHT_TEST_KEY="sk-must-not-appear"
    checks "env PREFLIGHT_TEST_KEY"
    run "$TARGET" checks.txt
    assert_status 0
    assert_not_contains "$out$err" "sk-must-not-appear"
  }

  test_missing_variable_fails() {
    unset PREFLIGHT_TEST_MISSING
    checks "env PREFLIGHT_TEST_MISSING"
    run "$TARGET" checks.txt
    assert_status 1
    assert_contains "$out" "FAIL "
  }

  test_unknown_check_is_a_usage_error() {
    checks "service nginx"
    run "$TARGET" checks.txt
    assert_status 2
    assert_contains "$err" "line 1"
  }
  ```

  Run them with `chmod +x tests/run.sh && tests/run.sh`. Then add at least two tests of your own, such as a fake `docker` on `PATH` that prints an old version; the exercise's [tests](../exercises/09_preflight/test.sh) show how.  
  **Done when:** `tests/run.sh` prints at least `5 passed, 0 failed`.

- [ ] **5. Lint and test in CI** (short)  
  Add `.github/workflows/check.yml`:

  ```yaml
  name: check
  on:
    push:
      branches: [main]
    pull_request:
  permissions:
    contents: read
  jobs:
    check:
      runs-on: ubuntu-latest
      steps:
        - uses: actions/checkout@v5
        - run: sudo apt-get update && sudo apt-get install -y shellcheck
        - run: shellcheck -x scripts/*.sh tests/*.sh
        - run: tests/run.sh
  ```

  Push the repo to GitHub.  
  **Done when:** `shellcheck -x scripts/*.sh tests/*.sh` and `tests/run.sh` pass locally, and the check is green on GitHub. If GitHub's checks don't start on your account (a billing or spending limit can block them), run both by hand before every merge.

- [ ] **6. Run it on a machine that isn't yours** (medium)  
  A fresh container is the closest thing to a customer's bare server:

  ```bash
  cd ~/projects/ops-scripts
  docker run --rm -v "$PWD":/kit -w /kit ubuntu:24.04 bash scripts/preflight.sh preflight.checks
  docker run --rm -v "$PWD":/kit -w /kit alpine sh scripts/preflight.sh preflight.checks
  ```

  The Ubuntu image has Bash but not Docker, git or curl, so expect several FAIL lines, a WARN for the url check, and exit status 1. That's the preflight doing its job. The Alpine image has no Bash at all (B8), and its BusyBox `sh` lacks features the script uses, such as arrays and `<<<`, so the second command stops with a syntax error.  
  **Done when:** you've read every line of the Ubuntu output and it tells a customer's engineer exactly what to install, and you've written in the repo's README what the Alpine result means and what to do about it (install Bash first, or document that the script needs it).

- [ ] **7. Write the README** (short)  
  In the repo's README: what the preflight checks, how to run it, what each exit status means, that it never prints a secret's value, and how to add a check.  
  **Done when:** a teammate could run it from the README alone.

### Practice with a customer

- [ ] **8. Send the preflight to a security team** (short)  
  Picture a hospital's director of information security who allows outbound traffic only to approved endpoints, requires single sign-on and managed identities, and had a vendor's bot fail an audit because of a password stored in a script. Write her a short note: what the script checks before your pilot install, that it changes nothing and prints no secret values, which endpoints it contacts, and that her team can read it first. Attach your `preflight.checks`. Then role-play her reply with Claude, with a prompt like this:

  ```text
  You are the director of information security at a mid-sized hospital. You're careful, short on
  time, and you've been burned by a vendor script that stored a password. Outbound traffic is allowed
  only to approved endpoints. I'm an engineer from a vendor about to run a pilot. Read my note and the
  attached checks file, then reply the way you really would: ask the questions you'd need answered
  before letting the script run on your servers. Stay in character until I say "end role-play".
  ```

  **Done when:** your note, her questions and your answers are in your notes.

## Self-check

1. Why does the preflight read and validate the whole checks file before running any check?

    <details><summary>Answer</summary>

    So a typo in line 9 fails fast with a clear usage error (exit 2) and a line number, instead of printing eight results and then stopping. It also keeps "your checks file is wrong" separate from "the machine isn't ready", which are different exit statuses for different people to fix.

    </details>

2. `tool git 2.9` fails on a machine with git 2.43 in one teammate's version of the script. What's the likely bug?

    <details><summary>Answer</summary>

    The versions are compared as strings, or as decimals, instead of part by part as whole numbers. As strings, "2.43" sorts before "2.9". Split on dots and compare each part numerically, treating a missing part as 0.

    </details>

3. Why is "can't read a version" a WARN and not a FAIL?

    <details><summary>Answer</summary>

    The tool is installed; only the script's parsing failed, perhaps because the tool prints its version differently. Failing would block a customer over the script's own limitation. A warning tells a human to look, without stopping the install.

    </details>

4. The preflight is about 200 lines of Bash, and Google's guide says to rewrite at 100. Defend or reject keeping it in Bash.

    <details><summary>Answer</summary>

    Defend: it must run on a bare machine before anything is installed, possibly before Python is there, and it mostly calls other tools, which is what the guide says shell is for. Its logic is a flat list of independent checks, with tests. Reject if it starts transforming data, calling APIs with real payloads or needing more structure; then the install should start with Python and run the checks there.

    </details>

5. Review of B7 and B8: the preflight's url check runs `curl` with `--max-time 5`. What goes wrong without it, and why not use `timeout 5 curl` instead?

    <details><summary>Answer</summary>

    A firewall that silently drops packets can leave `curl` waiting for minutes, so the preflight hangs instead of reporting a failure. `timeout` is GNU coreutils and isn't on macOS by default; `curl`'s own `--max-time` works everywhere `curl` does.

    </details>

## After the training

- Redo any exercise from scratch a few weeks later, without looking at your first answer. The gap is what makes it stick ([spaced review](../docs/how-this-training-teaches.md#2-spaced-review)).
- Read [BashPitfalls](https://mywiki.wooledge.org/BashPitfalls) top to bottom once; you'll recognize most of them now.
- Use the [template](../templates/script.sh) for every new script, and run ShellCheck on every script you touch at a customer.

## Sources

- [Google Shell Style Guide: when to use shell](https://google.github.io/styleguide/shellguide.html)
- [ShellCheck](https://www.shellcheck.net/)
