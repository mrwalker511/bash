#!/usr/bin/env bash
# Exercise 02 (module B2): which errors matter most in a customer's log?
#
# Reads a log on standard input. Each line looks like:
#   2026-12-14T09:00:01Z ERROR payments: connection refused
# that is: a timestamp, a space, a level (INFO, WARN or ERROR), a space, then the message.
#
# Print the 3 most common ERROR messages, most common first, one per line, as the count,
# one space, then the message:
#   9 payments: connection refused
# Only lines whose level is ERROR count. If there are fewer than 3 different messages,
# print the ones there are. If there are none, print nothing and exit 0.
#
# Build it as one pipeline. Try it:  ./exercises/02_triage/triage.sh < exercises/02_triage/data/app.log
# Test it:                           ./run-tests.sh 02_triage

echo "not written yet" >&2
exit 1
