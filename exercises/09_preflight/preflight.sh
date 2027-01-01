#!/usr/bin/env bash
# Exercise 09 (module B9, the capstone): a preflight check for a customer's machine.
#
# Usage: preflight.sh [-q] CHECKS_FILE
#   -q  print only failures, warnings and the summary
#
# CHECKS_FILE lists one check per line. Skip blank lines, and treat everything from a #
# to the end of a line as a comment.
#   tool NAME [MIN_VERSION]   NAME is on PATH, and its version is at least MIN_VERSION
#   env NAME                  environment variable NAME is set and not empty
#   disk PATH MIN_MB          the filesystem holding PATH has at least MIN_MB MB free
#   writable DIR              DIR exists and you can write to it
#   url URL                   URL answers over HTTP(S) within 5 seconds (any status)
#
# Output: one line per check, in file order, starting with PASS, WARN or FAIL and a space.
# Then a last line:  preflight: 5 passed, 1 failed, 0 warnings
#   - tool: run "NAME --version"; the version is the first number with dots (like 2.43.0)
#     on the first line. Compare it part by part as numbers: 2.10 is newer than 2.9, and
#     a missing part counts as 0. If no version can be read, that's a WARN, not a FAIL.
#   - env: never print the variable's value.
#   - disk: use df -Pk, which prints the same format on Linux and macOS.
#   - url: use curl with a 5-second limit. If curl isn't installed, that's a WARN.
# Check the whole file before running any check: a line with an unknown check, the wrong
# number of words, a bad variable name, a MIN_MB that isn't a whole number or a version
# that isn't numbers and dots is a usage problem. Say which line on standard error.
#
# Exit status: 0 no FAIL (warnings are fine), 1 at least one FAIL, 2 usage problem
# (wrong arguments, unknown option, unreadable file, bad line, or a file with no checks).
#
# Test: ./run-tests.sh 09_preflight

echo "not written yet" >&2
exit 1
