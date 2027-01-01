#!/usr/bin/env bash
# Exercise 04 (module B4): an eval gate a CI job can trust.
#
# Usage: gate.sh THRESHOLD RESULTS_FILE
#
# RESULTS_FILE has one case per line: an ID, a space, then pass or fail.
#   d-001 pass
#   d-002 fail
# Skip blank lines and lines starting with #. The last line may have no newline at the end.
#
# Print one line to standard output:
#   pass rate: 15/16 (93%) threshold 80%: PASS
# The percentage is rounded down to a whole number. The verdict is PASS when
# passed/total is at least THRESHOLD/100, worked out exactly, and FAIL otherwise. So never
# round up: 2/3 is 66.67%, which must fail a threshold of 67.
#
# Exit status, which is what CI reads:
#   0  PASS
#   1  FAIL
#   2  a usage problem, with a message on standard error and nothing on standard output:
#      not exactly 2 arguments; THRESHOLD not a whole number from 0 to 100; the file
#      missing or unreadable; a result that isn't pass or fail (say which line number);
#      or no cases at all.
#
# Test: ./run-tests.sh 04_gate

echo "not written yet" >&2
exit 1
