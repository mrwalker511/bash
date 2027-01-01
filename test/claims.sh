#!/usr/bin/env bash
# claims.sh: tries what the lessons say about Bash and the standard tools, so a statement
# that's wrong, or stops being true, fails CI. CI runs it on Linux and macOS.
#
# Usage: test/claims.sh
# Exit status: 0 if every claim holds, 1 if any doesn't.
#
# The examples are single-quoted on purpose: each one is code for a fresh Bash to run.
# shellcheck disable=SC2016
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp" || exit 1
export here

passed=0
failed=0

# claim WHERE WHAT EXPECTED CODE: runs CODE in a fresh Bash and compares its stdout with
# EXPECTED. Errors are hidden: a claim about a failure prints the exit status instead.
claim() {
  local got
  got="$(bash -c "$4" 2>/dev/null)"
  if [[ "$got" == "$3" ]]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    printf 'WRONG %s: %s\n  expected: %q\n  got:      %q\n' "$1" "$2" "$3" "$got" >&2
  fi
}

# --- B1 and B2
claim B1 "grep treats a dot as any character" 1 'echo v112 | grep -c v1.2'
claim B1 "-F makes the dot a dot" 0 'echo v112 | grep -cF v1.2'
claim B1 "a wildcard with no match stays as it is" '*.nomatch' 'echo *.nomatch'
claim B1 "27 scripts under exercises" 27 'cd "$here"; for d in exercises/0*/; do n="$(basename "$d")"; ls "$d${n#0?_}.sh" "$d"solution.sh "$d"test.sh; done | grep -c .'
claim B2 "> out 2>&1 catches both streams" 2 '{ echo a; echo b >&2; } >o 2>&1; grep -c . o'
claim B2 "2>&1 > out catches only stdout" $'b\n1' '{ echo a; echo b >&2; } 2>&1 >o; grep -c . o'
claim B2 "sort f > f empties the file" 0 'echo x >f; sort f >f; echo $(($(wc -c <f)))'
claim B2 "a pipeline has its last command's status" 0 'false | true; echo $?'
claim B2 "the C locale puts capitals first" $'B\na' 'printf "a\nB\n" | LC_ALL=C sort'
log='cd "$here/exercises/02_triage/data"; '
claim B2 "Try it 1" 6 "$log"'grep -c " WARN " app.log'
claim B2 "Try it 2" $'2026-12-14T09:03:15Z\n2026-12-14T11:35:49Z' "$log"'for c in head tail; do $c -n 1 app.log | cut -d " " -f 1; done'
claim B2 "Try it 3" 18 "$log"'echo $(($(grep " ERROR " app.log | wc -l)))'
claim B2 "Try it 5" 3 "$log"'echo $(($(cut -d " " -f 2 app.log | sort -u | wc -l)))'

# --- B3
p='p=reports/2026/denials.tar.gz; '
claim B3 '${p##*/}' denials.tar.gz "$p"'echo "${p##*/}"'
claim B3 '${p%/*}' reports/2026 "$p"'echo "${p%/*}"'
claim B3 '${p%.*}' reports/2026/denials.tar "$p"'echo "${p%.*}"'
claim B3 '${p%%.*}' reports/2026/denials "$p"'echo "${p%%.*}"'
claim B3 '${p##*.}' gz "$p"'echo "${p##*.}"'
claim B3 '${p/2026/2027}' reports/2027/denials.tar.gz "$p"'echo "${p/2026/2027}"'
claim B3 '${p//\//_}' reports_2026_denials.tar.gz "$p"'echo "${p//\//_}"'
claim B3 '${#p}' 27 "$p"'echo "${#p}"'
claim B3 '${p:0:7}' reports "$p"'echo "${p:0:7}"'
claim B3 "echo takes -n as an option" "" 'x=-n; echo "$x"'
claim B3 "the slug example" st-mary-s-north 'n="St. Mary'"'"'s (North)"; l="${n,,}"; d="$(printf %s "$l" | LC_ALL=C tr -cs a-z0-9 -)"; s="${d%-}"; echo "${s#-}"'
claim B3 "Try it 2" 'worker 2026-12-14 /var/log/app' 'f=/var/log/app/worker.2026-12-14.log; b="${f##*/}"; d="${b#*.}"; echo "${b%%.*} ${d%.*} ${f%/*}"'
claim B3 "Try it 5" 'one|two three|four|' 'printf "%s|" one "two three" four'

# --- B4
claim B4 "grep's three statuses" '0 1 2' 'echo a >g; grep -q a g; a=$?; grep -q b g; b=$?; grep -q a /no/such; echo $a $b $?'
claim B4 "not found is 127, not executable is 126" '127 126' 'no-such-cmd; a=$?; : >x; ./x; echo $a $?'
claim B4 "08 is an error, 10#08 isn't" '1 9' 'bash -c "echo \$((08 + 1))" >o; a=$?; echo $a $((10#08 + 1))'
claim B4 "divide last" '0 66' 'echo $((2 / 3 * 100)) $((2 * 100 / 3))'
claim B4 "(( )) can run a command hidden in a value" ran 'x="a[\$(echo ran >f4; echo 0)]"; ((x == 0)); cat f4'
claim B4 "a last line without a newline is skipped" '1 2' 'printf "a\nb" >f; n=0; while read -r _; do n=$((n+1)); done <f; m=0; while read -r l || [[ -n $l ]]; do m=$((m+1)); done <f; echo $n $m'
claim B4 "a counter in a piped loop is lost" '0 2' 'n=0; printf "a\nb\n" | while read -r _; do n=$((n+1)); done; a=$n; while read -r _; do n=$((n+1)); done < <(printf "a\nb\n"); echo $a $n'
claim B4 "cat -e shows line ends" 'a$' 'echo a | cat -e'
claim B4 "self-check 3: rounding to nearest passes wrongly" '67 no' 'awk "BEGIN { printf \"%.0f \", 200 / 3 }"; if ((2 * 100 >= 67 * 3)); then echo yes; else echo no; fi'
claim B4 "[ ] with an empty unquoted variable is an error" 2 'n=""; [ $n == "" ]; echo $?'

