#!/usr/bin/env bash
# Reference answer for exercise 02. One pipeline, read left to right:
#   grep  keep lines whose level is ERROR (the spaces stop "ERROR" inside a message matching)
#   cut   drop the first two space-separated fields: timestamp and level
#   sort  put identical messages next to each other, which uniq needs
#   uniq  -c collapses each run of identical lines into one, with a count in front
#   sort  -rn: by that count, as a number, biggest first
#   head  keep 3
#   sed   remove the spaces uniq -c puts before the count (GNU and BSD pad differently)
grep ' ERROR ' | cut -d ' ' -f 3- | sort | uniq -c | sort -rn | head -n 3 | sed 's/^ *//'
