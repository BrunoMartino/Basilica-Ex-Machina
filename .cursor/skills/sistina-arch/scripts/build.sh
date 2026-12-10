#!/bin/sh
# Sistina Arch build: census + anomalies injection -> readability lint -> abbelire build.
# Usage: build.sh --title "<title>" --body <body.html> --files <census.txt> [--status <status.tsv>] [--lang en] -o <out.html>
#   census.txt  one source path per line
#   status.tsv  path<TAB>orphan|dead|edge-case<TAB>evidence
set -eu

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
abbelire="$here/../../abbelire/scripts/build.sh"
viewer="$here/../assets/viewer.js"
MAX_NODES=12
MAX_WIRES=16
title='' body='' files='' status='' out='' lang=en

while [ $# -gt 0 ]; do
  case "$1" in
    --title) title=$2; shift 2 ;;
    --body) body=$2; shift 2 ;;
    --files) files=$2; shift 2 ;;
    --status) status=$2; shift 2 ;;
    --lang) lang=$2; shift 2 ;;
    -o) out=$2; shift 2 ;;
    *) echo "sistina: unknown argument: $1" >&2; exit 2 ;;
  esac
done

die() { echo "sistina: $1" >&2; exit 1; }
[ -n "$title" ] && [ -n "$body" ] && [ -n "$files" ] && [ -n "$out" ] || die "--title, --body, --files and -o are required"
[ -f "$body" ] || die "body not found: $body"
[ -s "$files" ] || die "census is empty or missing: $files"
[ -z "$status" ] || [ -f "$status" ] || die "status file not found: $status"
[ -f "$abbelire" ] || die "abbelire skill not found next to sistina-arch ($abbelire)"

for id in map modules anomalies census; do
  grep -q "<section id=\"$id\"" "$body" || die "missing <section id=\"$id\">"
done
for m in census anomalies; do
  [ "$(grep -c "<!-- sistina:$m -->" "$body")" -eq 1 ] || die "marker <!-- sistina:$m --> must appear exactly once, on its own line"
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sort -u "$files" | grep -v '^[[:space:]]*$' > "$tmp/files"
[ -n "$status" ] && cat "$status" > "$tmp/status" || : > "$tmp/status"

