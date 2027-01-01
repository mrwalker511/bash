# Bash: from your first command to production scripts

A hands-on training in Bash for engineers who work on machines they didn't set up: a customer's servers, their containers, their CI runners. Nine modules take you from your first command to shell scripts you'd trust in a customer's production environment. Each module has a lesson with worked examples, commands to try, an exercise with automated tests, and five self-check questions. The last module is a capstone you keep: a tested, linted preflight check for customer machines, in a repo of your own.

**Prefer to stay in the terminal, or learning on a phone?** `./learn.sh` has the whole course in a menu, with quizzes and saved progress. On Android, [install it in Termux](#android-install-it-in-termux).

There are no time limits. A module a week is a good pace, and the order of the modules matters more than the calendar.

## Why Bash, and how much

On a machine you didn't set up, the shell is the one tool that's already there. You use it to look around, read logs, move data files, and glue steps together; every `make` target, every CI step and every `RUN` line in a Dockerfile is shell.

This training also teaches where Bash stops. Google's shell style guide says shell "should only be used for small utilities or simple wrapper scripts" and "if performance matters, use something other than shell" ([Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)). So the aim is small, safe, tested scripts, and the judgment to switch to Python when a script outgrows that. Module B8 covers when.

## Start here

**On a computer,** do the three steps below. **On an Android phone,** use these instead.

### Android: install it in Termux

[Termux](https://termux.dev/) is an app that gives your phone a real terminal. Get it [from F-Droid](https://f-droid.org/packages/com.termux/), open it, and run these one line at a time. If you're asked a question, press Enter.

```bash
pkg update
pkg upgrade
pkg install git jq shellcheck
mkdir -p ~/projects && cd ~/projects
git clone https://github.com/mrwalker511/bash.git && cd bash
./learn.sh check
./learn.sh
```

**Done when:** `check` ends with "Ready", and the last command shows a menu of nine modules. Type `1` to begin.

To open it again later, run `~/projects/bash/learn.sh`. [The Termux guide](docs/termux.md) covers using the menu, getting updates, what's different on a phone, and adding your own AI model.

### Mac, Linux or Windows

- [ ] **1. Install the tools** (short)  
  You need Git, Bash 5 or newer, [ShellCheck](https://www.shellcheck.net/) (a linter that catches most shell bugs before you run them) and [jq](https://jqlang.org/) (for JSON). Docker is needed only for one step of the capstone.

  - **Mac:** `brew install git bash shellcheck jq`, then open a new terminal. macOS keeps Bash 3.2 at `/bin/bash`, the last version released under the GPL v2 license, while newer versions use GPL v3 ([Julio Merino, 2019](https://jmmv.dev/2019/11/macos-bash-baggage.html)). Since macOS Catalina your interactive shell is zsh ([Apple: change the default shell](https://support.apple.com/guide/terminal/trml113/mac)). To follow the lessons, type `bash` in the terminal first; [B1](lessons/b1-terminal-files-help.md#the-terminal-and-the-shell) says why. The scripts here start with `#!/usr/bin/env bash`, which runs the first `bash` on your `PATH`, and Homebrew's goes first.
  - **Linux:** your distribution's Bash is almost certainly 5 already (Ubuntu 24.04 ships 5.2). On Debian or Ubuntu: `sudo apt-get install git shellcheck jq`.
  - **Windows:** use WSL with Ubuntu, then follow the Linux line.

  **Done when:** this prints Bash 5 or newer, a ShellCheck version and a jq version:

  ```bash
  bash --version | head -n 1 && shellcheck --version | sed -n 2p && jq --version
  ```

- [ ] **2. Get this repo and check it runs** (short)

  ```bash
  mkdir -p ~/projects && cd ~/projects
  git clone https://github.com/mrwalker511/bash.git && cd bash
  ./run-tests.sh --solutions | tail -n 1
  ```

  **Done when:** it prints `90 passed, 0 failed`. That's the reference answers passing their tests; your own answers start from stubs that fail until you write them.

- [ ] **3. Open [B1](lessons/b1-terminal-files-help.md) and start,** or run `./learn.sh` to do it all in the terminal.

## The nine modules

| Module | You'll learn | Exercise (tests) |
|---|---|---|
| [B1. The terminal, files and help](lessons/b1-terminal-files-help.md) | Paths, moving around, looking at files, finding things, reading help | `01_explore` (7) |
| [B2. Pipes, redirection and the text tools](lessons/b2-pipes-redirection.md) | Standard input, output and error, `>`, `\|`, and `grep`, `cut`, `sort`, `uniq`, `head`, `wc` | `02_triage` (5) |
| [B3. Variables, quoting and expansion](lessons/b3-variables-quoting.md) | Why unquoted variables break, `"$@"`, `${var%.*}` and friends, `printf` | `03_names` (12) |
| [B4. Tests, branches, loops and exit status](lessons/b4-tests-loops-exit-status.md) | Exit status as the contract with CI, `if`, `[[ ]]`, `case`, `while read`, arithmetic | `04_gate` (12) |
| [B5. Functions, arguments and scripts others can use](lessons/b5-functions-arguments.md) | Script layout, functions and `local`, arrays, `getopts`, help text, standard error | `05_envcheck` (9) |
| [B6. Data on the command line: grep, sed, awk and jq](lessons/b6-data-tools.md) | Regular expressions, `sed`, `awk` on CSV, `jq` on JSON lines, locale traps | `06_report` (10) |
| [B7. Production scripts: fail safely, clean up, retry](lessons/b7-production-scripts.md) | Strict mode and its limits, `trap`, temporary files, atomic writes, retries, idempotence, ShellCheck | `07_fetch` (14) |
| [B8. Processes, parallel jobs and portability](lessons/b8-processes-portability.md) | Background jobs, `wait`, signals, `xargs -P`, Linux versus macOS, when to switch to Python | `08_batch` (7) |
| [B9. Capstone: a preflight check for customer environments](lessons/b9-capstone-preflight.md) | Putting it together: a tested, linted script in a repo of your own, checked in CI | `09_preflight` (14) |

**Already know some Bash?** Start each module with its self-check and its exercise. If you get 5 of 5 and the tests pass without help, skip the lesson and move on. Answering before you read is [retrieval practice](docs/how-this-training-teaches.md#1-retrieval-practice-answer-before-you-look), so the attempt isn't wasted even when you get something wrong.

## How each module works

Every module page has the same parts, in the same order:

1. **Lesson:** short sections, each with a worked example you can paste into a terminal. Type them, don't just read them.
2. **Try it:** a few small tasks to do in a terminal before the exercise, answers folded away.
3. **Exercise:** a script to write in [`exercises/`](exercises/). Each one starts as a stub with the requirements in its header comment, and its tests fail until your script is right. Run one exercise's tests with `./run-tests.sh 04_gate`. When they pass, open its `solution.sh` and write down one difference from yours.
4. **Self-check:** five questions, answers folded away. From B2 on, the last question reviews an earlier module, which is [spaced review](docs/how-this-training-teaches.md#2-spaced-review).
5. **Sources:** where the facts on the page come from.

The pattern follows the research on what helps people learn: [worked examples, then a problem of your own](docs/how-this-training-teaches.md#3-worked-examples-then-a-problem-of-your-own), [tests that say exactly what's wrong](docs/how-this-training-teaches.md#5-practice-with-fast-specific-feedback), and self-checks that ask [why, not just what](docs/how-this-training-teaches.md#4-deep-explanatory-questions). [How this training teaches](docs/how-this-training-teaches.md) gives the sources.

## Linux and macOS

Customer machines are mostly Linux; your laptop may be a Mac. Where a command behaves differently, the lesson has a **Linux and macOS** note. The exercises use only what works on both, and CI runs the tests on both, along with [`test/claims.sh`](test/claims.sh), which tries the lessons' own statements on each system. The short list of differences that bite most often is in [B8](lessons/b8-processes-portability.md#linux-and-macos-the-differences-that-bite).

## What's in this repo

| Path | What it is |
|---|---|
| [`lessons/`](lessons/) | The nine module pages |
| [`exercises/`](exercises/) | One folder per module: a stub with the requirements in its header (`<name>.sh`), the tests (`test.sh`), sometimes sample data, and a reference answer (`solution.sh`) |
| [`bin/fetch.sh`](bin/fetch.sh) | Download a file safely: retries with backoff, an atomic write, an optional SHA-256 check, cleanup on any exit. The reference answer to exercise 07 |
| [`bin/preflight.sh`](bin/preflight.sh) | Check a customer's machine before an install: tools and versions, settings (never printed), disk, writable folders, endpoints. The reference answer to exercise 09 |
| [`templates/script.sh`](templates/script.sh) | The starting point for a production script: strict mode, logging, `-h`, `-n` dry run, cleanup trap, `main "$@"` |
| [`learn.sh`](learn.sh) | The course as a terminal app: `./learn.sh` for the menu, `./learn.sh -h` for the commands |
| [`run-tests.sh`](run-tests.sh) | Runs the tests: `./run-tests.sh [--solutions] [exercise...] [-k word]` |
| [`test/lib.sh`](test/lib.sh) | The test helpers: `run`, which captures stdout, stderr and the exit status, and a few `assert_` functions |
| [`test/claims.sh`](test/claims.sh) | Runs what the lessons say: one check per factual claim, on Linux and macOS |
| [`test/check-docs.sh`](test/check-docs.sh) | Checks the lessons' links, test counts and code examples |
| [`test/check-taught.sh`](test/check-taught.sh) | Checks that each exercise's answer uses only what the lessons have shown by then |
| [`docs/`](docs/) | [The Termux guide](docs/termux.md), [how this training teaches](docs/how-this-training-teaches.md) and a [glossary](docs/glossary.md) |

```bash
./run-tests.sh 01_explore       # your answer to exercise 01
./run-tests.sh 04_gate -k usage # only the tests whose names contain "usage"
./run-tests.sh --solutions      # every reference answer
make check                      # what CI runs on Linux: everything below
make lint                       #   ShellCheck on every script
make exercises                  #   every reference answer
make template                   #   the production template
make claims                     #   the lessons' facts about Bash and the tools, tried for real
make docs                       #   links, headings, test counts and the syntax of every example
make taught                     #   nothing in a reference answer comes before its lesson
make app                        #   the terminal version, learn.sh
```

### How the tests work

A test file defines functions named `test_...`. The runner runs each one in its own subshell, in a fresh temporary folder, with `TARGET` set to your script (or to `solution.sh` with `--solutions`). A test calls `run "$TARGET" args...`, then checks `$out`, `$err` and `$status` with the helpers in `test/lib.sh`. Tests for retries and parallel jobs put fake commands first on `PATH`, which is how you test a script's logic without a network or a real slow job. Read a test file when its failure message isn't enough: the tests are part of the spec.

### Versions

- **Bash 5 or newer.** The runner stops with a message on older versions.
- **Linux, macOS and Android (Termux).** Everything uses only what works with both the GNU and the BSD versions of the standard tools, and CI runs the tests on all three.
- **ShellCheck.** Every script passes ShellCheck 0.9 (Ubuntu 24.04's package), 0.11 and 0.12.

### If something fails

- **`run-tests.sh` says it needs Bash 5:** on a Mac, run `brew install bash`, open a new terminal, and check that `bash --version` says 5 or newer. If it still says 3.2, Homebrew's folder isn't first on your `PATH`: follow the lines `brew` printed when it was installed.
- **Every test fails before you've started:** that's expected. Each stub prints "not written yet" until you write the script; `./run-tests.sh --solutions` shows that the tests themselves pass.
- **GitHub's checks never start on your fork:** an account's billing or spending limit can block GitHub Actions. Run `make check` by hand instead.

## Main references

You don't need to read these front to back. Each module links the sections it uses.

- [The GNU Bash manual](https://www.gnu.org/software/bash/manual/bash.html), the authority on what Bash does.
- [BashGuide](https://mywiki.wooledge.org/BashGuide), [BashFAQ](https://mywiki.wooledge.org/BashFAQ) and [BashPitfalls](https://mywiki.wooledge.org/BashPitfalls), a community wiki that's the standard place to check Bash advice.
- [ShellCheck's wiki](https://www.shellcheck.net/wiki/): every warning has a page that explains it.
- [The POSIX shell and utilities standard](https://pubs.opengroup.org/onlinepubs/9799919799/), for what's portable across systems.
- [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html), one team's rules for shell in production.
- [The jq manual](https://jqlang.org/manual/).

## License

- **Code:** [MIT](LICENSE). That's every script, test and build file, and the code examples in the lessons. Use them at work, change them, and keep the copyright notice.
- **Lessons and docs:** [CC BY 4.0](LICENSE-docs.txt) ([summary](https://creativecommons.org/licenses/by/4.0/)). That's the text of this README, `lessons/` and `docs/`. Share and adapt it, including commercially, as long as you give credit, link to the license and say what you changed.

Short quotations from other sources belong to their authors.
