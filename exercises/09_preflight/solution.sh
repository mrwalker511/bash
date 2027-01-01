#!/usr/bin/env bash
# The reference answer for exercise 09 is this repo's own script: bin/preflight.sh.
exec "$(dirname "${BASH_SOURCE[0]}")/../../bin/preflight.sh" "$@"