# Census and anomalies fragments, generated so no file is dropped or retyped.
awk -v sfile="$tmp/status" -v census="$tmp/census.html" -v anomalies="$tmp/anomalies.html" -v counts="$tmp/counts" '
  function esc(s) { gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s); return s }
  function tag(s) { return "<span class=\"tag " (s == "dead" ? "bad" : s == "orphan" ? "warn" : "pattern") "\">" s "</span>" }
  BEGIN {
    while ((getline line < sfile) > 0) {
      split(line, p, "\t")
      if (p[1] == "") continue
      if (p[2] != "orphan" && p[2] != "dead" && p[2] != "edge-case") { print "sistina: bad status \"" p[2] "\" for " p[1] > "/dev/stderr"; bad = 1 }
      st[p[1]] = p[2]; why[p[1]] = p[3]; flagged[++nf] = p[1]
    }
    close(sfile)
  }
  {
    path = $0; seen[path] = 1; total++
    dir = path; base = path
    if (path ~ /\//) { sub(/\/[^\/]*$/, "/", dir); sub(/^.*\//, "", base) } else dir = "./"
    if (!(dir in n)) order[++nd] = dir
    n[dir]++
    note = "<span class=\"muted\">live</span>"
    if (path in st) { note = "<span>" tag(st[path]) " " esc(why[path]) "</span>"; k[dir]++; c[st[path]]++ }
    rows[dir] = rows[dir] "<li><span class=\"c\">" esc(base) "</span>" note "</li>\n"
  }
  END {
    for (i = 1; i <= nf; i++) if (!(flagged[i] in seen)) { print "sistina: status for a path that is not in the census: " flagged[i] > "/dev/stderr"; bad = 1 }
    if (bad) exit 1
    print "<div class=\"frame panel\">" > census
    for (i = 1; i <= nd; i++) {
      d = order[i]
      print "<details" (k[d] ? " open" : "") "><summary><code>" esc(d) "</code><span class=\"hint\">" n[d] (n[d] == 1 ? " file" : " files") (k[d] ? " · " k[d] " flagged" : "") "</span></summary>\n<ul class=\"col-list\">\n" rows[d] "</ul></details>" > census
    }
    print "</div>" > census
    if (nf == 0) print "<p class=\"muted\">No orphan, dead or edge-case file found.</p>" > anomalies
    else {
      print "<div class=\"frame table-wrap\"><table>\n<thead><tr><th>Path</th><th>Status</th><th>Evidence</th></tr></thead>\n<tbody>" > anomalies
      for (i = 1; i <= nf; i++) print "<tr><td>" esc(flagged[i]) "</td><td>" tag(st[flagged[i]]) "</td><td>" esc(why[flagged[i]]) "</td></tr>" > anomalies
      print "</tbody></table></div>" > anomalies
    }
    print total + 0, nd + 0, c["orphan"] + 0, c["dead"] + 0, c["edge-case"] + 0 > counts
  }
' "$tmp/files" || exit 1
read -r n_files n_dirs n_orphan n_dead n_edge < "$tmp/counts"

awk -v census="$tmp/census.html" -v anomalies="$tmp/anomalies.html" '
  function dump(f,   l) { while ((getline l < f) > 0) print l; close(f) }
  /<!-- sistina:census -->/ { dump(census); next }
  /<!-- sistina:anomalies -->/ { dump(anomalies); next }
  { print }
' "$body" | sed "s/{{files}}/$n_files/g; s/{{dirs}}/$n_dirs/g; s/{{orphan}}/$n_orphan/g; s/{{dead}}/$n_dead/g; s/{{edge-case}}/$n_edge/g" > "$tmp/body.html"

# Readability and integrity lint, one diagram at a time.
awk -v max_n="$MAX_NODES" -v max_w="$MAX_WIRES" '
  BEGIN { RS = "<" }
  function attr(name,   s) {
    if (!match($0, "[ \t\n]" name "=\"[^\"]*\"")) return ""
    s = substr($0, RSTART, RLENGTH); sub(/^[^"]*"/, "", s); sub(/"$/, "", s); return s
  }
  function fail(msg) { print "sistina: " msg > "/dev/stderr"; bad++ }
  indata { json = json "<" $0 }
  /^script[ \t\n][^>]*id="sistina-data"/ { indata = 1; json = $0; next }
  /^\/script/ { indata = 0 }
  /^svg[ \t\n>]/ {
    insvg = 1; d++; n = 0; w = 0; split("", ks); split("", from); split("", to)
    name = attr("aria-label"); detail = attr("data-detail")
    if (attr("role") != "img" || name == "") fail("diagram #" d ": role=\"img\" and aria-label are required")
    if (name == "") name = "#" d
    if (attr("viewBox") == "") fail("diagram " name ": viewBox is required")
    if (detail != "") panes[detail] = name
    next
  }
  insvg && /^g[ \t\n]/ && attr("class") ~ /(^| )node( |$)/ {
    key = attr("data-k"); n++
    if (key !~ /^[a-z0-9][a-z0-9-]*$/) fail("diagram " name ": node data-k must be kebab-case, got \"" key "\"")
    else if (key in ks) fail("diagram " name ": duplicate node " key)
    else { ks[key] = 1; if (detail != "") need[key] = name }
    if (attr("tabindex") == "" || attr("role") != "button" || attr("aria-label") == "") fail("diagram " name ": node " key " needs tabindex, role=\"button\" and aria-label")
  }
  insvg && /^(path|line|polyline)[ \t\n]/ {
    f = attr("data-from"); t = attr("data-to")
    if (f != "" || t != "") { w++; from[w] = f; to[w] = t }
    else if (attr("class") ~ /(^| )wire(-accent|-dash)?( |$)/) fail("diagram " name ": wire without data-from / data-to")
  }
  insvg && /^text[ \t\n]/ { fs = attr("font-size"); if (fs != "" && fs + 0 < 10) fail("diagram " name ": text below 10px") }
  /^\/svg/ {
    if (n > max_n) fail("diagram " name ": " n " nodes (max " max_n "): group one level up or split into a zoom diagram")
    if (w > max_w) fail("diagram " name ": " w " wires (max " max_w "): keep the story, move the rest to a zoom diagram")
    for (i = 1; i <= w; i++) {
      if (!(from[i] in ks)) fail("diagram " name ": wire from unknown node \"" from[i] "\"")
      if (!(to[i] in ks)) fail("diagram " name ": wire to unknown node \"" to[i] "\"")
    }
    insvg = 0
  }
  /^[a-z]+[ \t\n][^>]*[ \t\n]id="/ { ids[attr("id")] = 1 }
  END {
    if (d == 0) fail("no diagram found")
    for (p in panes) if (!(p in ids)) fail("diagram " panes[p] ": detail pane #" p " not found")
    for (key in need) if (!match(json, "\"" key "\"[ \t\n]*:")) fail("diagram " need[key] ": node " key " has no entry in #sistina-data nodes")
    exit bad ? 1 : 0
  }
' "$tmp/body.html" || die "fix the body and build again"

sh "$abbelire" --title "$title" --body "$tmp/body.html" --lang "$lang" --js "$viewer" -o "$out"
echo "sistina: $n_files files in $n_dirs directories; orphan $n_orphan, dead $n_dead, edge-case $n_edge"
