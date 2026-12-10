#!/bin/sh
# Abbelire build: canonical head + stylesheet + body -> one self-contained HTML.
# Usage: build.sh --title "<title>" --body <body.html> -o <out.html> [--lang en] [--js <file.js>]
set -eu

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
css="$here/../assets/abbelire.css"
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

# Style lock: tokens only. Anchors and url(#id) references are not colours.
found=$(sed -E 's/href="#[^"]*"//g; s/url\(#[^)]*\)//g' "$body" | grep -nEi \
  -e "[:[:space:]\"'(,=]#([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})([^0-9a-z_-]|\$)" \
  -e '(rgb|hsl)a?\(' \
  -e "font-family[[:space:]]*[:=][[:space:]]*[\"']?[^v\"'[:space:]]" \
  -e 'box-shadow|text-shadow|gradient\(' \
  -e '<link[[:space:]]|@import|<script[^>]*[[:space:]]src=|<img[^>]*[[:space:]]src="https?:' || true)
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
