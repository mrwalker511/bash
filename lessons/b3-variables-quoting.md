# B3. Variables, quoting and expansion

*[Home](../README.md) · Module 3 of 9 · Previous: [B2](b2-pipes-redirection.md) · Next: [B4. Tests, branches, loops and exit status](b4-tests-loops-exit-status.md)*

*On a Mac, type `bash` first: zsh doesn't split unquoted variables, so this module's examples behave differently there ([B1](b1-terminal-files-help.md#the-terminal-and-the-shell)).*

**Goal:** write your first scripts, store values in variables, and quote them so that a space, a star or a leading dash in a file name can't break anything. Most shell bugs in the wild are quoting bugs, so this module is the one that pays back most.

## Lesson

### Your first script

A script is a text file of commands. Save this as `hello.sh`:

```bash
#!/usr/bin/env bash
# Greets whoever is named in the first argument.
name="$1"
echo "Hello, $name. You're in $PWD."
```

Then make it executable and run it:

```bash
chmod +x hello.sh
./hello.sh Dana
```

The first line, the **shebang**, says which program runs the file. `#!/usr/bin/env bash` runs the first `bash` on your `PATH`, which is how a Mac with Homebrew's Bash 5 runs scripts in Bash 5 rather than the old `/bin/bash`. The `./` is needed because the current folder isn't on your `PATH`, for safety.

### Variables

```bash
customer="Kestrel Valley Health"   # no spaces around =
echo "$customer"
echo "${customer}_notes"           # braces mark where the name ends
count=$((3 + 4))                   # arithmetic expansion: whole numbers only
today="$(date +%Y-%m-%d)"          # command substitution: a command's output, minus trailing newlines
```

`name = value` with spaces is a different thing entirely: it runs a command called `name` with the arguments `=` and `value`.

A shell variable exists only in the current shell. `export` makes it an **environment variable**, which programs you start can see. To set one for a single command only, put it in front:

```bash
export LOG_LEVEL=info              # every program started from this shell sees it
LOG_LEVEL=debug make check         # only this one run of make sees debug
```

Inside a script, `$1`, `$2` and so on are the arguments, `$#` is how many there are, and `$0` is the script's own name.

### Quoting: the rule that prevents most bugs

When Bash expands an unquoted `$variable`, it does two more things to the result: it splits it into words on spaces, tabs and newlines (**word splitting**), and it expands any wildcards in those words (**globbing**). Quoting turns both off.

```bash
file="Q4 review.md"
rm $file          # runs: rm Q4 review.md  -> tries to delete "Q4" and "review.md"
rm "$file"        # runs: rm "Q4 review.md" -> deletes the one file you meant
```

The second kind of damage is quieter:

```bash
pattern="*"
echo $pattern     # prints every file name in the folder
echo "$pattern"   # prints *
```

**The rule: put double quotes around every expansion, `"$var"`, `"$(cmd)"`, `"$@"`, unless you can say why not.** Google's guide says to "always quote strings containing variables, command substitutions, spaces or shell meta characters" ([Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)), and the first entry in [BashPitfalls](https://mywiki.wooledge.org/BashPitfalls) is a loop broken by exactly this (self-check question 1 below is that loop). ShellCheck (B7) flags every one it finds.

The kinds of quotes:

| Written | What happens inside | Use it for |
|---|---|---|
| `'single'` | Nothing: every character is literal | Patterns and text with `$` or `\` in them: `grep '$HOME'`, `awk '{print $1}'` |
| `"double"` | `$var`, `$(cmd)` and `$((math))` expand, and `\` still escapes `$`, `"`, `\` and the backtick; no splitting, no globbing | Almost every expansion |
| `$'dollar'` | `\n` is a newline, `\t` a tab, `\r` a carriage return; nothing else expands | Special characters: `$'\r'` |
| no quotes | Splitting and globbing on the expanded result | Wildcards you want expanded (`*.log`), and almost nothing else |

### All the arguments: `"$@"`

`"$@"` expands to every argument, each as its own word, exactly as given. It's the right way to pass arguments on:

```bash
#!/usr/bin/env bash
# wrapper.sh: log, then run the real tool with the same arguments
echo "running report with $# arguments" >&2
exec ./report.sh "$@"
```

`$@` or `$*` without quotes re-split everything, so an argument like `"St. Mary's"` turns into two. `"$*"` joins all the arguments into one string. You almost always want `"$@"`; Google's guide says to "use `"$@"` unless you have a specific reason to use `$*`".

### Parameter expansion

Bash can change a variable's value as it expands it, with no extra programs:

| Written | Gives | Example, with `p=reports/2026/denials.tar.gz` |
|---|---|---|
| `${p##*/}` | Remove the longest match of `*/` from the front | `denials.tar.gz` |
| `${p%/*}` | Remove the shortest match of `/*` from the end | `reports/2026` |
| `${p%.*}` | Remove the shortest `.*` from the end | `reports/2026/denials.tar` |
| `${p%%.*}` | Remove the longest `.*` from the end | `reports/2026/denials` |
| `${p##*.}` | Remove the longest `*.` from the front | `gz` |
| `${p/2026/2027}` | Replace the first match | `reports/2027/denials.tar.gz` |
| `${p//\//_}` | Replace every match (here, every `/`) | `reports_2026_denials.tar.gz` |
| `${#p}` | The length | `27` |
| `${p:0:7}` | A substring: from offset 0, 7 characters | `reports` |
| `${p:8}` | A substring: from offset 8 to the end | `2026/denials.tar.gz` |
| `${name:-guest}` | The value, or `guest` if unset or empty | |
| `${name:?is required}` | The value, or stop the script with that message | |
| `${name,,}` and `${name^^}` | Lowercase and uppercase (Bash 4+) | |
| `${!name}` | Indirect: the value of the variable whose name is in `$name` | |
| `${!name:-guest}` | The same, or `guest` if that variable is unset or empty | |

A memory aid: `#` is on the left of `$` on a US keyboard and trims from the left; `%` is on the right and trims from the right. Doubling (`##`, `%%`) makes the match as long as possible.

### `printf`, not `echo`, for data

`echo` is fine for fixed messages. For data, use `printf`:

```bash
arg="-n"
echo "$arg"              # prints nothing in Bash: echo took -n as its option
printf '%s\n' "$arg"     # prints -n
printf '%s\n' "$@"       # each argument on its own line
printf '%-8s %5d\n' "claims" 42   # formatted columns: left-aligned 8 wide, right-aligned 5 wide
```

POSIX itself advises `printf` over `echo` because `echo`'s handling of options and backslashes varies between systems ([POSIX: echo](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/echo.html), application usage).

### Worked example: a folder name from a customer's name

Say you have a script that sets up a folder for each customer engagement, and you want it to derive the folder's name from the customer's name, so "St. Mary's (North)" becomes `st-mary-s-north`. Step by step, checking each result:

```bash
name="St. Mary's (North)"
lower="${name,,}"                                                 # st. mary's (north)
dashed="$(printf '%s' "$lower" | LC_ALL=C tr -cs 'a-z0-9' '-')"   # st-mary-s-north-
slug="${dashed%-}"                                                # st-mary-s-north
slug="${slug#-}"                                                  # in case the name started with punctuation
printf '%s\n' "$slug"
```

`tr -cs 'a-z0-9' '-'` means: take the complement (`-c`) of letters and digits, turn each of those characters into `-`, and squeeze (`-s`) runs of them into one. `LC_ALL=C` makes `a-z` mean exactly the 26 plain letters, whatever the machine's locale. The trailing `-` came from the closing parenthesis; `${dashed%-}` trims it. Every expansion is quoted, so the spaces never split the name and no character in it is taken as a wildcard.

**Linux and macOS:** `${name,,}` and `${name^^}` need Bash 4 or newer. macOS's `/bin/bash` 3.2 stops with "bad substitution", which is one reason this training needs Bash 5 and starts scripts with `#!/usr/bin/env bash`.

### Before you start the exercise

The exercise is four functions, as in [B1](b1-terminal-files-help.md#before-you-start-the-exercise): `$1` and `$2` are the values after the function's name. You also need a first taste of `if`, which [B4](b4-tests-loops-exit-status.md) covers fully.

**Choosing with `if`.** `[[ ... ]]` asks a question about text. The spaces inside the brackets are required:

```bash
kind_of_path() {
  local file="$1"                 # local: this variable exists only inside the function
  if [[ "$file" == /* ]]; then    # does it start with a slash? (the * is outside quotes)
    echo "absolute"
  else
    echo "relative"
  fi                              # fi ends the if
}
kind_of_path /etc/hosts           # absolute
kind_of_path notes.md             # relative
```

`== /*` means "starts with a slash", `== *.md` "ends in .md", and `== *-*` "has a dash somewhere".

**Counting arguments, and leaving early.** `$#` is how many arguments there are. Questions about numbers go in `(( ))`, and `return 0` leaves the function at once, reporting success:

```bash
list_items() {
  if (($# == 0)); then
    return 0
  fi
  printf 'item: %s\n' "$@"
}
list_items pen "blue ink"         # item: pen, then item: blue ink
list_items                        # prints nothing
```

Without the `if`, the second call would print `item: ` with nothing after it: `printf` always uses its format once, even with no values.

**Looking at part of a value.** `${file:1}` is everything after the first character. It lets you ask about the rest of a name:

```bash
word="-draft-2"
if [[ "${word:1}" == *-* ]]; then echo "a dash after the first character"; fi
```

**A variable that holds another variable's name.** This is the "indirect" row in the table:

```bash
color="blue"
wanted="color"
echo "$wanted"                    # color: the name
echo "${!wanted}"                 # blue: the value of the variable with that name
echo "${!wanted:-none}"           # blue, or none if color is unset or empty
```

**Several lines at once.** `printf '%s\n' "$a" "$b" "$c"` prints three lines, and an empty value gives an empty line.

## Try it

1. Make `hello.sh` above, then run it with `./hello.sh "Dana Whitfield"` and with `./hello.sh Dana Whitfield`. Explain the difference.
2. Set `f="/var/log/app/worker.2026-12-14.log"`. With parameter expansion only, print `worker.2026-12-14.log`, `worker`, `2026-12-14` and `/var/log/app`.
3. In an empty folder, run `touch a.txt b.txt`, then `x="*.txt"`, then compare `echo $x` with `echo "$x"`.
4. Print `${DEPLOY_ENV:-staging}` with the variable unset, then with `DEPLOY_ENV=prod`.
5. Run `printf '%s|' one "two three" four; echo`. How many fields were there, and why?

<details><summary>Answers</summary>

1. The first prints `Hello, Dana Whitfield.` and the second `Hello, Dana.` Without quotes the shell passes two arguments, and the script uses only `$1`.
2. Set `b="${f##*/}"`, which is `worker.2026-12-14.log`. Then `"${b%%.*}"` is `worker`, `"${f%/*}"` is `/var/log/app`, and the date takes two steps: `d="${b#*.}"`, then `"${d%.*}"`.
3. `echo $x` prints `a.txt b.txt`, because the unquoted value is expanded as a wildcard. `echo "$x"` prints `*.txt`.
4. `staging`, then `prod`.
5. Three: `one|two three|four|`. The quotes make `two three` one argument, and `printf` reuses its format for each one.

</details>

## Exercise

Open [`exercises/03_names/names.sh`](../exercises/03_names/names.sh). It has four functions to write: print arguments exactly as given, make a folder name from a customer's name, split a path, and read a setting with a default. Some tests run in a folder full of decoy files, so a missing quote shows up as a failure.

```bash
cd ~/projects/bash
./run-tests.sh 03_names
```

<details><summary>Stuck? Hints</summary>

- **`show_args`:** `list_items` above, with a different format. Use `"$@"` in quotes, or the stars and spaces won't survive.
- **`slugify`:** the worked example is nearly all of it. Use `$1` for the name, and print the result.
- **`split_path`:** work out the folder, name and extension one at a time, then print all three with one `printf`. With a slash in the path, two rows of the parameter expansion table give the folder and the name. Without one, the folder is `.` and the name is the whole path.
- **`split_path`, the extension:** start with it empty, and fill it in only if there's a dot after the first character. That's what `${name:1}` is for.
- **`setting`:** put `$1` in a variable called `name`, then it's one line with `${!name:-...}`.

</details>

**Done when:** it prints `12 passed, 0 failed`. Then compare with `solution.sh` and note one difference.

## Self-check

1. `for f in $(ls *.csv); do wc -l $f; done` works on your laptop but fails on the customer's export folder. What's likely different, and what's the fix?

    <details><summary>Answer</summary>

    Their file names have spaces (like `Q4 claims.csv`). `$(ls ...)` and `$f` are unquoted, so each name is split into words. Let the shell expand the wildcard directly and quote the variable: `for f in *.csv; do wc -l "$f"; done`.

    </details>

2. When would you use single quotes instead of double quotes?

    <details><summary>Answer</summary>

    When the text must reach the command exactly as written, with no expansion: an `awk` program (`'{print $1}'`), a regex with `$` or `\`, or text containing `$` that isn't a variable.

    </details>

3. A wrapper script runs `./deploy.sh $*`. Someone passes `--note "hotfix for login"`. What does `deploy.sh` receive, and what should the wrapper say instead?

    <details><summary>Answer</summary>

    It receives four arguments, `--note`, `hotfix`, `for` and `login`, because unquoted `$*` re-splits everything. The wrapper should pass `"$@"`, which keeps `hotfix for login` as one argument.

    </details>

4. `p=archive.tar.gz`. What do `${p%.*}` and `${p%%.*}` give, and why are they different?

    <details><summary>Answer</summary>

    `archive.tar` and `archive`. Both remove a match of `.*` from the end: `%` removes the shortest match (`.gz`), `%%` the longest (`.tar.gz`).

    </details>

5. Review of B2: a script prints `ERROR: no data` with `echo`, and a teammate's pipeline that reads the script's output breaks. What should the script do?

    <details><summary>Answer</summary>

    Print the error on stderr, `echo "ERROR: no data" >&2`, so it reaches the screen but not the next program in the pipeline, and exit with a non-zero status so the failure can be detected (B4).

    </details>

## Sources

- [GNU Bash manual: Shell Parameter Expansion](https://www.gnu.org/software/bash/manual/html_node/Shell-Parameter-Expansion.html), [Word Splitting](https://www.gnu.org/software/bash/manual/html_node/Word-Splitting.html) and [Quoting](https://www.gnu.org/software/bash/manual/html_node/Quoting.html)
- [BashPitfalls](https://mywiki.wooledge.org/BashPitfalls)
- [POSIX: echo, application usage](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/echo.html)
- [Google Shell Style Guide: quoting](https://google.github.io/styleguide/shellguide.html)

Next: [B4. Tests, branches, loops and exit status](b4-tests-loops-exit-status.md)
