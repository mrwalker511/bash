#!/usr/bin/env bash
# check-taught.sh: checks that each exercise can be solved from the lessons.
# Everything a reference answer uses (the list below) must appear in the code of that
# module's lesson, or an earlier one, before the tasks start. Hints don't count.
#
# Usage: test/check-taught.sh
# Exit status: 0 if all is taught, 1 if anything isn't.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# One per line: a name, a tab, and an extended regular expression that finds it in code.
constructs() {
  cat <<'LIST'
$1 and $2	\$[12]([^0-9]|$)
a function	^ *[a-z_]+\(\) *\{
a pipe	[^|]\|([^|&]|$)
$(command)	\$\(([^(]|$)
$((arithmetic))	\$\(\(
((test))	(^|[^$(])\(\(
[[ test ]]	\[\[ 
[[ x == pattern ]]	== ("[^"]*"\*|\*|/)
[[ x =~ regex ]]	=~
if	(^|[ ;])if 
&& or ||	&&|\|\|
case	(^|[ ;])case 
? in a case pattern	4\?\?\)
a while read loop	while .*read
read into several names	read -r [a-z_]+ [a-z_]+
read into an array	read -r -a
IFS for one separator	IFS=[^ "$]
<<< text	<<<
a here-document	<<'?[A-Z]
a for loop	(^|[ ;])for [a-z]
a counting for loop	for \(\(
continue	(^|[^a-z])continue
break	(^|[^a-z])break
local	(^|[ ;])local 
local -a or -A	(local|declare) -[aA]
return	(^|[^a-z])return
exit with a status	(^|[^a-z])exit [0-9"]
standard error	>&2
throwing output away	/dev/null
$#	\$#
"$@"	"\$@"
shift	(^|[ ;])shift
getopts	getopts
$OPTARG	OPTARG
adding to an array	\+=\(
"${array[@]}"	\[@\]\}
the indexes of an array	\$\{![a-z]+\[@\]\}
the length of an array	\$\{#[a-z]+\[@\]\}
10# for decimal	10#
${x,,}	,,\}
${x%...}	\$\{[a-z]+%
${x#...}	\$\{[a-z]+#
${x##...}	\$\{[a-z0-9]+##
${x:1}	\$\{[a-z]+:[0-9]
${x:-default}	\$\{[A-Za-z0-9]+(\[[^]]*\])?:-
${!x}	\$\{![a-z]+[:}]
${x//...}	\$\{[a-z]+//
$'...'	\$'
set -e or -u	set -[a-z]*[eu]
pipefail	pipefail
readonly	readonly 
trap	(^|[ ;])trap 
saving $?	=\$\?
$!	\$!
a background job	[^&>]&( |$)
wait	(^|[ ;])wait
wait -n	wait -n
jobs	jobs -
kill	(^|[ ;])kill 
a value as the condition (a ? b : c)	\(\(.* \? .* : 
-- to end the options	 -- 
printf	(^|[^a-z])printf
find	(^|[^a-z])find "?[$a-z./]
find -type f	-type f
find -name	-name
ls -t	ls -[a-z]*t
grep -r	grep -[a-zA-Z]*r
grep -l	grep -[a-zA-Z]*l
grep -F	grep -[a-zA-Z]*F
grep -o	grep -[a-zA-Z]*o
head	(^|[^a-z])head 
tail	(^|[^a-z])tail 
cut	(^|[^a-z])cut 
cat	(^|[^a-z])cat 
sort	(^|[^a-z])sort
sort -k	sort .*-k
sort by two keys	sort .*-k.* -k
uniq -c	uniq -c
wc -l	wc -l
tr	(^|[^a-z])tr 
tr -d	tr -d
tr -cs	tr -[a-z]*c
sed	(^|[^a-z])sed 
sed -E	sed .*-E
sed with several edits	-e "\$[a-z]+" -e
awk	(^|[^a-z])awk 
awk -F	awk .*-F
awk -v	awk .*-v
awk totals by key	[a-z]+\[\$[0-9]\] \+=
awk sub()	[^a-z]sub\(
awk printf	printf "%
jq	(^|[^a-z])jq 
jq select	select\(
jq //	 // 
mktemp	mktemp
dirname	dirname
chmod 644	chmod 6
mv	(^|[^a-z])mv 
rm	(^|[^a-z])rm 
curl	(^|[^a-z])curl 
curl -w	-w '%
sha256sum	sha256sum
shasum	shasum
command -v	command -v
sleep	(^|[^a-z])sleep 
date	(^|[^a-z])date 
df -P	df -[a-z]*P
--version	--version
LC_ALL=C	LC_ALL=C
LIST
}

# lesson_code FILE: the code blocks and `inline code`, up to the tasks, without hints.
lesson_code() {
  awk '
    /^ *```/ { code = !code; next }
    code { print; next }
    /^## (Try it|Exercise|Steps|Self-check)$/ { exit }
    /<summary>Stuck/ { skip = 1 }
    /<\/details>/ { skip = 0 }
    !skip { parts = split($0, part, "`"); for (i = 2; i <= parts; i += 2) print part[i] }
  ' "$1"
}

missing=0
taught=""
for dir in exercises/0*/; do
  module="${dir#exercises/0}"
  module="${module%%_*}"
  taught+="$(lesson_code lessons/b"$module"-*.md)"$'\n'
  answer="${dir}solution.sh"
  # Modules 7 and 9 keep their reference answers in bin/.
  case "$module" in
    7) answer=bin/fetch.sh ;;
    9) answer=bin/preflight.sh ;;
  esac
  used="$(grep -vE '^ *#' "$answer")"
  while IFS=$'\t' read -r name regex; do
    if grep -qE -- "$regex" <<<"$used" && ! grep -qE -- "$regex" <<<"$taught"; then
      echo "B$module: its answer uses $name, which no lesson has shown yet" >&2
      missing=$((missing + 1))
    fi
  done < <(constructs)
done

if ((missing > 0)); then
  echo "$missing things missing from the lessons" >&2
  exit 1
fi
echo "taught ok: 9 answers, $(constructs | wc -l | tr -d ' ') things checked"
