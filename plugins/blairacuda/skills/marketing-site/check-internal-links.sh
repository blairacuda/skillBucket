#!/usr/bin/env bash
# Checks that every internal href/src in the given HTML files points at a file that exists
# in the site's asset directory. Needed because a site with "not_found_handling":
# "single-page-application" answers 200 for missing paths, so an HTTP link checker can't see them.
#
#   check-internal-links.sh <asset-dir> <page.html>...
#
# Prints one line per missing target:  MISSING <page> -> <link>
# Then "OK: <n> internal links checked" or "FAIL: <n> missing". Exit 0 = none missing, 1 = some missing.
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 <asset-dir> <page.html>..." >&2; exit 2; }
root="$(cd "$1" && pwd)"; shift
checked=0; missing=0

for page in "$@"; do
  pdir="$(cd "$(dirname "$page")" && pwd)"
  # Links inside HTML comments aren't served, so drop comments first.
  links="$(perl -0pe 's/<!--.*?-->//gs' "$page" | grep -oE '(href|src)="[^"]*"' |sed -E 's/^(href|src)="//; s/"$//' | sort -u || true)"
  while IFS= read -r link; do
    [ -z "$link" ] && continue
    case "$link" in
      \#*|mailto:*|tel:*|data:*|javascript:*|http://*|https://*|//*) continue ;;
    esac
    path="${link%%#*}"; path="${path%%\?*}"
    [ -z "$path" ] && continue
    case "$path" in
      /*) target="$root$path" ;;
      *)  target="$pdir/$path" ;;
    esac
    checked=$((checked + 1))
    if [ -f "$target" ] || [ -f "${target%/}/index.html" ] || [ -f "$target.html" ]; then
      continue
    fi
    echo "MISSING $page -> $link"
    missing=$((missing + 1))
  done <<< "$links"
done

if [ "$missing" -eq 0 ]; then echo "OK: $checked internal links checked"; exit 0; fi
echo "FAIL: $missing missing"; exit 1
