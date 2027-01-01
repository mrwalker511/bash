#!/usr/bin/env bash
# Exercise 06 (module B6): quick reports on a customer's data files.
#
# Usage: report.sh COMMAND FILE
#
# report.sh payers claims.csv
#   The CSV has a header row, then: claim_id,payer,status,billed,paid
#   No field contains a comma or quotes. The file may have Windows line endings (\r\n).
#   Print one line per payer, "payer,claims,paid" where claims is the number of rows and
#   paid is the sum of the paid column with 2 decimals, highest paid first:
#     Blue Ridge Health Plan,2,410.10
#
# report.sh errors traces.jsonl
#   One JSON object per line. For lines whose "status" is "error", count the values of
#   .error.code, using "unknown" when there is no code. Print "count code", highest count
#   first; ties in alphabetical order of code:
#     3 rate_limited
#   If a line isn't valid JSON, exit non-zero with jq's message on standard error.
#
# report.sh redact notes.txt
#   Print the file with every email address replaced by [EMAIL] and every number shaped
#   like 123-45-6789 (and not part of a longer number) replaced by [SSN]. An email here is
#   letters, digits or ._%+- then @ then letters, digits, dots or dashes, a dot, and letters.
#
# Any other COMMAND, or a missing FILE: a usage message on standard error and exit 2.
# Use awk for payers, jq for errors, and sed -E for redact (only features that work in
# both GNU and BSD sed: no \b, no \d).
# Test: ./run-tests.sh 06_report

echo "not written yet" >&2
exit 1
