#!/usr/bin/env bash
# Exercise 05 (module B5): check a customer environment has the settings a deploy needs,
# without ever printing a secret.
#
# Usage: envcheck.sh [-q] [-f FILE] [NAME...]
#   -f FILE  read required variable names from FILE, one per line; skip blank lines and
#            lines starting with #. Can be combined with NAME arguments.
#   -q       quiet: print nothing for variables that are set
#   -h       print this help on standard output and exit 0
#
# For each required name, in order (names from FILE first, then NAME arguments, each
# name checked once even if listed twice):
#   - set and not empty: print "ok NAME" on standard output (unless -q)
#   - unset or empty:    print "missing NAME" on standard error
# Never print a variable's value: these are API keys and database passwords.
#
# Exit status: 0 if all are set, 1 if any are missing, 2 for a usage problem (message on
# standard error): an unknown option, -f with no file or a file that can't be read, a
# name that isn't a valid variable name (letters, digits and _, not starting with a
# digit), or no names at all.
#
# Structure it the way module B5 shows: small functions, a main function, getopts.
# Test: ./run-tests.sh 05_envcheck

echo "not written yet" >&2
exit 1
