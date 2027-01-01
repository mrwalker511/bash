# render.awk: turns the lessons' Markdown into plain text for a terminal. learn.sh uses it.
#   awk -v width=40 -v color=1 -f render.awk lesson.md
# It handles what the lessons use: headings, paragraphs, lists, tables, code blocks, bold,
# inline code and links. Prose wraps at width; code is never wrapped, so it stays correct.
# Only POSIX awk features, so it runs with gawk, mawk, BusyBox and the macOS awk.

BEGIN {
  if (width < 20) width = 20
  # Styles travel through the text as one-character marks, which don't count as width.
  BOLD = "\001"; CODE = "\002"; OFF = "\003"; PIPE = "\004"
  esc[BOLD] = color ? "\033[1m" : ""
  esc[CODE] = color ? "\033[36m" : ""
  esc[OFF] = color ? "\033[0m" : ""
  esc["head"] = color ? "\033[1;32m" : ""
}

# styled TEXT: replaces Markdown's inline marks with style marks. Code wins over the rest,
# so stars and brackets inside `code` are left alone.
function styled(s,   out, c, j, n, close_at, bold, link) {
  out = ""
  bold = 0
  while (s != "") {
    c = substr(s, 1, 1)
    if (c == "`") {
      match(s, /^`+/)
      n = RLENGTH
      j = index(substr(s, n + 1), substr(s, 1, n))
      if (j > 1) {
        out = out CODE substr(s, n + 1, j - 1) OFF (bold ? BOLD : "")
        s = substr(s, 2 * n + j)
        continue
      }
    } else if (substr(s, 1, 2) == "**") {
      bold = !bold
      out = out (bold ? BOLD : OFF)
      s = substr(s, 3)
      continue
    } else if (c == "[" && match(s, /^\[[^]]*\]\([^)]*\)/)) {
      link = substr(s, 1, RLENGTH)
      s = substr(s, RLENGTH + 1)
      close_at = index(link, "](")
      out = out styled(substr(link, 2, close_at - 2))
      # Show web addresses only in the Sources section; elsewhere they bury the sentence.
      if (sources && substr(link, close_at + 2, 4) == "http")
        out = out " <" substr(link, close_at + 2, length(link) - close_at - 2) ">"
      if (bold) out = out BOLD
      continue
    }
    out = out c
    s = substr(s, 2)
  }
  return out
}

function visible(s) { gsub(/[\001\002\003]/, "", s); return length(s) }

# paint TEXT: turns the marks into colors. Repeats the open style on each line, because
# less forgets colors at a line break, and closes it at the end.
function paint(s,   i, c, out) {
  out = (open_style != "") ? esc[open_style] : ""
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (c == BOLD || c == CODE) { open_style = c; out = out esc[c] }
    else if (c == OFF) { open_style = ""; out = out esc[OFF] }
    else out = out c
  }
  return out (open_style != "" ? esc[OFF] : "")
}

# wrap TEXT FIRST REST: prints TEXT wrapped, FIRST before line one and REST before others.
function wrap(s, first, rest,   n, words, i, line, room) {
  n = split(s, words, " ")
  line = first
  room = 0
  open_style = ""
  for (i = 1; i <= n; i++) {
    if (room && visible(line) + 1 + visible(words[i]) > width) {
      print paint(line)
      line = rest
      room = 0
    }
    line = line (room ? " " : "") words[i]
    room = 1
  }
  print paint(line)
}

function spaces(n,   s) { s = ""; while (n-- > 0) s = s " "; return s }

# A table doesn't fit a phone, so each row becomes a short list: the first cell, then
# "heading: cell" lines under it.
function table_row(s,   n, cells, i) {
  gsub(/\\\|/, PIPE, s)
  sub(/^ *\|/, "", s)
  sub(/\| *$/, "", s)
  n = split(s, cells, "|")
  for (i = 1; i <= n; i++) { gsub(PIPE, "|", cells[i]); gsub(/^ +| +$/, "", cells[i]) }
  if (!in_table) {
    in_table = 1
    for (i = 1; i <= n; i++) heading[i] = cells[i]
    return
  }
  if (cells[1] ~ /^:?-+:?$/) return
  wrap(styled(cells[1]), "* ", "  ")
  for (i = 2; i <= n; i++)
    if (cells[i] != "")
      wrap(styled((heading[i] != "" ? heading[i] ": " : "") cells[i]), "    ", "    ")
}

# code_line LINE: prints a line of an example. When it's too long for the screen and ends in
# a comment, the comment moves to its own lines above, so the command stays in one piece.
function code_line(s,   at, pad, note) {
  if (in_code == "bash" && length(s) + 2 > width) {
    match(s, /^ */)
    pad = "  " spaces(RLENGTH)
    at = match(s, /(^|  ) *# /)
    if (at) {
      note = substr(s, at + RLENGTH)
      s = substr(s, 1, at - 1)
      sub(/ +$/, "", s)
      wrap(CODE note OFF, pad CODE "# ", pad CODE "# ")
      if (s ~ /^ *$/) return
    }
  }
  print "  " esc[CODE] s esc[OFF]
}

/^ *```/ {
  if (in_code) in_code = ""
  else { in_code = "text"; if ($0 ~ /```bash$/) in_code = "bash" }
  next
}
in_code { blank = 0; code_line($0); next }
/^\*\[Home\]/ || /^Next: \[/ || /^ *<\/?details>/ { next }
/^ *\|/ { blank = 0; table_row($0); next }
{ in_table = 0 }
/^ *$/ { if (!blank) print ""; blank = 1; next }
{ blank = 0 }
/^#+ / {
  sources = ($0 == "## Sources")
  sub(/^#+ /, "")
  gsub(/`/, "")
  n = split($0, words, " ")
  line = ""
  for (i = 1; i <= n; i++) {
    if (line != "" && length(line) + 1 + length(words[i]) > width) {
      print esc["head"] line esc[OFF]
      line = ""
    }
    line = line (line != "" ? " " : "") words[i]
  }
  print esc["head"] line esc[OFF]
  next
}
{
  match($0, /^ */)
  indent = RLENGTH
  text = substr($0, indent + 1)
  marker = ""
  if (match(text, /^(- \[ \]|-|[0-9]+\.) /)) {
    marker = substr(text, 1, RLENGTH)
    text = substr(text, RLENGTH + 1)
  }
  if (text ~ /^\*[^* ].*\*$/) text = substr(text, 2, length(text) - 2)  # a note in italics
  if (indent > 4) indent = 4
  wrap(styled(text), spaces(indent) marker, spaces(indent + length(marker)))
}