# --- B5
claim B5 "local hides a failure" '0 1' 'f() { local n="$(false)"; a=$?; local m; m="$(false)"; echo $a $?; }; f'
claim B5 "Try it 5" acme-health-east 'source "$here/exercises/03_names/solution.sh"; slugify "Acme Health/East"'

# --- B6
data='cd "$here/exercises/06_report/data"; '
# Ask uname, not grep --version: the macOS grep's version text says "GNU" too.
if [[ "$(uname)" == Darwin ]]; then d=1; else d=0; fi
claim B6 "grep -E reads \\d as a digit on macOS, not on Linux" "$d" 'echo 123 | grep -cE "\d"'
if [[ "$(uname)" == Darwin ]]; then d=no; else d=yes; fi
claim B6 "grep -P is GNU only" "$d" 'if echo 1 | grep -qP "\d"; then echo yes; else echo no; fi'
claim B6 "sed -i.bak works on both" b 'echo a >f; sed -i.bak s/a/b/ f && cat f'
claim B6 "jq's // replaces null and false" $'x\nx' 'printf "{}\n{\"a\":false}\n" | jq -r ".a // \"x\""'
claim B6 "Try it 1" 2 "$data"'grep -cE "\"latency_ms\":([3-9][0-9]{4}|[0-9]{6,})" traces.jsonl'
claim B6 "Try it 2" 'c-1001 c-1002 c-1004 c-1005 c-1006 c-1007' "$data"'echo $(awk -F, '"'"'NR > 1 { sub(/\r$/, ""); if ($5 + 0 < $4 + 0) print $1 }'"'"' claims.csv)'
claim B6 "Try it 3" '7 0' "$data"'sed -e 1d -e $'"'"'s/\r$//'"'"' claims.csv >"$OLDPWD/f"; cd "$OLDPWD"; echo $(($(wc -l <f))) $(grep -c $'"'"'\r'"'"' f)'
claim B6 "Try it 4" r-06 "$data"'jq -r '"'"'select(.status == "error" and .error == null) | .request_id'"'"' traces.jsonl'
claim B6 "Try it 5" 726 "$data"'jq -s '"'"'map(select(.status == "ok").latency_ms) | add / length'"'"' traces.jsonl'

# --- B7
claim B7 "set -e: ((i++)) from 0 exits" 1 'bash -c "set -e; i=0; ((i++)); echo reached"; echo $?'
claim B7 "\$( ) doesn't inherit -e" hi 'set -e; x="$(false; echo hi)"; echo "$x"'
claim B7 "inherit_errexit makes it stop" 1 'bash -c "set -e; shopt -s inherit_errexit; x=\"\$(false; echo hi)\"; echo \"\$x\""; echo $?'
# 141 normally; 1 where the parent process ignores SIGPIPE, as GitHub's Linux runners do.
claim B7 "pipefail fails a pipeline that head ends early" $'y\nfailed' 'set -o pipefail; if yes | head -n 1; then echo ok; else echo failed; fi'
claim B7 "cleanup with && turns success into 1, with if it doesn't" '1 0' 't=""; export t
  bash -c "set -e; c() { [[ -n \"\$t\" ]] && echo x; }; trap c EXIT; true"; a=$?
  bash -c "set -e; c() { if [[ -n \"\$t\" ]]; then echo x; fi; }; trap c EXIT; true"; echo $a $?'
claim B7 "-e is off inside a function used as a condition" reached 'set -e; f() { false; echo reached; }; if f; then :; fi'
claim B7 "wait lets a TERM trap run at once" 'yes 143' 'bash -c "trap \"exit 143\" TERM; sleep 4 & wait \$!" & p=$!; sleep 0.5; s=$SECONDS; kill $p; wait $p; c=$?; ((SECONDS - s < 3)) && echo "yes $c"'

# --- B8
claim B8 "a job stopped with TERM gives 143" 143 'sleep 30 & kill $!; wait $!; echo $?'
claim B8 "( ) loses a change, { } keeps it" '1 2' 'x=1; (x=2); a=$x; { x=2; }; echo $a $x'
claim B8 "background jobs in a script ignore INT" 0 'sleep 1 & sleep 0.3; kill -INT $!; wait $!; echo $?'
claim B8 "wait with no arguments returns 0" 0 'false & wait; echo $?'
claim B8 "mkdir works as a lock" '0 1' 'mkdir lk; a=$?; mkdir lk; echo $a $?'
claim B8 "Try it 5" 3 'cp "$here/exercises/06_report/data/claims.csv" copy.csv; sed -i.bak s/Medicaid/MCD/ copy.csv; grep -c MCD copy.csv'
if [[ "$(uname)" == Darwin ]]; then
  claim B8 "macOS ships Bash 3.2" 3 '/bin/bash -c "echo \${BASH_VERSINFO[0]}"'
  claim B8 "no flock on macOS" no 'if [[ -x /usr/bin/flock ]]; then echo yes; else echo no; fi'
  claim B8 "no timeout on macOS" no 'if [[ -x /usr/bin/timeout ]]; then echo yes; else echo no; fi'
fi

echo "$passed claims hold, $failed wrong"
((failed == 0))
