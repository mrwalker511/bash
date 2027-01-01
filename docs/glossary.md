# Glossary

*[Home](../README.md) · [How this training teaches](how-this-training-teaches.md)*

The terms this training uses, in plain words, with the module that teaches each one.

| Term | Meaning | Taught in |
|---|---|---|
| **Atomic write** | Writing a file under a temporary name in the same folder, then renaming it into place, so readers see the old version or the new one, never half of one. | [B7](../lessons/b7-production-scripts.md) |
| **Builtin** | A command that's part of the shell itself, like `cd` or `read`, not a program on disk. `help NAME` documents it in Bash. | [B1](../lessons/b1-terminal-files-help.md) |
| **Exit status** | The number from 0 to 255 a command ends with: 0 means success, anything else failure. It's how CI, `make` and `&&` decide whether a step worked. | [B4](../lessons/b4-tests-loops-exit-status.md) |
| **Here document** | Lines of text given to a command as its input, written inline between `<<'EOF'` and `EOF`. | [B5](../lessons/b5-functions-arguments.md) |
| **Idempotent** | Safe to run twice: running it again gives the same end state, with no errors or duplicates. | [B7](../lessons/b7-production-scripts.md) |
| **Parameter expansion** | Bash's `${...}` forms that change a variable's value as it's used, such as `${file%.*}` to drop an extension or `${name:-default}` for a default. | [B3](../lessons/b3-variables-quoting.md) |
| **Pipeline** | Commands joined with `\|`, each one's output feeding the next one's input. Its exit status is the last command's, unless `pipefail` is set. | [B2](../lessons/b2-pipes-redirection.md) |
| **POSIX** | The standard that defines a portable shell (`sh`) and its utilities. Bash, zsh, dash and BusyBox all follow it, with extras of their own. | [B8](../lessons/b8-processes-portability.md) |
| **Regular expression** | A pattern for text, used by `grep`, `sed` and `awk`. Use the POSIX extended kind (`grep -E`) so patterns work on Linux and macOS alike. | [B6](../lessons/b6-data-tools.md) |
| **Shebang** | The first line of a script, like `#!/usr/bin/env bash`, which says which program runs it. | [B3](../lessons/b3-variables-quoting.md) |
| **ShellCheck** | A linter for shell scripts that finds bugs such as unquoted variables before you run them. Each warning has a code and a wiki page. | [B7](../lessons/b7-production-scripts.md) |
| **Signal** | A message the system sends a process, such as TERM (please stop) or INT (Ctrl-C). A script can catch most signals with `trap`; KILL can't be caught. | [B8](../lessons/b8-processes-portability.md) |
| **Standard streams** | Every program's three open channels: standard input (0), standard output (1) for results, and standard error (2) for errors and progress. | [B2](../lessons/b2-pipes-redirection.md) |
| **Strict mode** | `set -euo pipefail` at the top of a script: stop on a failed command, treat unset variables as errors, and fail a pipeline if any part fails. Useful, with exceptions to know. | [B7](../lessons/b7-production-scripts.md) |
| **Subshell** | A copy of the shell that runs `( ... )`, `$( ... )` or a part of a pipeline. Variables it changes don't come back to the parent. | [B8](../lessons/b8-processes-portability.md) |
| **Trap** | A Bash command, `trap`, that runs code when the script exits or gets a signal, used to clean up temporary files. | [B7](../lessons/b7-production-scripts.md) |
| **Word splitting** | What Bash does to an unquoted `$variable`: splits its value into separate words on spaces, then expands wildcards. Double quotes turn it off. | [B3](../lessons/b3-variables-quoting.md) |
