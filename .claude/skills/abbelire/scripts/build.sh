#!/bin/sh
# Abbelire build: canonical head + stylesheet + body -> one self-contained HTML.
# Usage: build.sh --title "<title>" --body <body.html> -o <out.html> [--lang en] [--js <file.js>]
set -eu

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
css="$here/../assets/abbelire.css"
MAX_PAIRS=6
title='' body='' out='' js='' lang=en

while [ $# -gt 0 ]; do
  case "$1" in
    --title) title=$2; shift 2 ;;
    --body) body=$2; shift 2 ;;
    --lang) lang=$2; shift 2 ;;
    --js) js=$2; shift 2 ;;
    -o) out=$2; shift 2 ;;
    *) echo "abbelire: unknown argument: $1" >&2; exit 2 ;;
  esac
done

die() { echo "abbelire: $1" >&2; exit 1; }
[ -n "$title" ] && [ -n "$body" ] && [ -n "$out" ] || die "--title, --body and -o are required"
[ -f "$body" ] || die "body not found: $body"
[ -f "$css" ] || die "stylesheet not found: $css"
[ -z "$js" ] || [ -f "$js" ] || die "script not found: $js"

# Skeleton: the fixed parts every page carries.
grep -q 'class="hero"' "$body" || die 'missing <header class="hero">'
grep -q '<section id=' "$body" || die 'missing <section id="...">'
grep -q '<footer' "$body" || die 'missing <footer> with the sources'
[ "$(grep -o '<h1' "$body" | wc -l)" -eq 1 ] || die 'exactly one <h1> is required'
grep -Eq '<(html|head|body)[[:space:]>]|class="wrap"' "$body" && die 'body only: no <html>, <head>, <body> or .wrap'

