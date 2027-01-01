# The course on an Android phone, with Termux

*[Home](../README.md) · [Glossary](glossary.md)*

[Termux](https://termux.dev/) is an app that gives your phone a real terminal with Bash, no root needed. `learn.sh` puts the whole course in it: lessons, tasks, exercises, tests, quizzes and your progress. Once it's installed, everything works offline.

## Install it

- [ ] **1. Install Termux**  
  Get it from [F-Droid](https://f-droid.org/packages/com.termux/), the source the Termux project recommends. Don't mix sources: if you have Termux from somewhere else, either keep using that one or uninstall it first, which deletes its files.

- [ ] **2. Install the tools**  
  Open Termux and run these one at a time. If you're asked a question, press Enter to accept the default.

  ```bash
  pkg update
  pkg upgrade
  pkg install git jq shellcheck
  ```

- [ ] **3. Get the course**

  ```bash
  mkdir -p ~/projects && cd ~/projects
  git clone https://github.com/mrwalker511/bash.git && cd bash
  ```

  Keep it in your home folder, as above. Android doesn't let scripts run from shared storage (`/sdcard`).

- [ ] **4. Check it and start**

  ```bash
  ./learn.sh check
  ./learn.sh
  ```

  **Done when:** `check` ends with "Ready", and the second command shows nine modules.

**To open it with one word,** add a shortcut, then open a new session:

```bash
echo "alias learn='~/projects/bash/learn.sh'" >> ~/.bashrc
```

## Use it

Type a module's number, then work down its menu: read, try the small tasks, do the exercise, take the quiz. In a lesson, swipe or press space to move, `/word` searches, and `q` goes back to the menu.

- **Writing an answer** opens the `nano` editor. Save with Ctrl-O then Enter, and leave with Ctrl-X. The Ctrl key is in the row above the keyboard.
- **Two windows at once:** swipe in from the left edge and tap "New session", so you can read in one and type in the other.
- **Commands work without the menu too:** `./learn.sh read 3`, `./learn.sh test 3`, `./learn.sh quiz 3`. `./learn.sh -h` lists them.
- **To update the course:** commit your answers first with `git add -A && git commit -m "my answers"`, then run `git pull --no-rebase`. The first time, Git may ask for your name and email: run the two commands it prints.

Your progress is kept in `~/.local/share/bash-training/progress`. Uninstalling Termux deletes that and your answers, so push them to a GitHub repo of your own if you want to keep them.

## What's different on a phone

Termux is Linux with the GNU tools, so follow the Linux notes in the lessons. These are the exceptions:

| In a lesson | In Termux |
|---|---|
| `/tmp` | Doesn't exist. Use `$TMPDIR`. `mktemp` already does. |
| `/var/log` (B4, task 2) | Doesn't exist. Try the task on `$PREFIX/share` instead. |
| `sudo apt-get install` | `pkg install`, without `sudo` |
| `#!/usr/bin/env bash` | Works, because Termux translates the path when it starts a script |
| Docker (B9, step 6) | Not available. Do that step on a computer. |

## Optional: your own AI model as a tutor

If you run a model yourself, `learn.sh` can ask it questions (`ask`) and get a hint on your exercise answer (`aihint`). You don't need one: the tests already tell you what's wrong, and they're right more often. Small models make confident mistakes about Bash, so use one to explain an idea, and let the tests decide.

It works with any server that offers the OpenAI-style API, such as Ollama (port 11434), LM Studio (1234) or llama.cpp's `llama-server` (8080).

**The model is on your phone.** Start its server in one Termux session, then in another:

```bash
export LEARN_AI_URL=http://127.0.0.1:11434
./learn.sh ask 3 "why do I need quotes around a variable?"
```

**The model is on your computer.** The safest way is a tunnel over SSH, which keeps the model private. Your computer needs an SSH server running. Put in your own user name and your computer's address:

```bash
pkg install openssh
ssh -N -L 11434:127.0.0.1:11434 you@192.168.1.20
```

Leave that running, and use the same `LEARN_AI_URL` as above in a second session. You can also set the server to listen on your network and use its address directly, but then anyone on that Wi-Fi can use it, so only do that at home.

To keep the setting, add the `export` line to `~/.bashrc`. If the server has several models, pick one with `export LEARN_AI_MODEL=name`.

`aihint` sends your script and its test results, and `ask` sends your question, to that address and nowhere else. Nothing is sent when `LEARN_AI_URL` isn't set.
