#!/usr/bin/env bash
# The reference answer for exercise 07 is this repo's own script: bin/fetch.sh.
exec "$(dirname "${BASH_SOURCE[0]}")/../../bin/fetch.sh" "$@"