# Summary list: the <dt>s of the hero board (comments excluded); no other <dl> of the body counts.
summary_pairs() {
  awk '
    BEGIN { RS = "<" }
    NR == 1 { next }
    incomment { if (index($0, "-->")) incomment = 0; next }
    substr($0, 1, 3) == "!--" { if (!index($0, "-->")) incomment = 1; next }
    { t = tolower($0) }
    t ~ /^header[ \t\n][^>]*class="hero"/ { hero = 1; next }
    t ~ /^\/header[ \t\n>]/ { hero = 0; board = 0; next }
    hero && t ~ /^[a-z0-9]+[ \t\n][^>]*class="([^"]* )?board( [^"]*)?"/ { board = 1; next }
    board && t ~ /^dt[ \t\n>]/ { n++ }
    END { print n + 0 }
  ' "$1"
}
pairs=$(summary_pairs "$body")
[ "$pairs" -le "$MAX_PAIRS" ] || die "the hero summary list has $pairs pairs (max $MAX_PAIRS): keep the key facts, move the rest to a section"

# Style lock: tokens only, checked on real styling alone: <style> blocks, style= attributes,
# presentation attributes (fill, stroke, color, font-family...), the content of inline JavaScript
# <script> elements, plus the tags that load external assets. Visible text, comments, the content
# of <code>/<pre> and data blocks (a <script> whose type is not JavaScript, e.g. application/json)
# are never styling. Prints one "line|fragment" per piece of real styling.
styling_of() {
  awk -v q="'" '
    function nl(s,   t) { t = s; return gsub(/\n/, "", t) }
    function emit(n, s,   i, k, part) {
      k = split(s, part, "\n")
      for (i = 1; i <= k; i++) if (part[i] ~ /[^ \t\r]/) print (n + i - 1) "|" part[i]
    }
    function isjs(t) {
      gsub("[\"" q " \t\n]", "", t); t = tolower(t)
      return t == "" || t == "module" || t ~ /javascript|ecmascript/
    }
    BEGIN {
      RS = "<"; ln = 1
      tagre = "^[^>\"" q "]*((\"[^\"]*\"|" q "[^" q "]*" q ")[^>\"" q "]*)*>"
      sqre = "^" q "[^" q "]*" q
      split("style fill stroke color stop-color flood-color lighting-color bgcolor font-family", w, " ")
      for (i in w) styled[w[i]] = 1
    }
    {
      at = ln; ln += nl($0)
      if (NR == 1) next
      if (incomment) { if (index($0, "-->")) incomment = 0; next }
      if (skip != "") { if (match(tolower($0), "^/" skip "[ \t\n>]")) skip = ""; next }
      if (lint != "") {
        if (match(tolower($0), "^/" lint "[ \t\n>]")) lint = ""; else emit(at, "<" $0)
        next
      }
      if (substr($0, 1, 3) == "!--") { if (!index($0, "-->")) incomment = 1; next }
      if (!match($0, /^[A-Za-z][A-Za-z0-9:-]*/)) next
      name = tolower(substr($0, 1, RLENGTH))
      if (match($0, tagre)) { tag = substr($0, 1, RLENGTH); rest = substr($0, RLENGTH + 1) } else { tag = $0; rest = "" }
      a = substr(tag, length(name) + 1); l = at; src = ""; href = ""; type = ""; hassrc = 0
      while (match(a, /^[ \t\n\/]*[^ \t\n\/>=]+/)) {
        an = substr(a, 1, RLENGTH); l += nl(an); a = substr(a, RLENGTH + 1)
        gsub(/^[ \t\n\/]+/, "", an); an = tolower(an); av = ""
        if (match(a, /^[ \t\n]*=[ \t\n]*/)) {
          l += nl(substr(a, 1, RLENGTH)); a = substr(a, RLENGTH + 1)
          if (match(a, /^"[^"]*"/) || match(a, sqre) || match(a, /^[^ \t\n>]+/)) { av = substr(a, 1, RLENGTH); a = substr(a, RLENGTH + 1) }
        }
        flat = av; gsub(/\n/, " ", flat)
        if (an in styled) emit(l, an "=" flat)
        if (an == "src") { src = flat; hassrc = 1 }
        if (an == "href") href = flat
        if (an == "type") type = flat
        l += nl(av)
      }
      if (name == "link") emit(at, "<link href=" href ">")
      if (name == "script" && hassrc) emit(at, "<script src=" src ">")
      if (name == "img" && src ~ ("^[\"" q "]?[Hh][Tt][Tt][Pp][Ss]?:")) emit(at, "<img src=" src ">")
      if (name == "style" || (name == "script" && !hassrc && isjs(type))) { lint = name; emit(at + nl(tag), rest) }
      else if (name == "code" || name == "pre" || name == "script") skip = name
    }
  ' "$1"
}

# url(#id) references are not colours.
found=$(styling_of "$body" | sed -E 's/url\(#[^)]*\)//g' | grep -Ei \
  -e "[:[:space:]\"'(,=]#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})([^0-9a-z_-]|\$)" \
  -e '(rgb|hsl)a?\(' \
  -e "font-family[[:space:]]*[:=][[:space:]]*[\"']?[^v\"'[:space:]]" \
  -e 'box-shadow|text-shadow|gradient\(' \
  -e '<link[[:space:]]|@import|<script[^>]*[[:space:]]src=|<img[^>]*[[:space:]]src="https?:' | sed 's/|/:/' || true)
if [ -n "$found" ]; then
  echo "abbelire: off-system styling in $body (use var(--token) and the font vars; no shadows, gradients or external assets):" >&2
  echo "$found" | cut -c1-160 >&2
  exit 1
fi

safe_title=$(printf '%s' "$title" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')
mkdir -p "$(dirname -- "$out")"
{
  printf '<!DOCTYPE html>\n<html lang="%s">\n<head>\n<meta charset="utf-8">\n' "$lang"
  printf '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
  printf '<title>%s</title>\n' "$safe_title"
  printf '<meta name="claude:viewport-fit-sides" content="cover">\n'
  printf '<link rel="preconnect" href="https://fonts.googleapis.com">\n'
  printf '<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>\n'
  printf '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Archivo:wght@500;600;700;800&family=IBM+Plex+Mono:wght@400;500;600&family=IBM+Plex+Sans:ital,wght@0,400;0,500;0,600;1,400&display=swap">\n'
  printf '<style>\n'
  cat "$css"
  printf '</style>\n</head>\n<body>\n<div class="wrap">\n'
  cat "$body"
  printf '\n</div>\n'
  if [ -n "$js" ]; then printf '<script>\n'; cat "$js"; printf '</script>\n'; fi
  printf '</body>\n</html>\n'
} > "$out"
echo "abbelire: built $out"
