# shellcheck shell=bash
# Exercise 01 (module B1): find your way around a customer's handoff folder.
#
# A customer has sent a folder of logs and notes. Each function below answers one question
# about a folder with a single command, or a short pipeline. The tests source this file
# and call the functions, so write only the function bodies.
#
# Run the tests:   ./run-tests.sh 01_explore
# Try one by hand: source exercises/01_explore/explore.sh && count_files /var/log log

# count_files DIR EXT
# Print how many files under DIR, in any subfolder, have names ending in .EXT.
# Print just the number, like 3, with no spaces around it.
count_files() {
  echo "not written yet" >&2
  return 1
}

# newest_file DIR
# Print the name (not the path) of the most recently modified entry directly inside DIR.
newest_file() {
  echo "not written yet" >&2
  return 1
}

# total_lines DIR
# Print the total number of lines across every file ending in .log directly inside DIR
# (not in subfolders). Just the number.
total_lines() {
  echo "not written yet" >&2
  return 1
}

# files_mentioning DIR WORD
# Print the path of every file under DIR, in any subfolder, that contains WORD, one per
# line, sorted. Paths start with DIR as given.
files_mentioning() {
  echo "not written yet" >&2
  return 1
}
