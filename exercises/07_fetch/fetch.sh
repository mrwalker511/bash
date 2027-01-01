#!/usr/bin/env bash
# Exercise 07 (module B7): a download step you'd trust in a customer's deploy.
#
# Usage: fetch.sh [-r ATTEMPTS] [-s SHA256] URL DEST
#   -r ATTEMPTS  how many tries in all before giving up (default 3)
#   -s SHA256    the expected SHA-256 of the file (64 hex characters)
#
# Requirements (the tests check each one):
#   1. Download URL with curl. Use curl's -f so an HTTP error page isn't saved as data.
#   2. Never leave DEST half-written: download to a temporary file in DEST's folder
#      (mktemp), and mv it onto DEST only when everything has succeeded.
#   3. Retry a failed download, up to ATTEMPTS tries in all. Wait FETCH_BACKOFF seconds
#      (default 1; it may be a fraction such as 0.2) before the second try, then double
#      the wait each time. Don't retry an HTTP 4xx answer such as 404, which won't change:
#      exit 1 at once. The exceptions are 408 and 429, which mean "try again later".
#      curl's -w '%{http_code}' prints the HTTP status.
#   4. With -s: check the download's SHA-256 before moving it. On a mismatch, exit 1 and
#      leave DEST as it was. If DEST already matches, exit 0 without downloading.
#   5. Remove the temporary file whatever happens, including when the script is killed
#      with TERM (then exit 143) or interrupted with INT (then exit 130). Make a kill
#      during the backoff wait take effect at once, not after the wait.
#   6. Progress and errors go to standard error, and an error names the URL. Print
#      nothing on standard output.
#   7. Exit 0 on success, 1 when the download or checksum fails, 2 for usage problems
#      (unknown option, wrong number of arguments, -r not a whole number of 1 or more,
#      -s not 64 hex characters, DEST's folder missing or not writable, DEST itself a folder).
# It must work on Linux and macOS: sha256sum may not exist on a Mac, where the command
# is shasum -a 256.
#
# Start from the production template, templates/script.sh.
# Test: ./run-tests.sh 07_fetch

echo "not written yet" >&2
exit 1
