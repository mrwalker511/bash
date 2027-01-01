# B1. The terminal, files and help

*[Home](../README.md) · Module 1 of 9 · Next: [B2. Pipes, redirection and the text tools](b2-pipes-redirection.md)*

**Goal:** move around a file system, look inside files, find things, and get help, all from the keyboard. By the end you can spend your first hour in a customer's handoff folder without a file browser.

## Lesson

### The terminal and the shell

The **terminal** is the window. The **shell** is the program running inside it that reads what you type and runs it. On most Linux servers it's Bash; on a Mac it's zsh.

**On a Mac, type `bash` and press Enter before you start each module.** The examples are written for Bash, and zsh breaks some of them: by default it doesn't treat `#` as a comment when you type at the prompt, it doesn't split unquoted variables (the whole point of B3), it numbers arrays from 1 instead of 0, and it refuses to run a command whose wildcard matches nothing. Type `exit` to go back to zsh. The scripts you write always run in Bash, because their first line says so.

A command is a program name followed by arguments, separated by spaces. Arguments that start with `-` are usually **options**:

```bash
ls -l /tmp
```

`ls` is the program, `-l` an option (long format), `/tmp` the argument (which folder). Options can often be grouped: `ls -la` is `ls -l -a`.

### Where am I?

```bash
pwd                 # print working directory: the folder you're "in"
ls                  # list what's here
ls -la              # long format, including hidden entries (names starting with .)
ls -t               # newest first; ls -S puts the biggest first
cd ~/projects/bash      # change directory; ~ is your home folder
cd ..               # up one level
cd -                # back to where you just were
```

A path that starts with `/` is **absolute**: it starts at the root of the file system. Any other path is **relative** to where you are. `.` means "here" and `..` means "the folder above". Press Tab to complete a file or folder name; press it twice to see the choices. Tab completion is faster than typing and it avoids typos.

### Looking inside files

```bash
cat notes.md              # print the whole file
less app.log              # page through it: space for the next page, /word to search, q to quit
head -n 20 app.log        # the first 20 lines
tail -n 20 app.log        # the last 20 lines
tail -f app.log           # keep printing new lines as they're written; Ctrl-C to stop
wc -l app.log             # count lines
file export.bin           # guess what kind of file it is
```

`tail -f` is how you watch a service's log while you reproduce a bug. `less` is how you read a log too big for the screen without loading it into an editor.

### Joining commands with a pipe

The `|` character, called a **pipe**, sends what one command prints into the next command, instead of to your screen. Read it as "then":

```bash
ls | head -n 3            # list the folder, then keep the first 3 lines
ls | wc -l                # list the folder, then count the lines: how many entries?
cat a.log b.log | wc -l   # join two files, then count the lines of both together
ls | sort -r              # list the folder, then sort the lines; -r reverses the order
```

`cat` with several files prints one after the other, as if they were a single file. `sort` on its own puts lines in alphabetical order. [B2](b2-pipes-redirection.md) is all about pipes; this is enough for now.

### Making, copying, moving and deleting

```bash
mkdir -p notes/kestrel    # make a folder, and any missing parents, with no error if it exists
touch notes/todo.md       # create an empty file, or update an existing file's modified time
cp a.txt b.txt            # copy a file
cp -R logs logs-backup    # copy a folder and everything in it
mv b.txt archive/         # move (or rename) a file
rm b.txt                  # delete a file
rm -r logs-backup/        # delete a folder and everything in it
```

**`rm` has no undo and no trash.** On a customer's machine, run `ls` on exactly what you're about to delete first, and add `-i` to be asked about each file when you're unsure.

### Wildcards

The shell expands wildcards into matching names before the command runs. If nothing matches, Bash passes the pattern on as it is. `*` matches any run of characters, `?` one character:

```bash
ls *.log            # every name ending in .log, in this folder
ls app-2026-1?.log  # app-2026-10.log, app-2026-11.log, app-2026-12.log
```

The command never sees `*.log`; it sees the list of names. That's why, in the next section, the pattern for `find` is in quotes: you want `find` to get the pattern itself, not the shell's expansion of it.

### Finding things

```bash
find ~/handoff -type f -name '*.log'        # every .log file, in any subfolder
find ~/handoff -type f -mtime -1            # files modified in the last 24 hours
grep -r 'timeout' ~/handoff/logs            # every line containing "timeout", in any file below
grep -rl 'timeout' ~/handoff/logs           # just the names of files that contain it
grep -rn -i 'vpn' ~/handoff/notes           # with line numbers, ignoring case
grep -rF 'v1.2' ~/handoff                   # -F: plain text, so the dot is a dot
```

