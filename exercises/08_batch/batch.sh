#!/usr/bin/env bash
# Exercise 08 (module B8): run a slow step over many files, a few at a time.
#
# Usage: batch.sh [-j N] CMD FILE...
#   -j N   run at most N jobs at once (default 4; a whole number of 1 or more)
#
# Runs "CMD FILE" once for each FILE, in the background, never more than N at a time.
# CMD is one command name or path. Keep each job's output (standard output and error
# together) out of the terminal while it runs.
#
# When every job has finished:
#   - print one line per FILE, in the order given, to standard output:
#       ok notes/a.txt
#       FAIL notes/b c.txt (exit 3)
#   - for each failed job, print its last 5 lines of output to standard error
#   - exit 0 if every job succeeded, 1 if any failed
# Exit 2 for usage problems: no CMD or no FILEs, an unknown option, a bad -j value.
# If the script gets TERM or INT, stop the jobs still running and exit 143 or 130.
# File names can contain spaces.
#
# Test: ./run-tests.sh 08_batch

echo "not written yet" >&2
exit 1