`grep` treats its pattern as a regular expression, where `.` means "any character", so `grep v1.2` also matches `v112`. Add `-F` when you mean the text itself. Regular expressions come properly in [B6](b6-data-tools.md).

### Getting help

```bash
man grep            # the manual page; / to search, q to quit
grep --help         # a short summary (GNU tools; see the note below)
help cd             # help for a shell builtin, in Bash
type cd grep        # is it a builtin, a function, an alias, or a program on disk?
command -v jq       # where a program is, or nothing (and exit status 1) if it's not installed
```

Some commands, like `cd`, are **builtins**: part of the shell, not programs on disk. `man cd` doesn't help there; in Bash, `help cd` does.

**Linux and macOS:** most Linux tools are the GNU versions; macOS has BSD versions with the same names. BSD tools often don't have `--help` (use `man`), and some options differ. One you'll meet in the exercise: `wc -l` on a Mac pads its number with spaces. [B8](b8-processes-portability.md#linux-and-macos-the-differences-that-bite) lists the differences that matter most.

### Worked example: the first hour in a handoff folder

Say a customer's IT team sends you a zip of logs and notes before the kickoff. You've unzipped it into `~/handoff`. Here's a first look, one question at a time:

```bash
cd ~/handoff
ls -la                                  # what's at the top level? anything hidden, like .env?
find . -type f | head -n 50             # every file, to get a sense of the shape
find . -type f | wc -l                  # how many files in all
find . -type f -name '*.log' | wc -l    # how many are logs
ls -lt logs | head -n 5                 # the newest logs first (-t sorts by modified time)
tail -n 50 logs/app.log                 # how does the latest log end?
grep -c ' ERROR ' logs/app.log          # how many error lines? (-c counts matching lines)
grep -rliE 'password|secret|token' .    # did they send any credentials by mistake?
```

The last line matters. If the customer sent a credential, don't open or copy it: tell their IT contact so they can rotate it, and write down what you found and who you told. `-i` ignores case, and `-E` switches `grep` to extended patterns, where `|` means "or".

Each answer should lead to the next question. That habit, one small question, one command, read the answer, is most of what working in a shell is.

### Before you start the exercise

So far you've typed commands. The exercise asks you to save commands as **functions**, which needs four more ideas.

**1. A function is a command you make yourself.** Give it a name, then `()`, then put the commands to run between `{` and `}`. Type this at the prompt:

```bash
count_entries() {
  ls | wc -l
}
count_entries             # runs the command inside, like any other command
```

**2. `$1` and `$2` are the values you type after its name.** That function only works on the folder you're in. To let whoever runs it choose, use `$1`, which stands for the first value, and `$2`, which stands for the second:

```bash
cd ~/projects/bash        # the examples use this training's own folders
count_entries() {
  ls "$1" | wc -l
}
count_entries lessons     # $1 is lessons, so it runs: ls lessons | wc -l
count_entries docs        # $1 is docs, so it runs: ls docs | wc -l

find_word() {
  grep "$1" "$2"
}
find_word make README.md  # $1 is make, $2 is README.md: grep make README.md
```

These values are called **arguments**. When an exercise says `count_files DIR EXT`, it means `$1` will be DIR and `$2` will be EXT. You need them because the tests run your function on folders of their own, whose names you can't know in advance.

**3. Put `"$1"` in double quotes, and mind where the `*` goes.** Quotes keep a name with a space in one piece ([B3](b3-variables-quoting.md) explains why). A `*` inside quotes isn't expanded by the shell, so:

```bash
ls "$1"/*.md                    # star outside the quotes: the shell finds the files
find "$1" -name "*.md"          # star inside: find gets the pattern, as find needs
find "$1" -name "draft-$2.*"    # $2 is still filled in between double quotes
```

With single quotes, `'draft-$2.*'`, the `$2` would not be filled in.

**4. Print exactly what's asked.** `wc -l notes.md` prints the name after the number, and with several files it prints one line for each. Send it text through a pipe and it prints the number alone. On a Mac that number has spaces in front, which `tr -d ' '` (delete every space) removes:

```bash
cat notes.md | wc -l | tr -d ' '
```

**Putting it together.** Here's the method for every exercise in this training, on a question that isn't in yours: print the name of the biggest file in a folder.

```bash
ls -S lessons               # 1. get it working at the prompt, on a real folder
ls -S lessons | head -n 1   # 2. add one step at a time, looking at the output each time
largest_file() {            # 3. wrap it in a function, with $1 in place of the real folder
  ls -S "$1" | head -n 1
}
largest_file exercises      # 4. try it on a different folder
```

**Where your answer goes.** Each function in the exercise file starts like this:

```bash
count_files() {
  echo "not written yet" >&2
  return 1
}
```

Those two lines only say that you haven't written it yet. Delete both and put your command there. Leave the name, the `{` and the `}`. To try your function by hand, load the file with `source`, which reads its functions into the shell you're typing in:

```bash
cd ~/projects/bash
source exercises/01_explore/explore.sh
count_files lessons md
```

After you change the file, run `source` again. Then run the tests. A failing test shows what it `expected` and the `actual` text your function printed; `''` means it printed nothing.

## Try it

Do these in `~/projects/bash`, this training's folder, without looking anything up beyond `man` and `help`:

1. Print the absolute path of the `exercises` folder, from anywhere, using `cd` and `pwd`.
2. Count the `.sh` files under `exercises`.
3. List the files under `exercises` that mention `curl`.
4. Show the last 5 lines of `Makefile`.
5. Find out whether `jq` is a builtin or a program, and where it is.

<details><summary>Answers</summary>

1. `cd ~/projects/bash/exercises && pwd`. Starting with `~` makes the path absolute, so it works from anywhere.
2. `find exercises -name '*.sh' | wc -l` prints 27: three scripts in each of the nine folders. Any you've added count too.
3. `grep -rl curl exercises`.
4. `tail -n 5 Makefile`.
5. `type jq` says it's a program and gives its path. So does `command -v jq`, with the path alone.

</details>

## Exercise

Open [`exercises/01_explore/explore.sh`](../exercises/01_explore/explore.sh). It has four functions to fill in, one question about a handoff folder each, with the rules in its comments. Each answer is one command or a short pipeline. Run the tests from this training's folder:

```bash
cd ~/projects/bash
./run-tests.sh 01_explore
```

<details><summary>Stuck? Hints</summary>

- **Start at the prompt.** Solve each one for a real folder first, such as `lessons`, then swap in `$1` and `$2`.
- **`count_files`:** two steps, find the files and count them. The name pattern is a star, a dot, then `$2`. Use `-type f` to count only files, and remove the spaces from the number.
- **`newest_file`:** the same shape as `largest_file` above, with a different option for `ls`.
- **`total_lines`:** if you get several lines, you gave `wc` the files. Join them into one stream first.
- **`files_mentioning`:** "Finding things" has the three `grep` options you need: search subfolders, names only, plain text. `grep` takes the word first and the folder second, and here they arrive the other way round. Sort at the end.

</details>

**Done when:** it prints `7 passed, 0 failed`. Then open `solution.sh` in the same folder and write down one difference from your answer.

## Self-check

1. You're in `/srv/app/logs`. What's the difference between `cd ../config` and `cd /config`?

    <details><summary>Answer</summary>

    `../config` is relative: it goes up one level to `/srv/app` and into `config`, so you end up in `/srv/app/config`. `/config` is absolute: a folder named `config` at the root of the file system, which probably doesn't exist.

    </details>

2. Why does `find . -name '*.log'` need the quotes, and what can go wrong without them?

    <details><summary>Answer</summary>

    Without quotes, the shell expands `*.log` before `find` runs. If the current folder has one log, `find` gets that one name and finds only files with exactly that name. If it has two, `find` gets an extra argument and fails with an error. With quotes, `find` gets the pattern itself and matches it in every folder.

    </details>

3. You need to delete `/data/exports/tmp` on a customer's server. What do you run first, and why?

    <details><summary>Answer</summary>

    `ls -la /data/exports/tmp` (or `find /data/exports/tmp | head`), to see exactly what's there and that the path is the one you mean. `rm -r` can't be undone, and a customer's server has no trash.

    </details>

4. `grep -r 1.5.0 .` returns lines that mention `105.0`. Why, and how do you fix it?

    <details><summary>Answer</summary>

    The pattern is a regular expression, where `.` matches any character, so `1.5.0` matches `105.0`. Use `grep -rF 1.5.0 .` to search for the text as written.

    </details>

5. `man cd` says there's no manual entry. Where's the help for `cd`, and why isn't it in `man`?

    <details><summary>Answer</summary>

    `cd` is a shell builtin, not a program on disk, so it has no manual page of its own. In Bash, `help cd` shows it; `type cd` confirms it's a builtin. (It has to be a builtin: a separate program can't change the folder of the shell that started it.)

    </details>

## Sources

- [GNU Bash manual: Shell Builtin Commands](https://www.gnu.org/software/bash/manual/html_node/Shell-Builtin-Commands.html) and [Filename Expansion](https://www.gnu.org/software/bash/manual/html_node/Filename-Expansion.html)
- [POSIX: find](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/find.html) and [grep](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/grep.html)
- [Apple: change the default shell in Terminal](https://support.apple.com/guide/terminal/trml113/mac)

Next: [B2. Pipes, redirection and the text tools](b2-pipes-redirection.md)
